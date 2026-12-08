# Backend

| Path | What |
|---|---|
| `nakama/modules/` | Go runtime modules (game logic: outposts, combat sim, marches, clans, router RPC). Phase 2b. |
| `services/` | Go frontier services: account-link, iap, giftcode, push, bug-intake, replay-verifier. Phase 2b. |
| `db/migrations/` | `NNNN_name.up.sql` / `.down.sql`, applied by golang-migrate from CI. Schema plan: `docs/plans/data-model.md` (Opus, before code). |
| `config/balance/` | Remote-config balance tables (JSON + JSON Schema). Numbers live here, never in code. |
| `config/giftcodes/` | Reviewed weekly code names and reward payloads. |
| `docker-compose.yml` | Local Nakama + Postgres + Valkey. |

Architecture: `docs/blueprint/MASTER_BLUEPRINT.md` §2. Nothing here runs yet; Phase 2 starts after approval.
