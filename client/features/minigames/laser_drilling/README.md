# Feature: Deep-Core Laser Drilling

Timing / push-your-luck drill. Hold to dig, release to bank + vent heat; start dig on a green strata window for bonus depth. Pays Amber Cells and capped Gems (`docs/gdd/02-core-loops.md`). Balance: `backend/config/balance/minigames.json`.

## Local playable stub (Phase 2)

```bash
godot --path client res://features/minigames/laser_drilling/laser_drilling.tscn
# Hold = dig (heat up). Release = bank unbanked depth + cool.
# Green bars = strata windows — start a dig near mid-life for bonus.
# Overheat forfeits unbanked only. Tap after end to retry.
```

Headless smoke: `godot --headless --path client --script res://tools/smoke_laser_drilling.gd`

## Public interface

| Symbol | Role |
|---|---|
| `laser_drilling_controller.gd` | Heat / bank / windows / win-lose |
| `laser_drilling.tscn` | Openable local scene |

## Gotchas

- Overheat forfeits unbanked haul only; banked haul stays.
- Daily gem cap is server-enforced — HUD gem count is a local stub readout from the balance table.
