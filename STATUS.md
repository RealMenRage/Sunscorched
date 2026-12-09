# STATUS

Last updated: 2026-12-09 by Cursor agent (Phase 2 approved; code-only buildout on `cursor/phase2-code-buildout-2119`).

## Current phase

**Phase 2a: infra foundation + local/backend scaffolds — in progress.** Phase 2 written approval recorded 2026-12-09 (Nimish in chat). Nothing cloud-applied yet: humans still own AWS/Cloudflare apply, budgets-first, and account sign-ups. Code/docs land as draft PRs.

## Decisions

Approved 2026-12-08 by Nimish: D1, D2, D3 (React), D5 (lean budget). D7 deferred. **Phase 2 start approved 2026-12-09.** Still open: D4, D6.

| # | Question | Recommendation |
|---|---|---|
| D1 | Renames "Outriders" → "Rigrunners", "Sunspire" → "Zenith Citadel" | **Approved** |
| D2 | Realm-cell sharding on OSS Nakama | **Approved**; revisit at soft launch |
| D3 | Website stack | **Approved: React (Vite + TS) + GSAP + three.js**; Cobble = animation direction, own game look |
| D4 | Ownership split in `docs/HANDOFF.md` §1 | Confirm or edit |
| D5 | Budget | **Approved: lean plan** (`docs/BUDGET.md`): staging alarm $75, prod $100 pre-launch then $500 at soft launch, year 1 about $2.3k-2.75k |
| D6 | Claude Team plan: switch now or later? (`docs/claude-team-migration.md`) | Switch before Phase 2 so both engineers share one org |
| D7 | LLC | **Later** (before public paid launch). Apple as Individual for now |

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
| Human review of draft `docs/plans/*` + merge Phase 2 scaffold PR | Nimish | `cursor/phase2-code-buildout-2119` | Code-only; no cloud apply |
| Nakama Go plugin `.so` + local RPC smoke | Cursor | `cursor/nakama-plugin-smoke-2119` (+ session smoke follow-up) | Host-port compose; pluginbuilder build; PR #13 |

## Next up (Phase 2a)

| Task | Tier | Owner |
|---|---|---|
| Human review + approve draft plans in `docs/plans/` | Human | Nimish |
| Terraform bootstrap (state bucket, OIDC role) per account | [O] + human apply | Nimish |
| Apply `module.budgets` first, confirm alert emails | human | Nimish |
| CI plan/apply workflow with GitHub Environments | [S] | Claude |
| Owner sign-ups (Apple, Play, domain, AWS Org, vault) | Human | Nimish |

## Blocked

None yet.

## Done

- 2026-12-09: Phase 2 scaffolds on `cursor/phase2-code-buildout-2119`: 11 critical plans (draft), local docker compose + Nakama/Go stubs, Godot 4.6 client scaffold, React website, Discord `apply.py`, terraform-apply workflow (manual only).
- 2026-12-09: Phase 2 written approval (Nimish); code-only buildout started (no cloud apply).
- 2026-12-09: Phase 1 pushed to `main` (PR #1) on Nimish's written instruction.
- 2026-12-09: Lean 12-month budget (`docs/BUDGET.md`) and matching Terraform sizing; website plan switched to React; D1/D2/D3/D5 recorded.
- 2026-12-08: Token-efficient AI dev setup (feature map, LESSONS, Serena code index, repo_map, affected tests, quiet logs, skills, token report, benchmarks); account ownership model.
- 2026-12-08: Phase 1 GDD, blueprint, security plan, topology, skeleton Terraform (validated offline), repo layout, CLAUDE.md, handoff docs.
