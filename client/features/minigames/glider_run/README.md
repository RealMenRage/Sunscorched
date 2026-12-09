# Feature: Dust-Glider Supply Run

Side-on endless racer. Ride thermals (hold to climb), dodge arches and nets, collect water canisters. Pays Water and Hero XP (`docs/gdd/02-core-loops.md`). Balance: `backend/config/balance/minigames.json`.

## Public interface

| Symbol | Role |
|---|---|
| `glider_run_controller.gd` | Stub glide height + scroll |
| `glider_run.tscn` | Openable placeholder scene |

## Files

- `glider_run_controller.gd`
- `glider_run.tscn`

## Tests

None yet. Weekly clan ghost race comes with leaderboard plumbing.

## Gotchas

- Portrait side-scroller; keep allocations off the process path.
- Rewards from server table only.
- HUD: thumb-zone Hold Thermal button + status `ScrollContainer` via `TouchChrome`.
