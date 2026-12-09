# Feature: Expedition Run

Portrait vertical arcade shooter. Rig drives up a canyon; one-thumb drag steers; squad auto-fires. Seeded spawns and gates; server owns rewards (`docs/gdd/02-core-loops.md`). Critical plan: `docs/plans/expedition-run.md` (required before Phase 3 gameplay code).

## Local vertical slice (Phase 2)

Playable offline. No Nakama ticket/rewards yet. Balance from `backend/config/balance/expedition.json`.

### Run steps

1. Install Godot **4.6.stable** (`client/.godot-version`). Export `GODOT_BIN` if needed.
2. From repo root: `godot --path client` (or `"$GODOT_BIN" --path client`).
3. Boot title auto-advances into `scenes/expedition_run.tscn`.
4. Drag in the lower half to steer; squad auto-fires; Pause is on the HUD.
5. Gates change squad size from JSON; boss appears near `boss_at_sec`.

```bash
godot --path client
```

### Headless smoke

```bash
./client/tools/run_smoke_expedition.sh
# or:
godot --headless --path client --script res://tools/smoke_expedition.gd
```

The smoke script loads balance, instantiates the canyon scene (no `change_scene` race), waits for `run_started` (5s timeout), checks node/script graph + start squad, then asserts distance/time advance. Exit `0` = OK.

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
- Balance path: `ExpeditionBalanceLoader.resolve_abs_path()` walks `res://` → repo root. Smoke prints the resolved path on every run.
- Exact `get_stage(balance, stage_id)` with a non-empty id does **not** silently fall back to stages[0] (avoids hiding typos).
