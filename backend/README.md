# Backend

| Path | What |
|---|---|
| `nakama/` | Go Nakama runtime module (`InitModule`). Feature folders under `nakama/features/`; shared helpers in `nakama/platform/`. |
| `nakama/modules/` | Built plugin (`sunscorch.so`) mount point for local compose. Build with `scripts/backend/build_nakama_plugin.sh`. |
| `services/` | Frontier HTTP stubs: `giftcode` (in-memory redeem), `iap`, `push`, `bugintake`, `replayverify`, `discordbot`. Each exposes `/healthz`; giftcode also `POST /svc/giftcode/redeem`. |
| `db/migrations/` | `NNNN_name.up.sql` / `.down.sql` for golang-migrate. |
| `config/balance/` | Remote-config balance tables (JSON). Numbers live here, never in code. |
| `config/giftcodes/` | Reviewed weekly code names and reward payloads. |
| `docker-compose.yml` | Local Postgres 16 + Valkey 8 + Nakama 3.42.0 (cell `c01`). |
| `go.work` | Optional workspace covering the Nakama module and frontier services. |

Architecture: `docs/ARCHITECTURE.md`, sharding: `docs/plans/backend-sharding.md`.

## Build the Nakama Go plugin

Preferred (matches `heroiclabs/nakama:3.42.0` toolchain exactly):

```bash
./scripts/backend/build_nakama_plugin.sh
# → backend/nakama/modules/sunscorch.so via heroiclabs/nakama-pluginbuilder:3.42.0
```

Local fallback (often rejected by the server even when `go version` matches):

```bash
USE_DOCKER=0 ./scripts/backend/build_nakama_plugin.sh
# uses GOTOOLCHAIN=auto and go build -trimpath -buildmode=plugin
```

Observed on 2026-12-09 with host Go 1.22 → toolchain 1.27.3: local `.so` failed to load with
`plugin was built with a different version of package internal/goarch`.
The Docker pluginbuilder image fixed it. A plain `-buildmode=c-shared` object is **not** an
alternative for Nakama; the runtime only loads `-buildmode=plugin` modules that share the
server's exact Go build. Unit tests do not need the `.so`:

```bash
cd backend/nakama && GOTOOLCHAIN=auto go test ./...
```

## Local stack

```bash
./scripts/backend/build_nakama_plugin.sh
docker compose -f backend/docker-compose.yml up
```

Dev-only DB password is `localdev` (never used in cloud). Env on the Nakama container:

| Var | Local value | Purpose |
|---|---|---|
| `REALM_CELL_ID` | `c01` | This process's realm cell id |
| `VALKEY_ADDR` | `host.docker.internal:6379` | Cellmap + cross-cell pub/sub (via published host port) |

Nakama reaches Postgres/Valkey through `host.docker.internal` (Compose `host-gateway`) because
inter-container bridge TCP timed out in the smoke environment (DNS resolved; `connect` hung).
Published host ports still work. On a healthy Docker bridge you may switch those addresses back
to service names `postgres` / `valkey`.

Nakama ports: `7350` (API/WS), `7351` (console). Default local `runtime.http_key` is `defaulthttpkey`.

### Smoke results (2026-12-09, this agent host)

| Step | Outcome |
|---|---|
| `docker compose up -d postgres valkey` | Healthy |
| Bridge `nakama → postgres:5432` | Fail (TCP timeout) |
| `nakama → host.docker.internal:5432` | OK (migrate + runtime) |
| Local `go build -buildmode=plugin` `.so` | Built, rejected by Nakama (`internal/goarch`) |
| `nakama-pluginbuilder:3.42.0` `.so` | Loaded; `rpc_health` + `rpc_get_cell_for_state` registered |
| `GOTOOLCHAIN=auto go test ./...` (in `nakama/`) | Pass |
| HTTP RPC smoke (`http_key=defaulthttpkey`, JSON **string** body) | `rpc_health` → `ok/c01/0.1.0-dev`; router → `c01` |

Scripted session smoke (device auth + Bearer + `unwrap`):

```bash
chmod +x backend/scripts/smoke_rpc.sh
backend/scripts/smoke_rpc.sh
```

Manual RPC via `http_key` (Nakama expects a JSON-encoded **string** payload in this style):

```bash
curl -sS -X POST 'http://127.0.0.1:7350/v2/rpc/rpc_health?http_key=defaulthttpkey' \
  -H 'Content-Type: application/json' -d '"{}"'

curl -sS -X POST 'http://127.0.0.1:7350/v2/rpc/rpc_get_cell_for_state?http_key=defaulthttpkey' \
  -H 'Content-Type: application/json' -d '"{\"state_id\":42}"'
```

## Go module / tests

```bash
cd backend/nakama
GOTOOLCHAIN=auto go test ./...

# Frontier stub (example)
cd backend/services/giftcode && go test ./... && go run .
curl -s localhost:8081/healthz
curl -s -X POST localhost:8081/svc/giftcode/redeem \
  -H 'Content-Type: application/json' \
  -d '{"public_uid":"1000000001","code":"SCORCH-WK01","channel":"web_portal"}'
```

Giftcode redeem stub details: `backend/services/giftcode/README.md` (format / expiry / one-time in-memory; no DB yet).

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
