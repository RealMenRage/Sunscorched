# AWS + Cloudflare Topology and Terraform Layout

Status: design + skeleton code only. **Nothing has been applied.** Phase 2 applies it after review.

## Environments

| Env | Purpose | Shape |
|---|---|---|
| `staging` | Dev/QA, closed alpha | Single-AZ RDS, 1 small Valkey node, 1 Nakama cell (2 vCPU), frontier services 1 task each, **scale to zero 00:00-08:00 local** via scheduled scaling |
| `prod` | Soft launch onward | Multi-AZ RDS + 1 read replica, Valkey primary + replica (Multi-AZ), N realm cells (4 vCPU each to start), frontier services ≥ 2 tasks each across 2 AZs |

Separate AWS accounts per environment (AWS Organizations: `management`, `staging`, `prod`), so a staging mistake cannot touch prod and budgets are per account. One Cloudflare account; separate zones or hostnames (`staging-api.sunscorch.com`).

Region: `us-east-1` for v1 (cheapest, widest service set). 4X gameplay tolerates 150-250 ms RTT, so a single region serves global players at launch. Expedition Run and mini-games are client-simulated, so latency does not affect them. Add a second region only if soft-launch data shows need.

## Network (per env)

- VPC `/16`, 2 AZs (3 in prod later). Public subnets: ALB only. Private subnets: ECS tasks, RDS, Valkey.
- **No NAT Gateway in staging** (saves ~$33/month per AZ plus data): VPC endpoints for ECR (api + dkr), S3 (gateway), CloudWatch Logs, Secrets Manager, STS. Outbound internet needs (Apple/Google receipt APIs, APNs/FCM, Discord webhooks) go through **one NAT Gateway in prod only**, or in staging through a single tiny `fck-nat` instance if needed.
- ALB security group allows 443 only from **Cloudflare IP ranges** (`cloudflare_ip_ranges` data source, refreshed by Terraform). ALB **mTLS verify** with Cloudflare's Authenticated Origin Pulls CA, so even a leaked origin hostname is useless without Cloudflare's client cert.
- Tasks SG: from ALB SG only. RDS SG: from tasks SG only (5432). Valkey SG: from tasks SG only (6379, TLS on).

## Compute: ECS Fargate

| Service | Count | Size (staging / prod start) | Notes |
|---|---|---|---|
| `nakama-cell-N` | 1 / 2 | 2 vCPU 4 GB / 4 vCPU 8 GB | One task per cell (OSS Nakama does not cluster). Deployment: stop-then-start inside maintenance window; client reconnects. Health check `/healthcheck`. |
| `svc-frontier` | 1 / 2 | 0.5 vCPU 1 GB | Go: account-link, iap, giftcode, bug-intake. Autoscale on CPU 60%. |
| `worker-push` | 1 / 1 | 0.25 vCPU 0.5 GB | **Fargate Spot** |
| `worker-replay-verify` | 0-N | 1 vCPU 2 GB | Fargate Spot, scales on queue depth |
| `job-migrate`, `job-giftcode-weekly`, `job-season` | on demand | 0.25 vCPU | Run by CI or EventBridge Scheduler |

Images in ECR (scan on push, immutable tags = git SHA). Built and pushed by GitHub Actions using **OIDC** (no long-lived AWS keys in GitHub).

## Data

| Store | Staging | Prod start | Notes |
|---|---|---|---|
| RDS PostgreSQL 16 | `db.t4g.medium`, single-AZ, 50 GB gp3 | `db.m7g.large` Multi-AZ + `db.t4g.large` read replica, 200 GB gp3 | Encrypted (KMS), automated backups 7 d (prod 30 d), PITR, deletion protection on prod, Performance Insights, `rds.force_ssl=1`, IAM auth for humans |
| ElastiCache **Valkey 8** | `cache.t4g.small` 1 node | `cache.m7g.large` primary + replica, Multi-AZ | Valkey is wire-compatible with Redis OSS, open-source licensed, and priced 20% lower (node-based) / 33% lower (serverless) on ElastiCache. TLS + AUTH token. |
| S3 | logs, telemetry Parquet, backups export | same + Object Lock on backup bucket | Block Public Access on all buckets |
| Cloudflare R2 | `sunscorch-assets-staging` | `sunscorch-assets-prod` | Asset packs; zero egress fees; served at `cdn.sunscorch.com` via custom domain with cache rules |

## Cloudflare

- Zone `sunscorch.com` (domain must be bought first; check availability).
- DNS: `api` (proxied → ALB), `staging-api`, `cdn` (R2 custom domain), apex + `www` (Pages).
- SSL Full (strict), min TLS 1.2, HSTS, Always Use HTTPS.
- WAF: Cloudflare managed rules (Free plan includes the free managed ruleset; Pro adds the full OWASP set; budget Pro $25/mo at soft launch).
- Rate limiting rules: `/v2/account/authenticate/*` (10/min/IP), `/svc/giftcode/*` (5/10 s/IP), website `/api/chat` and `/api/redeem`.
- Bot Fight Mode on the website; **not** on `api.` (it would challenge the game client). Game API uses rate limits + app attestation instead (see security.md).
- WebSockets: enabled (default) for Nakama sockets through the proxy.
- Pages project `sunscorch-web`, Functions for login/chat/redeem, Workers AI binding, Durable Object for chat quotas, Access application for `/staff/*`.

## Observability

- CloudWatch Logs: one log group per service, 30-day retention staging / 90 prod. Structured JSON logs with `trace_id`, `state_id`, `uid` (public UID, never email).
- Alarms: 5xx rate on ALB, task restarts, RDS CPU/free storage/replica lag, Valkey memory, budget thresholds. Alarm → SNS → email + Lambda → Discord `#ops-alerts` webhook.
- Logs Insights saved queries for the bug-triage worker (parameterized).

## Costs

The approved budget is `docs/BUDGET.md` (lean plan, 12 months, per service, with credits and alarms). Short version: staging about $45-55/month, prod soft launch about $315-340/month.

Lean choices that differ from the diagram above:

- **Staging** has no NAT gateway and no interface endpoints: Nakama tasks run in public subnets with a public IP, locked by security groups (`assign_public_ip = true`, `enable_interface_endpoints = false`). RDS and Valkey stay in private subnets on t4g.micro. Scale to zero outside working hours. Backlog: replace the staging ALB with a Cloudflare Tunnel.
- **Prod** starts with one realm cell (`c01`), RDS db.t4g.medium Multi-AZ without a read replica, cache.t4g.small. Backlog: fck-nat instance instead of a managed NAT gateway. Add cells, replicas and bigger instances only when load tests or real traffic need them.
- Savings Plans only after two months of stable usage.

## Terraform layout

```
infra/terraform/
  bootstrap/           # one-time: S3 state bucket (versioned, encrypted, native S3 lock file), GitHub OIDC role
  modules/
    budgets/           # AWS Budgets + CloudWatch billing alarms + SNS  ← applied FIRST
    network/           # VPC, subnets, endpoints, SGs, (prod) NAT
    rds/               # Postgres, parameter group, replica, secrets
    cache/             # ElastiCache Valkey replication group
    ecs_nakama/        # cluster, ALB, target groups, realm-cell services, frontier services, autoscaling
    cf_edge/           # Cloudflare DNS, SSL, WAF, rate limits, origin rules
    r2/                # R2 buckets + custom domain
  envs/
    staging/           # composes modules with staging sizes
    prod/              # composes modules with prod sizes
```

State: S3 backend with `use_lockfile = true` (native S3 locking; works in Terraform ≥ 1.10 and OpenTofu ≥ 1.10, no DynamoDB table needed). One state per env.

CI: `tofu fmt -check`, `tofu validate`, `tflint`, `checkov`/`trivy config` on every PR. `plan` posted on PRs touching `infra/` (Phase 2). `apply` only from `main` with a manual approval environment. Nobody applies from a laptop except the one-time bootstrap.
