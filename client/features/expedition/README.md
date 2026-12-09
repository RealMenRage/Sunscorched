# Feature: Expedition Run

Portrait vertical arcade shooter. Rig drives up a canyon; one-thumb drag steers; squad auto-fires. Seeded spawns and gates; server owns rewards (`docs/gdd/02-core-loops.md`). Critical plan: `docs/plans/expedition-run.md` (required before Phase 3 gameplay code).

## Public interface

| Symbol | Role |
|---|---|
| `player_rig_controller.gd` | Lane motion from `OneHandDrag`; cached transforms in physics tick |
| `wave_spawner.gd` | Seeded enemy waves via `PoolManager` |
| `boost_gate.gd` | Area3D gate ops (`ADD`/`MUL`/…); signal-driven consume |
| `scenes/expedition_run.tscn` | Run scene root wiring the above |

## Files

- `player_rig_controller.gd`, `wave_spawner.gd`, `boost_gate.gd`
- Scene: `res://scenes/expedition_run.tscn`

## Tests

None yet. Determinism / replay checks land with the expedition-run plan + Go replay verifier.

## Gotchas

- Zero heap alloc and zero `get_node` in `_process` / `_physics_process`.
- Jolt for collision queries only; bullets use analytic hits.
- Balance numbers stay on the server (`backend/config/balance/expedition.json`), never hardcoded here.
