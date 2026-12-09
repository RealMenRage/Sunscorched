# Decisions Log

Newest first. Format: date, decision, why, status (proposed / approved / superseded), who.

| Date | Decision | Why | Status |
|---|---|---|---|
| 2026-12-09 | Website theme = style A "Hazard Tape"; site gets a web shop (cheaper than in-app via web bonus), plan in `docs/plans/store-iap.md` | Nimish: "I like A", wants a clean, easy web shop like Last Z | Approved (theme); shop plan proposed |
| 2026-12-09 | Web shop pricing: same price as in-app; bonus on every web product; no bonus in-app | Nimish: "Bonus everything on web. In game will have no bonus. Same price" | Approved |
| 2026-12-09 | D8: web-shop payment provider. Recommend a games web-shop merchant of record (Xsolla / Appcharge / Stash class) over Stripe direct | MoR handles VAT/GST, fraud, chargebacks for a two-person studio | Approved direction (Nimish "Yes"); quotes pending, kit in `docs/store/web-shop-vendor-quotes.md` |
| 2026-12-09 | Website home page built now (Phase 1, local only) from Huggo Tape Template techniques via the Cobble adaptation, re-themed; four style variants for review | Nimish asked for it directly and for 3-4 styles | Proposed (pick a variant in PR) |
| 2026-12-09 | Claude pushes Phase 1 to `main` (one-time exception to "humans merge"; normal flow stays draft PR + human merge) | Nimish: "push everything to main once completed" | Approved |
| 2026-12-08 | Lean year-1 budget (`docs/BUDGET.md`): staging alarm $75, prod $100 pre-launch then $500 at soft launch; lean staging network; one prod cell | Nimish: budget less | Approved (D5) |
| 2026-12-08 | Website: React (Vite + TS) + GSAP + three.js on CF Pages; Cobble = animation direction only, own game look | Nimish: "That's why I said React" | Approved (D3) |
| 2026-12-08 | LLC: later (before paid launch) | Nimish: "Later" | Deferred (D7) |
| 2026-12-08 | Realm cells: one OSS Nakama per cell, States pinned to cells, shared Postgres, Valkey pub/sub between cells | OSS Nakama does not cluster; States are natural shards; Heroic Cloud is the no-rewrite upgrade path | Approved (D2) |
| 2026-12-08 | ElastiCache **Valkey** instead of Redis OSS | Wire-compatible, open license, 20-33% cheaper on ElastiCache | Proposed |
| 2026-12-08 | Go for all server code (Nakama runtime + services) | One language, fastest Nakama runtime, simpler review | Proposed |
| 2026-12-08 | GDScript for the client (no C#) | Godot C# mobile support less mature | Proposed |
| 2026-12-08 | Godot 4.6.x pinned, Mobile renderer, Jolt default | Current stable; Jolt is default in 4.6 | Proposed |
| 2026-12-08 | Terrain3D limited to world map/outpost; Expedition Run uses pooled canyon chunks | Terrain3D mobile is experimental, Compatibility renderer unsupported | Proposed |
| 2026-12-08 | GPUParticles3D by default, Effekseer for authored hero/boss VFX after a perf test | Reduce GDExtension risk | Proposed |
| 2026-12-08 | Arcade modes client-simulated with signed tickets + bounds + sampled replay | Real-time server sim impractical; rewards stay server-side | Proposed |
| 2026-12-08 | Lasting changes go through git/CI (Terraform, Discord JSON), MCPs for inspection | Reproducible, reviewable, no untracked resources | Proposed |
| 2026-12-08 | AI bug triage: Claude has no prod access; deterministic worker gathers redacted data; draft PRs only | Prompt-injection and data-leak risk | Proposed |
| 2026-12-08 | Website follows Cobble site's real stack (static + GSAP + three.js + CF Pages), not React | That is what the reference site uses | Superseded same day |
| 2026-12-08 | Website chatbot: Workers AI behind game-account login, quotas, no tools | Free tier, DDoS/abuse protection | Proposed |
| 2026-12-08 | Renames: Canyon Convoy Defense, Ridgeline Sharpshooters, Dust-Glider Supply Run, burrow-stalkers | IP guardrails | Approved by brief's rules |
| 2026-12-08 | Renames: Rigrunners (was Outriders), Zenith Citadel (was Sunspire) | Trademark/franchise collision | Approved (D1) |
| 2026-12-08 | No Slack; Discord staff category + GitHub | 2-person team | Proposed |
| 2026-12-08 | Single region us-east-1 for v1, separate AWS accounts per env | Cost, blast radius | Proposed |
| 2026-12-08 | Model routing per `docs/MODEL_PLAYBOOK.md` | Nimish's instruction | Approved |
| 2026-12-08 | Token efficiency is a permanent development requirement (CLAUDE.md rule 11) | Nimish's instruction | Approved |
| 2026-12-08 | Serena MCP code index on now; stdlib `repo_map.py` fallback; semantic search only when benchmarks justify | Nimish: turn it on now, don't overengineer | Approved |
| 2026-12-08 | Accounts: personal identities in company-owned services; LLC before org store enrollment; Apple Individual to start | Nimish's question; standard practice | Proposed (D7) |

## Open questions

- App Review stance on in-game gift-code redemption (record outcome after first TestFlight review).
- Final hero roster and art direction sign-off (Phase 3).
- Soft-launch countries (affects loot-box rules, languages).
