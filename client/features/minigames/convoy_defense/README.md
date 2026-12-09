# Feature: Canyon Convoy Defense

Top-down turret mini-game. Convoy crawls the canyon floor; place up to 4 turrets on mount points; drag to rotate. Pays Alloy and Blueprints (`docs/gdd/02-core-loops.md`). Balance: `backend/config/balance/minigames.json`.

## Public interface

| Symbol | Role |
|---|---|
| `convoy_defense_controller.gd` | Stub session timer + turret mount placeholders |
| `convoy_defense.tscn` | Openable placeholder scene |

## Files

- `convoy_defense_controller.gd`
- `convoy_defense.tscn`
- Scene also linked from balance `modes.convoy_defense.scene`

## Tests

None yet. Ticket + reward grant share the arcade path with expedition-run.

## Gotchas

- Zero heap alloc / zero `get_node` in `_process` / `_physics_process`.
- Rewards are server-authoritative; client never invents amounts.
- HUD uses `TouchChrome` (thumb-zone Place button, status `ScrollContainer`).
