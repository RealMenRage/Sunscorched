# Backend

| Path | What |
|---|---|
| `nakama/` | Go Nakama runtime module (`InitModule`). Feature folders under `nakama/features/`; shared helpers in `nakama/platform/`. |
| `nakama/modules/` | Built plugin (`.so`) mount point for local compose. Empty until `go build -buildmode=plugin`. |
| `services/` | Frontier HTTP stubs: `giftcode`, `iap`, `push`, `bugintake`, `replayverify`, `discordbot`. Each exposes `/healthz`. |
| `db/migrations/` | `NNNN_name.up.sql` / `.down.sql` for golang-migrate. |
| `config/balance/` | Remote-config balance tables (JSON). Numbers live here, never in code. |
| `config/giftcodes/` | Reviewed weekly code names and reward payloads. |
| `docker-compose.yml` | Local Postgres 16 + Valkey 8 + Nakama 3.42.0 (cell `c01`). |
| `go.work` | Optional workspace covering the Nakama module and frontier services. |

Architecture: `docs/ARCHITECTURE.md`, sharding: `docs/plans/backend-sharding.md`.

## Local stack

```bash
docker compose -f backend/docker-compose.yml up
```

Dev-only DB password is `localdev` (never used in cloud). Env on the Nakama container:

| Var | Local value | Purpose |
|---|---|---|
| `REALM_CELL_ID` | `c01` | This process's realm cell id |
| `VALKEY_ADDR` | `valkey:6379` | Cellmap + cross-cell pub/sub |

Nakama ports: `7350` (API/WS), `7351` (console).

## Go module / tests

```bash
cd backend/nakama
go test ./...

# Frontier stub (example)
cd backend/services/giftcode && go run .
curl -s localhost:8081/healthz
```

`nakama-common v1.49.0` (matches Nakama 3.42.0) needs Go ≥ 1.27.3 (`nakama/go.mod` and `go.work`). With only Go 1.22 on PATH, set `GOTOOLCHAIN=auto` so `go` downloads the toolchain.

## Migrations

Apply with golang-migrate against the compose Postgres (after Nakama's own migrate has created its schema):

```bash
migrate -path backend/db/migrations -database 'postgres://nakama:localdev@localhost:5432/nakama?sslmode=disable' up
```

## RPCs (stubs)

| RPC | Notes |
|---|---|
| `rpc_get_cell_for_state` | Returns local `c01` stub; real map lookup after sharding plan approval |
| `rpc_health` | `{ ok, cell_id, version }` |
