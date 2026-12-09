# Plan: backend-sharding
Status: draft   Owner: Cursor   Approved by: —

## Goal and done criteria

Realm-cell sharding for OSS Nakama: each cell is one Nakama process owning a set of States; clients route to the right cell; SvS pairs share a cell for the event week. Done when: `rpc_get_cell_for_state` and session router are specified, DDL for `realm_cells` / `states` / `state_cell_map` is fixed, Valkey pub/sub topics named, SvS placement algorithm written, and Sonnet can implement without new design questions.

## Context

- GDD 05 (States, seasons, SvS); blueprint §2.1; decision D2 approved; `docs/ARCHITECTURE.md` router feature; topology ECS one-task-per-cell.

## Design

### Interfaces (RPCs, tables, messages, function signatures)

**RPCs (every cell)**

| RPC | Request | Response |
|---|---|---|
| `rpc_get_cell_for_state` | `{ "state_id": int }` | `{ "cell_id": string, "ws_host": string, "ws_port": int, "http_base": string }` |
| `rpc_list_my_characters` | `{}` | `{ "characters": [{ "character_id", "state_id", "cell_id", "name" }] }` |
| `rpc_health` | `{}` | `{ "ok": true, "cell_id": string, "version": string }` |

**Internal Go**

```go
type CellRouter interface {
  CellForState(ctx context.Context, stateID int32) (CellInfo, error)
  Publish(ctx context.Context, topic string, payload []byte) error
  Subscribe(ctx context.Context, topic string, handler func([]byte)) error
}
```

**Valkey keys / topics**

- `cellmap:state:{state_id}` → `cell_id` (TTL none; updated on rebalance)
- `cell:meta:{cell_id}` → JSON `{ws_host, http_base, state_ids[]}`
- Pub/sub: `crosscell:mail`, `crosscell:purchase`, `crosscell:discord_link`

### Data and state

```sql
CREATE TABLE realm_cells (
  cell_id TEXT PRIMARY KEY,
  ws_host TEXT NOT NULL,
  http_base TEXT NOT NULL,
  capacity_states INT NOT NULL DEFAULT 8,
  status TEXT NOT NULL CHECK (status IN ('active','draining','offline'))
);

CREATE TABLE states (
  state_id SERIAL PRIMARY KEY,
  name TEXT NOT NULL, -- 'State 001'
  opened_at TIMESTAMPTZ NOT NULL,
  age_bracket TEXT NOT NULL,
  registration_count INT NOT NULL DEFAULT 0,
  status TEXT NOT NULL CHECK (status IN ('open','closed','merging','archived'))
);

CREATE TABLE state_cell_map (
  state_id INT PRIMARY KEY REFERENCES states(state_id),
  cell_id TEXT NOT NULL REFERENCES realm_cells(cell_id),
  pinned_until TIMESTAMPTZ, -- SvS week lock
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

**Placement rules**

- New State → newest open cell with `count(states) < capacity_states`; else provision cell (ops).
- SvS matchmaking (week 5): pair by top-200 power sum ±10%; both States' `state_cell_map.cell_id` set equal; `pinned_until` = end of week 8 maintenance.
- Rebalance only in week-8 window; no live migration mid-SvS.

### Failure modes and concurrency

- Stale cellmap: RPC always reads Postgres on miss, then fills Valkey; version column on `state_cell_map` for CAS updates.
- Cell down: ALB health fails; client retries `rpc_get_cell_for_state` via any healthy cell (shared JWT).
- Double-pin SvS: single transaction updates both rows; abort if either pinned.

### Security and abuse cases

- Client cannot choose cell; only server returns host from map.
- Cross-cell messages authenticated with shared HMAC; no player-originated pub/sub.
- Capacity exhaustion → open new State on new cell, never silently drop registrations.

## Task split

- [O] Approve this plan
- [S] Migrations 0001 + Valkey helpers (`platform/cellmap`)
- [S] `features/router` RPCs + tests
- [S] Week-8 rebalance job sketch + SvS pin helper
- [H] Document env vars `REALM_CELL_ID`, `VALKEY_ADDR` in backend README

## Test plan

- Unit: CellForState miss → DB → cache; CAS conflict.
- Integration: two cells, move state in maintenance window; client reconnect.
- Load: 8 States × 1500 CCU routing map lookups.
- Manual: local compose single cell health + router RPC.

## Rollout and rollback

Ship router RPC behind remote-config `router_enabled`. Rollback: single-cell mode ignore map, all States on `c01`.

## Open questions

- Exact ALB routing (host header vs path `/cell/{id}/`) — recommend path prefix for staging Tunnel simplicity.
- Max States per cell at soft launch (lean: start 1 cell) — confirm when load test exists.
