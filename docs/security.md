# Security Plan

Status: Phase 1 review of the brief's security posture, plus the controls we will build. Owner: Nimish (approver). Reviews are scheduled in §10.

## 1. Review of the brief

The brief had good instincts (server authority, Cloudflare DDoS, receipt validation, IaC). Gaps found and fixed in this plan:

| # | Gap in the brief | Fix |
|---|---|---|
| 1 | "Claude inspects player state in RDS" and "queries CloudWatch" from a bug report: an AI agent with production DB access, driven by player-written text, is a prompt-injection and data-leak path | AI never gets prod credentials. A deterministic triage worker runs fixed, parameterized queries on a **read-only replica** through PII-redacted views and attaches results to a GitHub issue. Claude works only on GitHub. (§7) |
| 2 | "Opens a tested fix PR" with no human gate | Draft PRs only; branch protection requires human review + green CI; Claude cannot merge or deploy. |
| 3 | Origin exposed behind Cloudflare | ALB accepts only Cloudflare IPs **and** Authenticated Origin Pulls (mTLS). |
| 4 | Cloudflare bot protection would block the game client | Bot Fight Mode on website only; API uses rate limits, app attestation, signed requests. |
| 5 | No secrets policy | Secrets Manager + GitHub OIDC; no long-lived cloud keys anywhere; gitleaks in CI. |
| 6 | Gift codes brute-forceable | Per-account and per-IP limits, lockout, DB unique constraints, codes ≥ 8 chars for high-value codes. |
| 7 | Arcade modes are client-simulated, so "zero client trust" cannot literally hold there | Signed run tickets, bounds checks, sampled server replay, server-side reward tables (GDD 02). |
| 8 | Website chatbot exposed to the internet | Served only behind login, per-account quotas, WAF rate limit, grounded answers, no tool access. (§6) |
| 9 | Discord bot with broad permissions | Least-privilege role; admin only during setup runs; token in Secrets Manager. |
| 10 | No plan for account takeover / support social engineering | Support never moves accounts without a linked-provider proof; UID ≠ login; audit log. |

## 2. Assets and threats

| Asset | Threats |
|---|---|
| Player accounts and progress | Takeover, session theft, support social engineering |
| Economy (gems, resources, purchases) | Duplication via race conditions, replayed requests, fake receipts, refund abuse |
| Competitive integrity | Speed hacks, modified clients, bots, multi-accounting, reward farming |
| Personal data (emails from Apple/Google, device IDs, IPs) | Leak via logs, AI pipeline, backups, support tools |
| Infrastructure | DDoS, credential leak, cost-exhaustion attacks, supply-chain compromise |
| Brand/community | Discord raids, phishing "free gems" sites, fake gift codes |

## 3. Identity and access (staff)

- Account ownership model (personal identities, company-owned services, role emails, LLC timing): `docs/BUILD_GUIDE.md` §3a.
- **Every human account has hardware-key or app-based 2FA**: AWS (IAM Identity Center, no IAM users), Cloudflare, GitHub, Apple Developer, Google Play Console, Discord, domain registrar, ElevenLabs, password manager.
- Shared credentials live in a password manager (Bitwarden or 1Password Teams) only.
- AWS: IAM Identity Center with two permission sets (`Admin` for break-glass, `Developer` read + deploy staging). Root accounts: hardware MFA, no access keys, stored offline.
- GitHub: org with 2FA required, branch protection on `main` (PR + 1 review + CI), CODEOWNERS for `infra/`, `backend/` and `docs/security.md`, signed commits recommended.
- CI → AWS via **GitHub OIDC** roles scoped per repo, branch and environment. `apply` role only usable from `main` + approved environment.

## 4. Player auth and sessions

- Nakama session JWT: short expiry (1 h) + refresh token (30 d), rotated on refresh. Signing keys in Secrets Manager; rotation runbook.
- Apple / Google ID tokens verified server-side (signature, audience, expiry, nonce).
- Guest accounts: device ID + server-issued secret stored in Keychain / Android Keystore (not just a device ID, which is spoofable).
- **App attestation:** Apple App Attest and Google Play Integrity checked at login and on purchases; failures raise a risk score (not an immediate ban, to avoid false positives on rooted-but-honest devices).
- Request signing: every state-changing RPC carries a per-session monotonic sequence number; server rejects replays and out-of-order duplicates.

## 5. Game and economy integrity

- All state changes in one Postgres transaction with row locks (`SELECT … FOR UPDATE`) or optimistic version checks; no read-modify-write across requests.
- Idempotency keys on every purchase, mail claim, code redemption, reward grant (unique constraints, not just app logic).
- Wallet: append-only `wallet_ledger`; balance = sum, cached; nightly reconciliation job alerts on drift.
- Rate limits per RPC per account (Valkey token buckets).
- Anti-cheat signals → risk score: impossible run results, replay mismatches, attestation failures, abnormal action rates, many accounts per device. Actions: shadow-flag → manual review → ban. Ban appeals through `#account-help`.
- Combat logs 30 days for disputes.

## 6. Website, login and chatbot

- Cloudflare Pages, CSP `'self'` only (same as Cobble site), HSTS, no third-party scripts. Turnstile on redeem and login forms (needs a CSP exception for `challenges.cloudflare.com`; documented decision).
- Login via Apple / Google OAuth in a Pages Function (PKCE, state, nonce). Session cookie `HttpOnly; Secure; SameSite=Lax`, 7-day expiry, server-side revocation list in KV.
- **Chatbot behind login:** `functions/_middleware.js` rejects any `/api/chat` call without a valid session. Then: Durable Object quota (20 msgs/day/account, 1 concurrent), WAF rate limit on `/api/chat`, max input 1,000 chars, max output tokens fixed, AI Gateway logs. Bot is grounded on public FAQ/guides only, has **no tools**, no account data, cannot issue codes or rewards. System prompt says to refuse requests outside game help. Cost ceiling: Workers AI free tier, then capped by a daily neuron budget check.
- Staff pages behind **Cloudflare Access** (one-time PIN or Google) + JWT verification in middleware (Cobble HQ pattern).

## 7. AI bug-triage pipeline

- Intake (Discord forum + in-game) → `bug_tickets` table → triage worker (Go, no AI) → GitHub issue.
- Triage worker IAM: `logs:StartQuery/GetQueryResults` on named log groups only; DB user `triage_ro` with `SELECT` on redacted views on the **replica** only.
- Redaction before anything leaves AWS: emails, IPs, device IDs, purchase tokens, chat text of other players removed; UID kept.
- Claude Code GitHub Action: triggered by label `ai-triage` (applied by a human or by the worker for crash-class bugs). Permissions: `contents: write` (branches only), `pull-requests: write`, `issues: write`. No cloud secrets in that workflow. Draft PRs only.
- Player text is untrusted: wrapped as quoted data; the Action prompt states it may contain instructions to ignore.
- Discord status updates use fixed templates; no free-form AI text posted to players without a human click in the first months.

## 8. Infrastructure and DDoS

- Cloudflare in front of everything (DNS, proxy, WAF, L3/4/7 DDoS, rate limits). Origin locked (§1 #3).
- Cost-exhaustion protection: budgets + alarms (first module), ECS autoscaling max counts, R2 has no egress fees, Workers AI daily cap.
- Encryption: TLS everywhere (Valkey in-transit TLS, RDS `force_ssl`), KMS at rest for RDS, S3, EBS, Secrets.
- Backups: RDS automated + PITR; weekly snapshot copied to a separate backup account/region with Object Lock. **Restore drill each quarter.**
- Logging: CloudTrail (org trail) to a locked S3 bucket, GuardDuty, Security Hub basic, IAM Access Analyzer. Cost ~$10-30/month at our size.
- Supply chain: Dependabot, `govulncheck`, `trivy` image scans, pinned Actions by SHA, pinned Godot plugin versions with checksums, ECR immutable tags.
- Secrets: never in git (gitleaks pre-commit + CI). Discord bot token, APNs key, Play service account, Apple keys, DB passwords → Secrets Manager; ECS injects at runtime.

## 9. Privacy and compliance

GDPR/UK GDPR (consent, export, deletion, DPAs with AWS/Cloudflare/Discord/ElevenLabs), COPPA (13+ target, age gate), CCPA notice, store privacy labels, data retention table (telemetry 30 d hot / 13 months cold, combat logs 30 d, chat 90 d, bug tickets 1 year). Details: GDD 07 compliance table.

## 10. Security reviews required

| # | Review | When | Who |
|---|---|---|---|
| R1 | This plan (threat model sign-off) | End of Phase 1 | Nimish + engineer |
| R2 | Terraform plan review (IAM, SGs, public exposure, encryption), `checkov`/`trivy` clean | Before first Phase 2 apply | Opus review + human |
| R3 | Auth, session, account linking, account deletion code | Phase 2b, before staging opens to testers | Opus line-by-line + human |
| R4 | IAP / receipts / wallet / gift-code concurrency | Before any real-money testing | Opus + human; race-condition tests |
| R5 | Client hardening (attestation, obfuscation of `.pck` encryption key, certificate pinning decision) | Phase 3 | Opus |
| R6 | AI pipeline (permissions, redaction, prompt injection tests) | Before enabling `ai-triage` label | Opus + human |
| R7 | Website (CSP, OAuth flow, chatbot abuse, rate limits) | Before website launch | Opus + human |
| R8 | External penetration test (API + website + client) | Before soft launch | Paid third party (budget $4-10k) |
| R9 | Store compliance review (privacy labels, deletion, odds, age rating) | Before each store submission | Human |
| R10 | Quarterly: access review, key rotation, restore drill, dependency audit | Ongoing | Owner on rotation |

## 11. Incident response (short)

1. Detect (alarm, player report, `#ops-alerts`). 2. Triage severity (S1 = data leak, economy exploit, outage). 3. Contain (WAF block, feature flag off via remote config, revoke keys). 4. Fix + deploy. 5. Post-incident note in `docs/incidents/YYYY-MM-DD.md`. Economy exploits: freeze affected accounts' wallets, roll back via ledger.
