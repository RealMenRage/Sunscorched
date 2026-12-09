# Client (Godot 4.6)

Portrait mobile client for Sunscorch. Engine pin: `.godot-version` (`4.6.stable`). Renderer: **Mobile**. Physics: **Jolt**. Main scene: `scenes/boot.tscn`. Viewport: 1080×1920.

Design: `docs/blueprint/MASTER_BLUEPRINT.md` §3, loops in `docs/gdd/02-core-loops.md`, map in `docs/ARCHITECTURE.md`. Critical gameplay plans (`expedition-run`, `perf-budgets`, `controls`) must be approved before Phase 3 logic beyond this scaffold.

## Layout

```
client/
  project.godot              # Mobile renderer, Jolt, portrait, autoloads
  .godot-version             # 4.6.stable
  VERSIONS.md                # addon pins + checksums (none vendored yet)
  icon.svg
  core/
    pool_manager.gd          # pre-allocated pools (autoload PoolManager)
    net/nakama_client.gd     # intent-only Nakama facade (autoload NakamaClient)
    telemetry/telemetry.gd   # event buffer (autoload Telemetry)
    config/remote_config.gd  # remote config cache (autoload RemoteConfig)
    input/one_hand_drag.gd   # one-thumb horizontal drag (class_name OneHandDrag)
  features/
    expedition/              # player_rig_controller, wave_spawner, boost_gate + README
  scenes/
    boot.tscn / boot.gd      # cold open → expedition stub
    expedition_run.tscn      # run scene wiring
  assets/CREDITS.md          # third-party art/audio credits
  addons/                    # pinned plugins only (see VERSIONS.md)
```

## Rules

- Typed GDScript. Server authority: client sends intents; never trust client amounts.
- `_process` / `_physics_process`: no allocations, no node path lookups; cache in `_ready`; pool everything; MultiMesh for swarms.
- Balance numbers live in `backend/config/balance/`, not client constants.
- No secrets in the project. No banned terms (`python3 scripts/check_banned_terms.py`).

## Run

```bash
# Editor or CLI (binary often at /usr/local/bin/godot)
godot --path client
# Headless smoke (quits after one frame)
godot --headless --path client --quit
```

Addon install order and checksums: `VERSIONS.md`. Do not vendor unpinned plugins.
