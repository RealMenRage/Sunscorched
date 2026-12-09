# Seed Backlog (Phase 2 and 3)

Turn these into GitHub issues once the Projects board exists (`docs/WORKFLOW.md`). Tier = model routing hint (`docs/MODEL_PLAYBOOK.md`). "Human" = needs an account owner.

## Milestone: Phase 2a (infra foundation)

| # | Title | Area | Tier | Depends on |
|---|---|---|---|---|
| 1 | Owner sign-ups: Apple (D-U-N-S), Google Play, domain, AWS Org, password vault | infra | Human | — |
| 2 | Plan: realm-cell sharding, State lifecycle, SvS placement (`docs/plans/backend-sharding.md`) | backend | O | — |
| 3 | Plan: data model + migrations (`docs/plans/data-model.md`) | backend | O | 2 |
| 4 | Terraform bootstrap per account (state bucket, OIDC role) | infra | O + Human apply | 1 |
| 5 | Apply `module.budgets` in staging and prod; confirm alert emails | infra | Human | 4 |
| 6 | CI: `tofu plan` on PR, `apply` on main with GitHub Environment approval | infra | S | 4 |
| 7 | Least-privilege deploy policy (replace placeholder) | security | O | 6 |
| 8 | Staging network + RDS + Valkey + ECS apply | infra | Human approve | 5, 7 |
| 9 | Cloudflare zone, SSL strict, AOP mTLS, WAF, rate limits, R2 | infra | S | 1 |
| 10 | Security review R2 (Terraform plan) | security | O + Human | 8, 9 |

## Milestone: Phase 2b (backend + community)

| # | Title | Area | Tier | Depends on |
|---|---|---|---|---|
| 11 | Local dev stack: docker compose Nakama + Postgres + Valkey | backend | S | — |
| 12 | Nakama Go module skeleton + router RPC + healthcheck | backend | S | 2, 11 |
| 13 | Migrations 0001: states, cells, characters, accounts extras, audit_log | backend | S | 3 |
| 14 | Plan + build: auth (guest, Apple, Google, link/unlink, deletion) | backend | O then S | 13 |
| 15 | Plan + build: gift-code engine + Oasis Mail | backend | O then S | 13 |
| 16 | Weekly gift-code job + Discord webhook embed | backend | S | 15, 19 |
| 17 | Bug intake service + `bug_tickets` + GitHub issue creation | backend | S | 13 |
| 18 | Remote config loader + JSON Schema validation in CI | backend | S | 13 |
| 19 | Discord `server.json` + `apply.py` (port Gamehost pattern) | community | S | Human bot token |
| 20 | Discord account linking (`/link`, roles, welcome bundle) | community | S | 14, 19 |
| 21 | Security review R3 (auth) and R4 (gift codes, wallet) | security | O + Human | 14, 15 |

## Milestone: Phase 3 (vertical slice)

| # | Title | Area | Tier | Depends on |
|---|---|---|---|---|
| 22 | Plans: expedition-run (determinism, anti-cheat), perf-budgets, controls | client | O | — |
| 23 | Godot 4.6 project scaffold, Mobile renderer, Jolt, export presets, CI headless export | client | S | — |
| 24 | Plugin install + version pin: Nakama client, Terrain3D, Effekseer, store/auth plugins | client | S | 23 |
| 25 | `pool_manager.gd` + MultiMesh swarm renderer | client | S | 22 |
| 26 | `player_rig_controller.gd` (one-handed drag, feel tuning) | client | S | 22 |
| 27 | `wave_spawner.gd` (seeded, data-driven) | client | S | 25 |
| 28 | `boost_gate.gd` | client | S | 25 |
| 29 | Boss prototype (canyon crawler brood-mother) | client | S | 27 |
| 30 | Starter art: rig, Rigrunner, burrow-stalker, drone, canyon chunks (Blender + CC0 kits) | art | Human + S | — |
| 31 | VFX: muzzle flash, explosion, dust storm (GPUParticles; Effekseer perf test) | art | S | 23 |
| 32 | SFX/VO pass (CC0 + ElevenLabs placeholders) | audio | Human | — |
| 33 | Wire auth, run ticket, FTUE telemetry, redeem code UI, bug report to staging | client | S | 14, 15, 17 |
| 34 | Replay verifier worker (Go) | backend | O then S | 22 |
| 35 | Device perf pass: 60 FPS on reference devices | client | O | 25-31 |
| 36 | Security review R5 (client) | security | O | 33 |

## Website (parallel, any phase after approval)

| # | Title | Area | Tier |
|---|---|---|---|
| 37 | React + Vite site skeleton, Sunscorch theme, GSAP/three.js hero (Cobble-like feel) | web | S |
| 38 | Login (Apple/Google OAuth → Nakama session) in Pages Functions | web | O then S |
| 39 | Chatbot behind login (Workers AI, quotas, AI Gateway) | web | S |
| 40 | Redeem portal + account deletion page | web | S |
| 41 | Security review R7 (website) | security | O + Human |
| 42 | Staging: Cloudflare Tunnel instead of ALB (saves ~$16/mo) | infra | S |
| 43 | Prod: fck-nat instance instead of NAT gateway | infra | S |
| 44 | Budgets module: staging $75, prod $100 then $500, management $25, Cost Anomaly Detection | infra | S |
