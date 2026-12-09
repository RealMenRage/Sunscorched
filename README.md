# Sunscorch

Portrait, one-handed mobile game (iOS + Android): fast arcade runs and 3 skill mini-games feed a 4X outpost, clan and State-vs-State strategy meta. Set in the Glass Flats, a sun-fused desert of copper rigs, canvas sails and amber cells. Godot 4.6 client, Nakama + Go backend on AWS, Cloudflare in front.

## Where we are

**Phase 1 (planning) is complete and waiting for review.** Nothing is provisioned, no game code yet. Live status, open decisions and owner sign-ups: [`STATUS.md`](STATUS.md).

| Phase | What | State |
|---|---|---|
| 1 | GDD, blueprint, security plan, infra design + skeleton Terraform, repo, workflow | **In review** |
| 2 | Accounts, budgets first, AWS + Cloudflare apply, DB, Nakama staging, Discord, gift codes, bug intake | After approval |
| 3 | Godot vertical slice: Expedition Run at 60 FPS wired to staging | After approval |

## Read this first (15 minutes)

1. [`STATUS.md`](STATUS.md): phase, decisions needed, who is doing what
2. [`docs/blueprint/MASTER_BLUEPRINT.md`](docs/blueprint/MASTER_BLUEPRINT.md): architecture and phases on one page
3. [`docs/WORKFLOW.md`](docs/WORKFLOW.md) + [`docs/HANDOFF.md`](docs/HANDOFF.md): how two of us pick up tasks, talk, handle bugs, and hand work over
4. [`docs/BUILD_GUIDE.md`](docs/BUILD_GUIDE.md): every tool, connection, sign-up, download, review, and whose accounts are whose (§3a)
5. [`docs/TOKEN_EFFICIENCY.md`](docs/TOKEN_EFFICIENCY.md) + [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md): how we keep AI usage cheap, and where each feature lives
6. The GDD files for your area (below)

## For AI sessions (both engineers)

Any AI session either of us starts in this repo loads the same rules automatically, so nobody has to paste instructions:

| Tool | File it reads automatically | What it says |
|---|---|---|
| Claude Code (CLI, desktop, web, Team plan) | `CLAUDE.md` | "Session start" checklist: read playbook, workflow, handoff, status; caveman full in chat; only work on a claimed issue; check phase gate; plan before code for critical systems; never commit secrets |
| Claude Code subagents | `.claude/agents/scout.md` (Haiku), `.claude/agents/implementer.md` (Sonnet) | Routing tiers from the playbook |
| Claude Code skills | `.claude/skills/` (`take-issue`, `write-plan`, `record-finding`, `token-benchmark`) | Repeatable workflows, written once |
| Code index (MCP) | `.mcp.json` → Serena | Symbol search instead of reading whole files (each engineer installs Serena once: `docs/TOKEN_EFFICIENCY.md`) |
| Claude Code permissions | `.claude/settings.json` (shared) | Blocks `apply`/`destroy`, force-push, reading secret files. Personal overrides go in `.claude/settings.local.json` (git-ignored) |
| Codex, Copilot, Gemini and other agents | `AGENTS.md` | Points to `CLAUDE.md` |
| Cursor | `.cursor/rules/sunscorch.mdc` | Same rules, always applied |

Good first message to any session: "Take issue #N." The session reads the rules, checks the issue and phase, shows a short tagged plan, then works on a branch and opens a draft PR.

## Repo map

| Path | What |
|---|---|
| `CLAUDE.md`, `AGENTS.md`, `.claude/`, `.cursor/rules/` | Rules every AI session loads first (style, routing, phase gates, guardrails) |
| `STATUS.md` | Current phase, blocking decisions, owner actions |
| `docs/gdd/01..07` | Game design: world/IP, core loops, combat, outpost/tech/map, cities/clans/seasons/SvS, events/monetization, live-ops/Discord/gift codes/AI triage/compliance |
| `docs/blueprint/` | Master production blueprint |
| `docs/ARCHITECTURE.md` | Feature-based module layout and the feature locations map |
| `docs/LESSONS.md` | Verified findings, so nobody re-investigates |
| `docs/TOKEN_EFFICIENCY.md` | Token-efficiency rules, code index (Serena), retrieval evaluation, token tracking |
| `benchmarks/` | Token benchmark tasks, protocol, results |
| `docs/infra/topology.md` | AWS + Cloudflare topology, costs, Terraform layout |
| `docs/security.md` | Threat model, controls, required security reviews (R1-R10) |
| `docs/BUDGET.md` | 12-month lean budget per service, credits, alarms |
| `docs/BUILD_GUIDE.md` | Tools, MCPs, accounts, downloads, hardware, Slack and Claude Team answers |
| `docs/WORKFLOW.md` | GitHub Issues + Projects board, communication, bug pipeline |
| `docs/HANDOFF.md` | Ownership areas, branch/PR rules, picking up work |
| `docs/backlog.md` | Seed issues for Phases 2-3 and website |
| `docs/plans/` | Opus design plans for critical systems (written before code) |
| `docs/decisions.md` | Decision log and open questions |
| `docs/claude-team-migration.md` | Moving to a Claude Team plan without losing context |
| `docs/MODEL_PLAYBOOK.md` | Opus / Sonnet / Haiku routing guide |
| `docs/brief/original-brief.md` | The original brief, verbatim (baseline for the changes log) |
| `infra/terraform/` | Skeleton IaC: bootstrap, modules, staging/prod envs (**not applied**) |
| `backend/` | Nakama Go modules, Go services, migrations, balance config, local docker compose |
| `client/` | Godot project (Phase 3) |
| `website/` | sunscorch.com (React + Vite, Cobble-like animation) |
| `community/discord/` | Discord server as code (desired-state JSON) |
| `scripts/` | `check_banned_terms.py` (IP guardrail); `ai/` tools: `repo_map.py` (symbol index), `affected_tests.py`, `run_quiet.sh`, `token_report.py` |
| `.mcp.json`, `.serena/` | Serena code-index MCP config (shared) |
| `.github/` | CI, issue/PR templates, CODEOWNERS |

## Stack at a glance

Godot 4.6 (Mobile renderer, Jolt, GDScript) · Terrain3D (world map only) · GPUParticles + Effekseer · Nakama 3.42 OSS in "realm cells" + Go services · ECS Fargate · RDS PostgreSQL 16 · ElastiCache Valkey · Cloudflare (DNS, WAF, DDoS, R2 CDN, Pages, Workers AI) · OpenTofu/Terraform · GitHub Actions (OIDC) · Discord.

## Changes from initial plan

Every deviation from [`docs/brief/original-brief.md`](docs/brief/original-brief.md), with the reason. Newest at the bottom. Items marked **needs sign-off** are listed in `STATUS.md`.

| # | Brief said | Plan now | Why |
|---|---|---|---|
| 1 | Horizontally scaled stateless Nakama nodes | **Realm cells**: one OSS Nakama per cell owning a set of States; shared Postgres; Valkey pub/sub; stateless Go frontier services scale out. **Needs sign-off.** | Open-source Nakama does not cluster (Enterprise/Heroic Cloud feature). States are natural shards. Heroic Cloud is the no-rewrite upgrade path. |
| 2 | ElastiCache Redis | ElastiCache **Valkey 8** | Redis-compatible, open license, 20-33% cheaper on ElastiCache |
| 3 | Go/TypeScript services | **Go only** (Nakama runtime + services) | One language, fastest Nakama runtime, smaller review surface |
| 4 | RDS Multi-AZ everywhere | Multi-AZ in **prod only**; staging single-AZ and scaled down overnight; no NAT gateway in staging | Cost: staging ~$200/mo instead of ~$700 |
| 5 | Single AWS account implied | Separate AWS accounts for staging and prod (AWS Organizations) | Blast radius, per-env budgets |
| 6 | Terrain3D on Vulkan/Compatibility renderers | Mobile renderer; Terrain3D only for world map/outpost; Expedition Run uses pooled canyon chunks; baked-mesh fallback | Terrain3D mobile is experimental; Compatibility renderer lacks texture-array support it needs |
| 7 | Effekseer for all VFX | GPUParticles3D by default; Effekseer for authored hero/boss effects after a device perf test | Lower GDExtension risk on mobile |
| 8 | Jolt for swarm and projectile collisions | Jolt for collision queries; gameplay motion and bullets are deterministic code | Determinism is needed for replay anti-cheat |
| 9 | "Zero client trust" everywhere | Arcade modes are client-simulated with signed run tickets, bounds checks, sampled server replay; rewards always from server tables | Real-time server sim of a twitch shooter is impractical on mobile |
| 10 | Provision/operate live through AWS/Cloudflare/Discord/Godot/Blender MCPs | Lasting changes via git + CI (Terraform PRs, Discord desired-state JSON, Godot text files + headless export). MCPs used for inspection, debugging, one-off ops | Reproducible, reviewable by the second engineer, no untracked resources (the brief's own rule) |
| 11 | Claude queries CloudWatch and RDS, opens tested fix PR | Deterministic triage worker gathers **redacted** data from a read-only replica; Claude works only on GitHub; draft PRs; humans merge | Prompt-injection and data-leak risk from player-written text |
| 12 | Claude job generates weekly gift codes | Scheduler (EventBridge) runs the drop from a reviewed list; Claude drafts next month's codes as a PR | Drop must not depend on an AI session; human review of rewards |
| 13 | Website "same React" as the Cobble site | React (Vite + TypeScript) on Cloudflare Pages, with GSAP + three.js for Cobble-like animation feel, but our own game look. Cobble is a direction, not a template. **Approved 2026-12-08.** | Nimish clarified: Cobble was a direction; React wanted |
| 14 | Free chatbot behind login | Cloudflare Workers AI (free 10k neurons/day) behind game-account login, per-account quotas, WAF rate limit, no tools; staff pages behind Cloudflare Access | Free, sits on our existing edge, abuse-resistant |
| 15 | Mini-game "Dune Rig Convoy Defense" | **Canyon Convoy Defense** | Banned-term rule |
| 16 | "Dune Sharpshooters" | **Ridgeline Sharpshooters** | Banned-term rule |
| 17 | "Sand-Skiff Supply Run" | **Dust-Glider Supply Run** | "Sand/desert skiff" is tied to an existing film franchise |
| 18 | "sand-crawlers" enemies | **burrow-stalkers** and **canyon crawlers** | "Sandcrawler" is a franchise vehicle |
| 19 | "Outriders", "Linked Outrider" | **Rigrunners**, "Linked Rigrunner". **Needs sign-off.** | *Outriders* is a registered video-game title |
| 20 | "The Sunspire Capital" | **The Zenith Citadel**. **Needs sign-off.** | "Sunspire" is a known zone in a major MMO |
| 21 | Cloudflare protection for everything | Bot Fight Mode on website only; API uses rate limits, App Attest / Play Integrity, Authenticated Origin Pulls (mTLS) | Bot challenges would break the game client |
| 22 | Gift codes via in-game UI, web portal "if needed" | Both from day one; codes only grant free items, never sold, never unlock IAP | Apple 3.1.1 risk mitigation |
| 23 | Slack (question) | No Slack: GitHub Issues/Projects/Discussions + private Discord STAFF category | 2-person team; Discord already exists |
| 24 | Claude Team "instead of AWS/M365/Azure" (question) | Team gives connectors (incl. M365, Slack), Claude Code, admin; **no** M365/Azure/AWS licenses or credits. Stay on AWS. Recommend switching to Team before Phase 2 | Checked Anthropic's Team plan page |
| 25 | Model routing summary in the brief | `docs/MODEL_PLAYBOOK.md` is the source of truth (brief's paragraph was replaced) | Nimish's edit |
| 26 | Terraform state not specified | S3 backend with native lock file (no DynamoDB); CI applies via GitHub OIDC with manual approval | Current best practice, no long-lived keys |
| 27 | Tasks/coordination not specified | GitHub Issues + Projects board with Triage column and S1-S4 bug severities; Discord bug posts flow into issues | Nimish's follow-up ask |
| 28 | Not specified | **Token efficiency is a permanent requirement**: feature-based architecture + feature map, LESSONS log, affected-tests runner, quiet logs, skills, token tracking, benchmark protocol | Nimish's follow-up ask |
| 29 | Not specified | **Code index on now**: Serena MCP (free, local, Go/GDScript/Python/Terraform) via `.mcp.json`, plus a stdlib fallback index (`scripts/ai/repo_map.py`) for any tool. Semantic/vector search deferred until benchmarks justify it | Evaluated existing MCPs before building; "don't overengineer" |
| 30 | Apple org enrollment implied | Apple **Individual** enrollment now; LLC + Organization before the public paid launch. Google personal accounts need 12 testers x 14 days closed testing | Faster start; legal entity needed later anyway |
| 31 | Not specified | Account model: personal GitHub accounts in a company GitHub org; company-owned services on role emails (Cloudflare Email Routing); AWS Identity Center per person; shared password manager; form an LLC before org store enrollment | Nimish's follow-up ask |
| 32 | Budget caps $250 staging / $1,500 prod | Lean plan: staging ~$50/mo (alarm $75), prod ~$330/mo at soft launch (alarm $100 pre-launch, $500 at launch); year 1 about $2.3k-2.75k. Staging drops NAT and interface endpoints (public-subnet tasks, SG-locked), t4g.micro DB/cache; prod starts with one realm cell, no read replica | Nimish: "we will budget less" (`docs/BUDGET.md`) |
| 33 | Website after Phase 2 approval; Cobble a direction, not a template | Home page built in Phase 1 on Nimish's request (local build, nothing deployed), the way the Cobble site was made: techniques from the MIT-licensed Huggo Tape Template (via the Cobble adaptation), fully re-themed, own look. Four style variants were built; Nimish picked A "Hazard Tape". Web shop UI shell added (`docs/plans/store-iap.md`) | Nimish, 2026-12-09: "do something like this for our website", then "make me 3-4 different styles" (`docs/plans/website.md`) |

## Contact

Owner: Nimish (`@RealMenRage`). Questions about the plan: open a GitHub Discussion or comment on the Phase 1 PR.
