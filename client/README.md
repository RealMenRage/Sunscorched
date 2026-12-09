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
    input/one_hand_drag.gd   # one-thumb horizontal drag (thumb-zone)
  features/
    expedition/              # run director, waves, gates, MultiMesh squad/bullets
  scenes/
    boot.tscn / boot.gd      # title beat → expedition run
    expedition_run.tscn      # local playable vertical slice
  assets/CREDITS.md
  addons/                    # pinned plugins only (see VERSIONS.md)
  tools/smoke_expedition.gd  # headless script smoke
```

## Rules

- Typed GDScript. Server authority: client sends intents; never trust client amounts.
- `_process` / `_physics_process`: no allocations, no node path lookups; cache in `_ready`; pool everything; MultiMesh for swarms.
- Balance numbers live in `backend/config/balance/`, not client constants.
- No secrets in the project. No banned terms (`python3 scripts/check_banned_terms.py`).

## Play locally (Expedition Run slice)

Requires Godot **4.6.stable** (see `.godot-version`). Set `GODOT_BIN` if `godot` is not on `PATH`.

```bash
# From repo root — editor / windowed
godot --path client
# or: "$GODOT_BIN" --path client

# Flow: boot title → Start Run (auto; faster under headless) → canyon run
# Drag in the lower half of the screen to steer; squad auto-fires forward.
# Pause via HUD. Gates modify squad count; boss appears near end of the stage timer.
# Balance: backend/config/balance/expedition.json (resolved from client/ → monorepo root)
```

## Verify (headless smoke)

```bash
# Preferred: wrapper finds Godot, imports once, exits non-zero on assert fail
./client/tools/run_smoke_expedition.sh
# Optional log path (e.g. CI / agent artifacts)
./client/tools/run_smoke_expedition.sh /tmp/smoke_expedition.log

# Direct (same checks)
godot --headless --path client --script res://tools/smoke_expedition.gd

# Boot path reachability (title → expedition). Smoke script is the real gate.
godot --headless --path client --quit-after 5

python3 scripts/check_banned_terms.py
```

Smoke asserts: balance file + stage keys, required canyon nodes/scripts, `run_started`, start squad, spawner running, distance/time advance for ~0.35s. Details: `features/expedition/README.md`.

Addon install order and checksums: `VERSIONS.md`. Do not vendor unpinned plugins.
