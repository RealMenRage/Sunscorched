# STATUS

Last updated: 2026-12-08 by Claude (Phase 1 PR).

## Current phase

**Phase 1: plan + repo skeleton — waiting for Nimish's review.** Nothing is provisioned. Phase 2 starts only after written approval (see `docs/blueprint/MASTER_BLUEPRINT.md` §6).

## Decisions needed from Nimish (blocking Phase 2)

| # | Question | Recommendation |
|---|---|---|
| D1 | Approve renames "Outriders" → "Rigrunners" and "Sunspire" → "Zenith Citadel"? | Approve (trademark risk) |
| D2 | Approve realm-cell sharding on OSS Nakama (vs paying for Heroic Cloud from day one)? | Approve; revisit at soft launch |
| D3 | Website: follow the Cobble site's actual stack (static + GSAP + three.js), not React? | Approve; React only if the player hub grows into an app |
| D4 | Ownership split in `docs/HANDOFF.md` §1 | Confirm or edit |
| D5 | Monthly budget caps: staging $250, prod $1,500 at soft launch | Confirm |
| D6 | Claude Team plan: switch now or later? (`docs/claude-team-migration.md`) | Switch before Phase 2 so both engineers share one org |
| D7 | Form an LLC now or later? (`docs/BUILD_GUIDE.md` §3a) | Start Apple as Individual now; form LLC before the public paid launch and move stores to Organization |

## Owner actions (start now: long lead times)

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
| Phase 1 docs + skeleton | Claude | `claude/project-thread-7gxrmu` | PR open for review |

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

- 2026-12-08: Token-efficient AI dev setup (feature map, LESSONS, Serena code index, repo_map, affected tests, quiet logs, skills, token report, benchmarks); account ownership model.
- 2026-12-08: Phase 1 GDD, blueprint, security plan, topology, skeleton Terraform (validated offline), repo layout, CLAUDE.md, handoff docs.
