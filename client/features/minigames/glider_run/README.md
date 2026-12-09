# Feature: Dust-Glider Supply Run

Side-on endless racer. Ride thermals (hold to climb), dodge arches, collect water canisters. Pays Water and Hero XP (`docs/gdd/02-core-loops.md`). Balance: `backend/config/balance/minigames.json`.

## Local playable stub (Phase 2)

```bash
godot --path client res://features/minigames/glider_run/glider_run.tscn
# Hold left mouse / touch to climb. Release to sink.
# Brown arches = crash. Blue squares = water. Survive the timer with water > 0 to clear.
# Tap after end to retry.
```

Headless smoke: `godot --headless --path client --script res://tools/smoke_glider_run.gd`

## Public interface

| Symbol | Role |
|---|---|
| `glider_run_controller.gd` | Hold-climb, pooled hazards/water, win/lose |
| `glider_run.tscn` | Openable local scene |

## Files

- `glider_run_controller.gd`
- `glider_run.tscn`

## Tests

`tools/smoke_glider_run.gd` loads the scene and asserts pool + HUD nodes.

## Gotchas

- Portrait side-scroller; keep allocations off the process path (pools filled in `_ready`).
- Rewards from server table only — local stub does not grant currency.
