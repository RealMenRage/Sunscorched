# STATUS

Last updated: 2026-12-09 by Claude (Phase 1 pushed to main at Nimish's request).

## Current phase

**Phase 1: plan + repo skeleton — done, on `main` (2026-12-09).** Nothing is provisioned. Phase 2 starts only after written approval (see `docs/blueprint/MASTER_BLUEPRINT.md` §6).

## Decisions

Approved 2026-12-08 by Nimish: D1, D2, D3 (React), D5 (lean budget). D7 deferred. Still open: D4, D6, D8 (vendor pick after quotes).

| # | Question | Recommendation |
|---|---|---|
| D1 | Renames "Outriders" → "Rigrunners", "Sunspire" → "Zenith Citadel" | **Approved** |
| D2 | Realm-cell sharding on OSS Nakama | **Approved**; revisit at soft launch |
| D3 | Website stack | **Approved: React (Vite + TS) + GSAP + three.js**; Cobble = animation direction, own game look |
| D4 | Ownership split in `docs/HANDOFF.md` §1 | Confirm or edit |
| D5 | Budget | **Approved: lean plan** (`docs/BUDGET.md`): staging alarm $75, prod $100 pre-launch then $500 at soft launch, year 1 about $2.3k-2.75k |
| D6 | Claude Team plan: switch now or later? (`docs/claude-team-migration.md`) | Switch before Phase 2 so both engineers share one org |
| D7 | LLC | **Later** (before public paid launch). Apple as Individual for now |
| D8 | Web-shop payment provider (`docs/plans/store-iap.md`) | **Direction approved 2026-12-09:** games web-shop merchant of record over Stripe direct. Quotes pending (`docs/store/web-shop-vendor-quotes.md`) |

## Owner actions (start now: long lead times)

- [ ] Send the web-shop quote request to Xsolla, Appcharge and Stash from a role email (`docs/store/web-shop-vendor-quotes.md`)
- [ ] Apple Developer Program (Individual now; Organization + D-U-N-S after LLC)
- [ ] Role emails on the domain via Cloudflare Email Routing (`admin@`, `billing@`, `dev@`, `support@`, `security@`)
- [ ] Each engineer: install Serena once (`docs/TOKEN_EFFICIENCY.md` setup)
- [ ] Google Play Console (personal account needs 12 testers x 14 days closed test; recruit testers early)
- [ ] Buy `sunscorch.com` (Cloudflare Registrar); trademark search for "Sunscorch"
- [ ] Create AWS Organization (management, staging, prod), IAM Identity Center, root MFA
- [ ] Turn on "Receive Billing Alerts" in each AWS account's Billing preferences
- [ ] Move repo into a GitHub organization; require 2FA
- [ ] Password manager vault "Sunscorch"
- [ ] Add the second engineer to the repo (and Claude Team, if chosen)

Full list with costs: `docs/BUILD_GUIDE.md` §3.

Day-to-day tasks live on the GitHub Projects board once it is set up (`docs/WORKFLOW.md`). Until then, the seed backlog is `docs/backlog.md`. The tables below are the high-level view.

## In progress

| Task | Owner | Branch | Notes |
|---|---|---|---|
| Website home + web shop shell (style A), plans `website.md`, `store-iap.md` | Claude | `claude/project-thread-d0grdr` (PR #18) | Draft; no real payments |

## Next up (Phase 2a, after approval)

| Task | Tier | Owner |
|---|---|---|
| `docs/plans/backend-sharding.md` | [O] | Claude |
| `docs/plans/data-model.md` | [O] | Claude |
| Terraform bootstrap (state bucket, OIDC role) per account | [O] + human apply | Nimish |
| Apply `module.budgets` first, confirm alert emails | human | Nimish |
| CI plan/apply workflow with GitHub Environments | [S] | Claude |
| Local dev stack (`backend/docker-compose.yml`) working | [S] | Engineer |

## Blocked

None yet.

## Done

- 2026-12-09: Phase 1 pushed to `main` (PR #1) on Nimish's written instruction.
- 2026-12-09: Lean 12-month budget (`docs/BUDGET.md`) and matching Terraform sizing; website plan switched to React; D1/D2/D3/D5 recorded.
- 2026-12-08: Token-efficient AI dev setup (feature map, LESSONS, Serena code index, repo_map, affected tests, quiet logs, skills, token report, benchmarks); account ownership model.
- 2026-12-08: Phase 1 GDD, blueprint, security plan, topology, skeleton Terraform (validated offline), repo layout, CLAUDE.md, handoff docs.
