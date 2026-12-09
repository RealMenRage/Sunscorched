# Feature: Canyon Convoy Defense

Top-down turret mini-game. Convoy crawls the canyon floor; ambushes come from both rims. Tap empty mounts to place up to 4 turrets; drag to rotate. Waves: raiders, drones, stalkers. Pays Alloy and Blueprints (`docs/gdd/02-core-loops.md`). Balance: `backend/config/balance/minigames.json`.

## Local playable stub (Phase 2)

Offline only. No Nakama ticket/rewards. Numbers from `modes.convoy_defense.local_stub`.

### Run in Godot 4.6

1. Install **Godot 4.6.stable** (see `client/.godot-version`).
2. Open the **`client/`** folder as the project (`project.godot`).
3. Open `features/minigames/convoy_defense/convoy_defense.tscn` (or `scenes/convoy_defense.tscn`).
4. Press **F5** / Play Scene (or set main scene temporarily).

```bash
# From repo root — play the convoy scene headless briefly
godot --path client res://scenes/convoy_defense.tscn --quit-after 3

# Automated smoke
godot --headless --path client --script res://tools/smoke_convoy.gd
```

### Controls

| Input | Action |
|---|---|
| Tap / left-click near an empty mount pad | Place next turret type (harpoon → arc-caster → mortar → flak) |
| Drag on a placed turret | Rotate facing |
| Turrets | Auto-fire at attackers in a forward cone |
| `R` after win/lose | Restart session |

### Win / lose

- **WIN:** clear all waves with convoy HP > 0, or survive `duration_sec`.
- **LOSE:** convoy HP reaches 0.
- **Score:** points from kills (`local_stub.enemies.*.score`).

## Public interface

| Symbol | Role |
|---|---|
| `convoy_defense_controller.gd` | Session, crawl, input, HUD, win/lose |
| `attacker_swarm.gd` | Preallocated rim attackers + waves |
| `turret_battery.gd` | Mount place/rotate + projectile slots |
| `balance_loader.gd` | Loads `minigames.json` |
| `convoy_defense.tscn` | Playable scene |
| `scenes/convoy_defense.tscn` | Thin wrapper for boot / tools |

## Files

- Scripts above
- Scene: `res://features/minigames/convoy_defense/convoy_defense.tscn`
- Balance: `backend/config/balance/minigames.json` → `modes.convoy_defense`
- Smoke: `client/tools/smoke_convoy.gd`

## Gotchas

- Zero heap alloc / zero `get_node` in `_process` / `_physics_process`.
- Rewards stay server-authoritative; this stub never invents payout amounts.
- Enemy/projectile markers are pre-created `Polygon2D` slots, not runtime `instantiate`.
