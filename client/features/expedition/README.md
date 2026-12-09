# Feature: Expedition Run

Portrait vertical arcade shooter. Rig drives up a canyon; one-thumb drag steers; squad auto-fires. Seeded spawns and gates; server owns rewards (`docs/gdd/02-core-loops.md`). Critical plan: `docs/plans/expedition-run.md` (required before Phase 3 gameplay code).

## Engine requirement (Trail3D / VFX)

**Trail3D polish targets Godot 4.8 RC3+** (native `Trail3D` node). CI and editors still on **4.6** keep working: `trail3d_util.gd` gates on `ClassDB.class_exists("Trail3D")` / `Engine.get_version_info()` and never types `Trail3D` in GDScript (parse-safe). Missing Trail3D → GPUParticles3D fallbacks for shot streaks; muzzle flash + canyon dust always use `GPUParticles3D`.

Do **not** put `type="Trail3D"` in `.tscn` files until the repo pin moves off 4.6 — scenes would fail to load in older editors. Trails are created at runtime via `ClassDB.instantiate("Trail3D")`.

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

Trail util smoke: `godot --headless --path client --script res://tools/smoke_expedition_vfx.gd`

## Public interface

| Symbol | Role |
|---|---|
| `run_director.gd` | Fixed 60 Hz loop, timer, gates, stars stub |
| `player_rig_controller.gd` | Lane motion + `apply_gate` / auto-fire + muzzle pulse |
| `squad_multimesh.gd` | MultiMesh Rigrunners synced to squad size |
| `bullet_pool.gd` | MultiMesh bullets + analytic hits |
| `shot_streaks.gd` | Preallocated Trail3D / GPUParticles shot streaks |
| `trail3d_util.gd` | 4.8 Trail3D factory with ClassDB guards |
| `run_vfx.gd` | Explosion pool, muzzle/dust polish, rig wake trail |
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
- Trail3D: one active ribbon per node; re-enabling `emitting` clears the previous trail.
