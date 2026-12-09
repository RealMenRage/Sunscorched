# Budget and 12-Month Cost Plan (lean)

Status: lean plan replacing the first estimate (Nimish asked for a lower budget, 2026-12-08). Prices are US list prices checked in Dec 2026 where noted; re-check before each phase. Month 1 = the month Phase 2 starts.

## Summary

| | Lean (recommended) | Comfortable |
|---|---|---|
| Year-1 cloud (AWS + Cloudflare), before credits | **~$1,750** | ~$4,500 |
| Year-1 software, accounts, tools | **~$750** (2 × Claude Team Standard) | ~$1,700 (Premium + Standard) |
| One-time hardware/assets (optional) | ~$450 | ~$900 |
| AWS Free plan credits | −$200 | −$200 |
| **Year-1 total, net of credits** | **≈ $2,300 – $2,750** | ≈ $6,900 |

Not included: legal (LLC is deferred), pen test, marketing, salaries. Those are listed at the end as "later / conditional".

## 1. Lean cloud architecture changes (vs the first plan)

| Change | Saves / month | Trade-off |
|---|---|---|
| **No ALB in staging**: Cloudflare Tunnel (`cloudflared` sidecar, free) carries traffic to the Nakama task | ~$18 | One more container; prod keeps the ALB |
| **No NAT gateway and no VPC interface endpoints in staging**: tasks run in public subnets with a public IP, inbound blocked by security group | ~$36 (5 endpoints) | Tasks have outbound internet; inbound still closed |
| RDS **db.t4g.micro** single-AZ, 20 GB in staging (≈ $12 + $2.30 storage) | ~$40 | Small; fine for dev and alpha |
| Valkey **cache.t4g.micro** in staging (or a Valkey sidecar container, $0) | ~$10 | Sidecar loses data on restart: fine for staging |
| Graviton (ARM) Fargate everywhere: $0.0324/vCPU-h, $0.00356/GB-h (x86 is ~20% more) | ~20% compute | Build ARM images (already in Terraform) |
| Staging **scales to zero** 00:00–08:00 and on weekends unless needed | ~50% of staging compute | Start it on demand from CI |
| SSM Parameter Store (free) instead of Secrets Manager ($0.40/secret) for non-rotating staging secrets | ~$3 | Prod keeps Secrets Manager for rotation |
| Prod at soft launch: **one** realm cell, RDS **db.t4g.medium Multi-AZ**, no read replica yet (triage worker uses a read-only role on redacted views) | ~$250 vs first plan | Add replica and second cell when load shows need |
| Fargate **Spot** for workers (push, replay verify) | up to ~70% on those tasks | Can be interrupted; jobs retry |
| CloudWatch log retention 14 days staging / 30 days prod | small | |

## 2. Cloud cost per environment (monthly, us-east-1)

### Staging (lean), Phase 2 onward

| Item | Size | $/mo |
|---|---|---|
| Nakama cell (Fargate ARM) | 1 vCPU / 2 GB, ~12 h/day | ~15 |
| Frontier services | 0.25 vCPU / 0.5 GB, ~12 h/day | ~4 |
| RDS PostgreSQL | db.t4g.micro single-AZ + 20 GB gp3 | ~14 |
| Valkey | cache.t4g.micro (or sidecar $0) | ~9 |
| Public IPv4 | 2 task IPs × $3.65 | ~7 |
| CloudWatch logs + alarms | | ~3 |
| ECR, S3, SSM | | ~2 |
| Cloudflare (Free plan, Tunnel, R2 < 10 GB free) | | 0 |
| **Staging total** | | **~$45–55** |

### Prod (lean), soft launch

| Item | Size | $/mo |
|---|---|---|
| Nakama cell × 1 | 2 vCPU / 4 GB, 24/7 | ~58 |
| Frontier services × 2 | 0.5 vCPU / 1 GB | ~30 |
| Workers (Spot) | push, replay verify | ~10 |
| RDS PostgreSQL | db.t4g.medium Multi-AZ + 50 GB gp3 | ~110 |
| Valkey | cache.t4g.small primary + replica | ~38 |
| ALB | 1 + LCUs | ~22 |
| NAT | `fck-nat` on t4g.nano instead of NAT Gateway ($33+) | ~4 |
| CloudWatch, CloudTrail, GuardDuty | | ~25 |
| Backups (snapshots, S3) | | ~6 |
| Secrets Manager, ECR, S3 | | ~6 |
| Cloudflare Workers Paid (website chatbot overflow, Durable Objects) | | 5 |
| Cloudflare Pro (more WAF rules + rate-limit rules) | optional at launch | 0–25 |
| **Prod total** | | **~$315–340** |

Scaling rule of thumb: each extra realm cell ≈ +$58/mo; moving RDS to db.m7g.large Multi-AZ ≈ +$250/mo. Only scale after the CloudWatch alarms or load tests say so.

## 3. Software, accounts and tools (year 1)

| Item | Plan | Year-1 cost | Notes |
|---|---|---|---|
| Apple Developer Program | Individual | $99 | Org later with LLC |
| Google Play Console | Personal | $25 one-time | 12 testers × 14 days closed test |
| Domain `sunscorch.com` | Cloudflare Registrar (at cost) | ~$11 | `.gg` optional (~$40) |
| Company email | Cloudflare Email Routing | $0 | Google Workspace later if needed (~$7/user/mo) |
| Password manager | Bitwarden **free** organization (2 users) | $0 | Teams ($4/user/mo) only if you need more |
| GitHub | Free organization | $0 | 2,000 Actions min/mo on private repos; build iOS on your own Mac (macOS runner minutes cost 10×) |
| Claude | **2 × Team Standard, annual** ($20/seat/mo) | ~$480 | 1 Premium + 1 Standard ≈ $1,440/yr if one person drives Claude hard |
| ElevenLabs | Starter (commercial use) only in voice-over months (~4) | ~$20 | Creator ($22/mo) if more minutes needed |
| Figma | Free / existing | $0 | |
| Discord | Free | $0 | Bot runs in our frontier service |
| Firebase (FCM, Crashlytics, Test Lab Spark) | Free tier | $0 | |
| Sentry (crash reporting, optional) | Developer (free) | $0 | Official Godot SDK exists |
| Resend (website email) | Free tier | $0 | |
| Godot, Blender, Serena, OpenTofu, Kenney/Quaternius/Poly Haven, Mixamo, Freesound, Sonniss | Free / CC0 | $0 | Consider small donations |
| Workers AI (website chatbot) | Free 10k neurons/day | $0 | Paid only above the free tier |
| Contingency (15%) | | ~$100 | |
| **Total** | | **≈ $750 (Team Standard) – $1,700 (Premium mix)** | |

## 4. One-time (optional)

| Item | Cost |
|---|---|
| Low-end Android test phone (used) | ~$120 |
| iPhone SE / 11 (used), if you don't own one | ~$150–200 |
| Paid asset packs / SFX top-ups | ~$100–150 |
| Mac (only if neither engineer has one: needed for iOS builds) | not budgeted |

## 5. Credits and programs to apply for

| Program | Value | Notes |
|---|---|---|
| **AWS Free plan** (new accounts) | $100 at sign-up + up to $100 more for trying services; plan lasts 6 months | Use it in the management/staging account; applies to new customers |
| **AWS Activate** (Founders / via partners) | $1,000 for self-funded founders; more via accelerators/VCs | Usually needs a company website and often a company; apply after the LLC or with the website live |
| Cloudflare for Startups | Credits/plan upgrades for eligible startups | Usually needs funding or an accelerator |
| Google for Startups Cloud | Credits for GCP/Firebase | Firebase use is free-tier anyway |
| **Apple Small Business Program** | Commission 15% instead of 30% under $1M/yr | Revenue, not cost: enroll before launch |
| Google Play 15% tier | 15% on first $1M/yr | Automatic, needs payments profile |

Budget planning assumes only the AWS Free plan ($200). Anything else is a bonus.

## 6. Month-by-month ramp (lean)

| Month | Phase | AWS | Cloudflare | Software (monthly share) | Notes | Month total |
|---|---|---|---|---|---|---|
| 1 | 2a infra | $25 (partial month, budgets first) | $0 | $40 Claude + Apple $99 + Google $25 + domain $11 | Sign-ups land here | ~$200 |
| 2 | 2b backend | $50 | $0 | $40 | | ~$90 |
| 3 | 3 slice | $50 | $0 | $40 + ElevenLabs $5 | | ~$95 |
| 4 | 3 slice | $50 | $0 | $45 | Test devices (optional ~$300) | ~$95 (+$300) |
| 5 | 4 features | $55 | $0 | $40 | | ~$95 |
| 6 | 4 closed alpha | $60 | $0 | $45 | Alpha on staging | ~$105 |
| 7 | 4 alpha | $60 | $0 | $40 | Google 12-tester closed test | ~$100 |
| 8 | 5 content | $60 | $5 | $45 | Website chatbot live | ~$110 |
| 9 | 5 prod build-out | $60 + $160 (prod half month) | $5 | $40 | Prod up for load tests | ~$265 |
| 10 | soft launch prep | $60 + $330 | $5–30 | $40 | | ~$435–460 |
| 11 | soft launch | $60 + $340 | $5–30 | $40 | 1–2 countries | ~$445–470 |
| 12 | soft launch | $60 + $360 | $5–30 | $40 | Scale only if alarms say so | ~$465–490 |
| **Year** | | **≈ $1,700** | **≈ $30–120** | **≈ $730** | | **≈ $2,500 – $2,800** before credits |

AWS credits ($200) bring the year to **≈ $2,300 – $2,600**. Adding the optional one-time items: ≈ $2,750 – $3,050.

## 7. Budget alarms (lower thresholds)

Set in Terraform (`module.budgets`), alerts at 50%, 80%, 100% actual and 100% forecast:

| Account | Monthly budget | Extra alert |
|---|---|---|
| Staging | **$75** | Any single day > $10 (anomaly detection, free) |
| Prod (before launch) | **$100** while only load testing | |
| Prod (soft launch) | **$500** | Raise only by a PR that updates this file |
| Management/billing | $25 | Catches anything created outside Terraform |

Also: AWS Cost Anomaly Detection (free) on every account; monthly cost review in the weekly sync (first meeting of each month).

## 8. Later / conditional (not in the totals)

| Item | When | Typical cost |
|---|---|---|
| LLC formation + registered agent | Before paid launch (decision D6/D7: later) | $50–500 state fee + ~$100/yr agent |
| Apple/Google org accounts | With the LLC | $99/yr (Apple) |
| Trademark "Sunscorch" (USPTO, 2 classes) | Before store listing | ~$700 |
| External penetration test | Before wide launch | $4k–10k (cheaper alternative first: OWASP ZAP + self-review R1–R7, then a bug bounty) |
| Heroic Cloud (managed Nakama) | Only if realm cells become an ops burden | Quote from Heroic Labs |
| Cloudflare Business / Enterprise | Only under sustained attacks | $200+/mo |
| Marketing (UA ads, creators) | Soft launch onward | Set separately |
