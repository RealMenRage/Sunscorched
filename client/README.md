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
  default_bus_layout.tres    # Master + SFX + UI buses
  core/
    pool_manager.gd          # pre-allocated pools (autoload PoolManager)
    sfx_pool.gd              # pooled one-shot AudioStreamPlayer voices (autoload SfxPool)
    net/nakama_client.gd     # intent-only Nakama facade: REST session/RPC (autoload NakamaClient)
    telemetry/telemetry.gd   # event buffer (autoload Telemetry)
    config/remote_config.gd  # remote config cache (autoload RemoteConfig)
    input/one_hand_drag.gd   # one-thumb horizontal drag (thumb-zone)
  features/
    expedition/              # run director, waves, gates, MultiMesh squad/bullets
  scenes/
    boot.tscn / boot.gd      # title beat → expedition run
    expedition_run.tscn      # local playable vertical slice
  assets/CREDITS.md
  assets/sfx/                # silent placeholder clips (see assets/sfx/README.md)
  addons/                    # pinned plugins only (see VERSIONS.md)
  tools/smoke_expedition.gd      # headless expedition smoke
  tools/smoke_sfx_pool.gd        # headless SfxPool + bus layout smoke
  tools/smoke_nakama_client.gd   # headless Nakama session/RPC smoke
```

## Rules

- Typed GDScript. Server authority: client sends intents; never trust client amounts.
- `_process` / `_physics_process`: no allocations, no node path lookups; cache in `_ready`; pool everything; MultiMesh for swarms.
- Balance numbers live in `backend/config/balance/`, not client constants.
- No secrets in the project. No banned terms (`python3 scripts/check_banned_terms.py`).

## Play locally (Expedition Run slice)

```bash
# Editor or windowed
godot --path client

# Flow: boot title → Start Run (auto after ~2.5s) → canyon run
# Drag in the lower half of the screen to steer; squad auto-fires forward.
# Pause via HUD. Gates modify squad count; boss appears near end of the stage timer.
# Balance: ../backend/config/balance/expedition.json (repo-relative from client/)
```

## Nakama (local)

```bash
docker compose -f backend/docker-compose.yml up -d
# Optional: build + mount sunscorch.so so rpc_health returns cell_id (see backend/README.md)

godot --headless --path client --script res://tools/smoke_nakama_client.gd
# Offline stub path (no docker):
NAKAMA_SMOKE_OFFLINE=1 godot --headless --path client --script res://tools/smoke_nakama_client.gd
```

`NakamaClient` defaults to REST (`transport=http_rest`) against `127.0.0.1:7350`. Addon pin plan + sha256: `VERSIONS.md`. Do not vendor nakama-godot until that checksum row is filled and reviewed.

## Verify

```bash
godot --headless --path client --quit-after 5
godot --headless --path client --script res://tools/smoke_expedition.gd
godot --headless --path client --script res://tools/smoke_sfx_pool.gd
NAKAMA_SMOKE_OFFLINE=1 godot --headless --path client --script res://tools/smoke_nakama_client.gd
python3 scripts/check_banned_terms.py
```

Addon install order and checksums: `VERSIONS.md`. Do not vendor unpinned plugins.
