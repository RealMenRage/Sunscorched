# Sunscorch Master Production Blueprint

Status: **Phase 1 draft for review** (2026-12-08). Nothing is provisioned. Nothing is built yet.

Read order for a new engineer: `README.md` → this file → `docs/HANDOFF.md` → `docs/BUILD_GUIDE.md` → the GDD files you own.

## 1. What we are building

A portrait, one-handed iOS/Android game: arcade runs + 3 skill mini-games feed a 4X outpost/clan/State-vs-State meta. Full design: `docs/gdd/01..07`.

| Doc | Covers |
|---|---|
| `docs/gdd/01-world-and-ip.md` | Setting, guilds, naming rules, banned terms, asset licenses |
| `docs/gdd/02-core-loops.md` | Loop map, Expedition Run, 3 mini-games, idle, FTUE |
| `docs/gdd/03-combat-heroes-factions.md` | Triangle, heroes, pity, battle formula, protective casualty rules, rallies |
| `docs/gdd/04-outpost-tech-worldmap.md` | Resources, buildings, 3 tech branches, world-map nodes |
| `docs/gdd/05-cities-clans-seasons-svs.md` | City tiers, presidency rules, clans, State lifecycle, seasons, SvS |
| `docs/gdd/06-events-monetization.md` | Event calendar, products, store rules, receipts |
| `docs/gdd/07-liveops-community-compliance.md` | Accounts, remote config, push, Discord, gift codes, AI bug triage, compliance |
| `docs/security.md` | Threat model and controls |
| `docs/infra/topology.md` | AWS + Cloudflare topology, costs, Terraform layout |

## 2. Architecture

```
                         ┌──────────────────────── Cloudflare ─────────────────────────┐
 iOS / Android client    │  DNS · WAF · DDoS · Rate limiting · Authenticated Origin     │
 (Godot 4.6, GDScript) ──┼─▶ api.sunscorch.com  (proxied, WebSockets on)                │
                         │   cdn.sunscorch.com  ──▶ R2 bucket (asset packs, zero egress)│
 Website (CF Pages) ─────┼─▶ sunscorch.com  + Pages Functions (login, chatbot, redeem)  │
                         └───────────────────────────┬─────────────────────────────────┘
                                                     │ mTLS / CF IPs only
                         ┌─────────────── AWS (us-east-1) ───────────────────────────────┐
                         │  ALB (HTTPS, WebSocket)                                         │
                         │   ├─ /v2/* + /ws  ──▶ Realm cells: ECS Fargate, 1 Nakama task   │
                         │   │                    per cell, Go runtime modules             │
                         │   └─ /svc/*       ──▶ Frontier services (Go, stateless, N tasks)│
                         │                        accounts-link, iap, giftcode, push,      │
                         │                        bug-intake, replay-verifier              │
                         │  RDS PostgreSQL 16 (Multi-AZ in prod) + 1 read replica          │
                         │  ElastiCache **Valkey** (timers, march queues, leaderboards,    │
                         │                        rate limits, claim locks, pub/sub)       │
                         │  EventBridge Scheduler (weekly codes, season jobs)              │
                         │  CloudWatch Logs/Alarms · Budgets · Secrets Manager · ECR · S3  │
                         └────────────────────────────────────────────────────────────────┘
```

### 2.1 Why "realm cells" (biggest change from the brief)

The brief asks for horizontally scalable stateless Nakama nodes. **Open-source Nakama does not cluster**: multi-node clustering (shared presence, matches, streams) is a Heroic Labs Enterprise / Heroic Cloud feature. Heroic's own advice for OSS is to scale one node vertically (it scales well with CPU count).

Our design keeps the game horizontally scalable anyway, because a **State** is a natural shard:

- A **realm cell** = one Nakama process (Fargate task, 4-8 vCPU) that owns a set of States (start: up to 8 States per cell).
- All cells share one Postgres cluster (accounts, purchases, codes are global; State data rows carry `state_id`). Session tokens are signed with a shared key, so any cell accepts any session.
- A thin **router** (Nakama RPC on every cell + a `state → cell` map in Valkey) tells the client which cell's socket to open for the character it is playing. The ALB routes by header/path to the cell's target group.
- Cross-cell events (clan mail to a member on another character, Discord link, purchase grants) go over **Valkey pub/sub**.
- SvS pairs are placed on the same cell during the week-8 maintenance window (no live migration).
- **Upgrade path, no rewrite:** if we outgrow this or want managed ops, move to Heroic Cloud / Nakama Enterprise. Our code uses only standard Nakama APIs, so cells become one cluster.

Opus writes `docs/plans/backend-sharding.md` and gets it reviewed before any backend code (see §6).

### 2.2 Server authority

| System | Authority | Notes |
|---|---|---|
| Timers (build, research, heal, march) | Server timestamps; Valkey sorted sets; tick worker per cell | Client shows countdowns only |
| Inventory, resources, gems | Postgres via Nakama storage + custom tables, all in transactions | Wallet ledger table for gems (append-only) |
| Battles | Deterministic Go sim in Nakama runtime | Client plays back logs |
| Expedition Run / mini-games | Client sim + signed ticket + bounds checks + sampled replay verify | GDD 02 |
| Purchases | Frontier `iap` service + Nakama validation | Idempotent grants |
| World map state | Postgres (truth) + Valkey (hot cache, presence, march index) | Realtime updates over Nakama streams |

### 2.3 Language choices

- **Server game logic: Go** Nakama runtime modules (fastest runtime, type safety, same language as frontier services). The brief allowed Go/TypeScript; one language halves the review surface.
- **Client: GDScript** (statically typed). Godot C# on mobile is still less mature; GDScript avoids that risk. Hot paths that need it can move to a GDExtension (C++) later.
- **Website: React (Vite + TypeScript) + GSAP + three.js** on Cloudflare Pages, with Cobble-like animation feel but our own game look (see §5).
- **IaC: OpenTofu-compatible Terraform** (HCL that runs on both).

## 3. Client stack (Phase 3)

| Item | Choice | Status / risk (checked Dec 2026) |
|---|---|---|
| Engine | Godot **4.6.x** stable (pin exact version in `client/.godot-version`) | 4.6 ships Jolt as default 3D physics for new projects |
| Renderer | **Mobile** renderer (Vulkan / Metal). Compatibility (GLES3) as low-end fallback only if testing demands | |
| Physics | Jolt (built in) | Used for collision queries; gameplay motion is deterministic code |
| Terrain | **Terrain3D** only for the world map and outpost backdrop | Mobile support is **experimental**; Compatibility renderer is not supported (texture arrays). Use PNG/TGA sources + ETC2/ASTC import. Fallback: baked low-poly mesh terrain from Blender. Expedition Run uses pooled modular canyon chunks, not Terrain3D. |
| VFX | Godot `GPUParticles3D` by default; **EffekseerForGodot4** for authored hero/boss effects | Effekseer lists Android and iOS as supported; perf-test in Phase 3 before committing |
| Swarms | `MultiMeshInstance3D` + pools; zero allocations in process loops | GDD 02 budget |
| Backend SDK | `heroiclabs/nakama-godot` | |
| Stores | Godot Foundation StoreKit 2 and Google Play Billing plugins | |
| Auth | Sign in with Apple plugin, Play Games Services v2 plugin | |

## 4. Backend and data model (Phase 2 migrations)

Tables (plus Nakama's own): `states`, `realm_cells`, `characters`, `outposts`, `buildings`, `research`, `troops`, `heroes`, `inventory`, `wallet_ledger`, `marches`, `clans`, `clan_members`, `cities`, `season_progress`, `promo_codes`, `code_redemptions`, `mail`, `purchases`, `bug_tickets`, `remote_config`, `event_schedule`, `combat_logs` (partitioned by day, 30-day retention), `discord_links`, `audit_log`.

Migrations: plain SQL files in `backend/db/migrations/NNNN_name.up.sql/down.sql`, applied by `golang-migrate` in a one-off ECS task from CI (staging auto, prod manual approval). Opus designs the schema (`docs/plans/data-model.md`).

## 5. Website

**Stack (approved 2026-12-08, D3):** React 19 + TypeScript, built with Vite, deployed as static assets to Cloudflare Pages, with Pages Functions for login, redeem and chat. The Cobble site in the Gamehost repo is a *direction for animation feel only* (scroll-driven reveals, parallax, a 3D hero), not a template: Sunscorch gets its own game-styled look (copper/sand/amber, rig silhouettes, heat-haze).

- Animation: GSAP + ScrollTrigger via `@gsap/react` (`useGSAP` for cleanup); 3D hero with three.js through `@react-three/fiber` + `@react-three/drei`, lazy-loaded so the first paint stays light. Motion (`motion/react`) for small UI transitions if needed. Respect `prefers-reduced-motion` everywhere.
- Routing: React Router (data mode), pre-rendered marketing pages for SEO; player hub is a client-side app behind login.
- Content: news/patch notes and guides from markdown in the repo, built at deploy time.
- Same quality bar as Cobble: accessibility, no third-party scripts, self-hosted fonts, bundled assets so CSP can stay `'self'` (plus the Turnstile exception).

Pages: home (trailer, 3D rig in three.js), news/patch notes (generated from `docs/` markdown), guides/FAQ, gift-code redeem, account deletion, privacy/terms, login, **player hub** (behind login).

**Login and chatbot:**

- Players sign in on the website with the same Apple / Google identity as the game (Pages Function does OAuth, exchanges for a Nakama session server-side, sets an `HttpOnly; Secure; SameSite=Lax` cookie).
- The chatbot (FAQ / guide helper) is served **only** to logged-in sessions. `functions/_middleware.js` rejects requests without a valid session before they reach the bot.
- Model: **Cloudflare Workers AI** (free 10,000 neurons/day; then $0.011 per 1,000 neurons on Workers Paid), an open-weight instruct model, grounded on our FAQ/guides (retrieval over the built pages). Per-account quota (20 messages/day) in a Durable Object; WAF rate-limit rule on `/api/chat`; AI Gateway for logging and caching. If quality is not enough, swap the model call to Claude Haiku via API behind the same gate (paid, small).
- Staff-only pages (ops dashboard, code admin) sit behind **Cloudflare Access** (free to 50 users), (same pattern as Cobble HQ).

## 6. Delivery phases and gates

| Phase | Output | Gate |
|---|---|---|
| **1 (this PR)** | GDD, blueprint, security plan, topology + skeleton IaC, repo layout, CLAUDE.md, README, handoff | Nimish reviews and approves |
| 2a | Accounts + Budgets/billing alarms **first**, Terraform state bootstrap, then network, ECR, RDS, Valkey, ECS staging, Cloudflare zone/WAF/R2 | Budget alarms confirmed firing before anything else |
| 2b | DB migrations, Nakama staging cell, frontier services skeleton, Discord server applied, gift-code engine, bug intake | Security review #1 (infra + auth) |
| 3 | Godot project, starter assets, Expedition Run vertical slice wired to staging (auth, FTUE telemetry, gift code, bug report) | 60 FPS on reference devices, security review #2 (client + API) |
| 4 | Outpost, world map, combat sim, clans; closed alpha (TestFlight / Play internal) | Economy review, load test 2 cells |
| 5 | Mini-games, seasons, SvS, store; soft launch (1-2 countries) | Pen test, store compliance review |

Critical systems (Opus plans first in `docs/plans/<feature>.md`, per `docs/MODEL_PLAYBOOK.md`): combat sim, economy and balance tables, save/state persistence and data model, realm-cell sharding and SvS, store/IAP and receipts, auth and account linking, gift-code engine, Expedition Run determinism and anti-cheat, rendering/perf budgets, controls feel.

## 7. Cost guardrails

Budgets and billing alarms are the first Terraform module applied (`infra/terraform/modules/budgets`). Alarms at 50/80/100% of monthly budget plus forecasted-100%, to email (and Discord `#ops-alerts` via SNS → webhook). Estimates in `docs/infra/topology.md` §Costs.

## 8. Top risks

| Risk | Mitigation |
|---|---|
| Scope (this is a large live-ops game for a 2-person team) | Vertical slice first; cut SvS/seasons from soft launch if needed; keep everything data-driven |
| OSS Nakama single-node | Realm cells (§2.1); Heroic Cloud as the paid fallback |
| Terrain3D mobile experimental | Limited use; baked-mesh fallback |
| App Review on gift codes | Free-only codes, web portal fallback, record review outcome |
| IP/trademark collisions | Banned-term CI check, rename log, trademark search on final title before store submission |
| Cheating in client-simulated modes | Signed tickets, bounds, replay verify, reward caps |
| Cost creep | Budgets first, staging scaled to zero overnight, Fargate Spot for workers |
