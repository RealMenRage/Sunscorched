# Feature: Expedition Run

Portrait vertical arcade shooter. Rig drives up a canyon; one-thumb drag steers; squad auto-fires. Seeded spawns and gates; server owns rewards (`docs/gdd/02-core-loops.md`). Critical plan: `docs/plans/expedition-run.md` (required before Phase 3 gameplay code).

## Local vertical slice (Phase 2)

Playable offline. No Nakama ticket/rewards yet. Balance from `backend/config/balance/expedition.json`.

```bash
godot --path client
# boot title → Start Run (auto-advances) → expedition_run.tscn
# Drag in the lower half of the screen to steer; squad auto-fires.
# Pause lives bottom-right (thumb zone). End summary uses ScrollContainer.
```

Headless smoke: `godot --headless --path client --quit-after 5`  
Touch HUD smoke: `godot --headless --path client --script res://tools/smoke_touch_hud.gd`

## Public interface

| Symbol | Role |
|---|---|
| `run_director.gd` | Fixed 60 Hz loop, timer, gates, stars stub |
| `player_rig_controller.gd` | Lane motion + `apply_gate` / auto-fire |
| `squad_multimesh.gd` | MultiMesh Rigrunners synced to squad size |
| `bullet_pool.gd` | MultiMesh bullets + analytic hits |
| `wave_spawner.gd` | Seeded waves into enemy MultiMesh slots |
| `boost_gate.gd` | `+N` / `xN` / `-N` / `/N` gates |
| `balance_loader.gd` | Loads monorepo `expedition.json` |
| `scenes/expedition_run.tscn` | Canyon, HUD, particles, boss HP bar |

## Files

- Scripts above + `run_hud.gd`, `run_scoring.gd`, `vfx_burst.tscn`
- Scene: `res://scenes/expedition_run.tscn`
- Balance: `backend/config/balance/expedition.json`

## Gotchas

- Zero heap alloc and zero `get_node` in `_process` / `_physics_process`.
- Jolt for collision queries only; bullets use analytic hit tests.
- Balance numbers stay in `expedition.json`, never hardcoded magnitudes in scripts.
