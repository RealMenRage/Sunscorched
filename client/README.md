# Client (Godot 4.8 RC3)

Portrait mobile client for Sunscorch. Engine pin: `.godot-version` (`4.8-rc3`, aka **4.8C**). Renderer: **Mobile**. Physics: **Jolt**. Main scene: `scenes/boot.tscn`. Viewport: 1080×1920.

Design: `docs/blueprint/MASTER_BLUEPRINT.md` §3, loops in `docs/gdd/02-core-loops.md`, map in `docs/ARCHITECTURE.md`. Critical gameplay plans (`expedition-run`, `perf-budgets`, `controls`) must be approved before Phase 3 logic beyond this scaffold.

## 4.8 features in use

| Feature | Where |
|---|---|
| `Trail3D` (native ribbon) | `features/expedition/trail_ribbon.gd` on expedition muzzle |
| GPUParticles3D dust/muzzle | `scenes/expedition_run.tscn` |
| Mobile renderer + Jolt | `project.godot` |
| Headless CI on 4.8-rc3 | `.github/workflows/ci.yml` `godot-smoke` |

## Layout

```
client/
  project.godot              # Mobile renderer, Jolt, portrait, autoloads (features=4.8)
  .godot-version             # 4.8-rc3
  export_presets.cfg         # Android/iOS debug placeholders
  VERSIONS.md                # addon pins + checksums (none vendored yet)
  icon.svg
  core/
    pool_manager.gd          # pre-allocated pools (autoload PoolManager)
    net/nakama_client.gd     # intent-only Nakama facade (autoload NakamaClient)
    telemetry/telemetry.gd   # event buffer (autoload Telemetry)
    config/remote_config.gd  # remote config cache (autoload RemoteConfig)
    input/one_hand_drag.gd   # one-thumb horizontal drag (thumb-zone)
  features/
    expedition/              # run director, waves, gates, MultiMesh, Trail3D ribbon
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

```bash
# Prefer the pinned 4.8-rc3 editor binary
godot --path client
# or headless:
godot --headless --path client --script res://tools/smoke_expedition.gd
```
