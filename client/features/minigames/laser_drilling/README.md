# Feature: Deep-Core Laser Drilling

Timing / push-your-luck drill. Hold to dig, release to vent heat; tap green windows for clean cuts. Pays Amber Cells and capped Gems (`docs/gdd/02-core-loops.md`). Balance: `backend/config/balance/minigames.json`.

## Public interface

| Symbol | Role |
|---|---|
| `laser_drilling_controller.gd` | Stub heat bar + depth counter |
| `laser_drilling.tscn` | Openable placeholder scene |

## Files

- `laser_drilling_controller.gd`
- `laser_drilling.tscn`

## Tests

None yet. Gem payout table must match balance JSON (disclosed, not RNG).

## Gotchas

- Overheat forfeits unbanked haul only; banked haul stays.
- Daily gem cap is server-enforced.
- HUD: thumb-zone Hold to Drill button + status `ScrollContainer` via `TouchChrome`.
