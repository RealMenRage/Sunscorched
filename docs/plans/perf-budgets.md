# Plan: perf-budgets
Status: draft   Owner: Cursor   Approved by: —

## Goal and done criteria

Enforce client performance budgets (GDD 02) for Expedition Run and shared systems: frame time, draw calls, triangles, MultiMesh swarms, zero alloc in process loops, texture memory. Done when: budgets are documented as CI/manual gates, pool manager API is specified, profiling checklist exists for iPhone 11 / SD 730 class, and Effekseer adoption has a perf gate.

## Context

- GDD 02 performance budget; blueprint §3 client stack; decisions: Terrain3D limited, GPUParticles default, Effekseer after test; CLAUDE.md rule 7; Phase 3 vertical slice gate (60 FPS).

## Design

### Interfaces (RPCs, tables, messages, function signatures)

No server RPCs. Client contracts:

```gdscript
# client/core/pool_manager.gd
class_name PoolManager
func prewarm(key: StringName, scene: PackedScene, count: int) -> void
func acquire(key: StringName) -> Node
func release(key: StringName, node: Node) -> void
func stats() -> Dictionary  # in_use, free, peak per key
```

```gdscript
# client/core/perf_hud.gd (debug builds)
# Shows: fps, frame_ms, draw_calls, prims, pool peaks, alloc delta (debug only)
```

**Budget table (reference device: iPhone 11 / Snapdragon 730, 60 FPS)**

| Metric | Budget | Gate |
|---|---|---|
| Frame wall | ≤ 16.6 ms | Soft fail if p95 > 18 ms on slice scene |
| CPU / GPU target | ~12 ms each | Profiler |
| Draw calls | < 120 | Godot monitor |
| Tris on screen | < 150k | |
| Active enemies | ≤ 300 MultiMesh | |
| Bullets | ≤ 500 pooled MultiMesh | |
| Alloc in `_process` / `_physics_process` | **0** | Code review + debug counter |
| Texture memory | < 300 MB | ASTC 6x6 / ETC2 |
| Audio voices | ≤ 32 concurrent | |

**Rendering rules**

- Expedition: pooled canyon chunks (not Terrain3D).
- World map / outpost backdrop: Terrain3D allowed; baked mesh fallback if mobile path fails.
- Swarms: one `MultiMeshInstance3D` per archetype; no per-unit Node3D.
- VFX: `GPUParticles3D` default; Effekseer only after A/B frame cost < 1.5 ms on reference device.
- No node lookups (`get_node`, `$`) in process loops — cache in `_ready`.
- Typed arrays / prealloc; forbid `Array` resize hot paths.

**CI / tooling**

```bash
# scripts/client/check_perf_rules.py — static: forbid get_node in _process bodies (heuristic)
# Manual: Godot profiler capture committed under artifacts/perf/<date>/
```

### Data and state

- Remote config `perf_quality`: `low|mid|high` toggles shadow, particle %, chunk density.
- First launch picks quality from simple GPU/RAM heuristic; user override in Settings.

### Failure modes and concurrency

- Pool exhaustion: grow by fixed step once, log metric; never allocate per frame unbounded.
- Thermal throttle: detect fps drop → auto step down `perf_quality` one tier with toast once/session.

### Security and abuse cases

- N/A for economy. Debug HUD stripped from release exports.
- `.pck` OTA data-only (no scripts) — perf packs cannot ship code.

## Task split

- [O] Approve budgets + Effekseer gate criteria
- [S] PoolManager + MultiMesh enemy/bullet paths
- [S] Perf HUD + quality tiers
- [H] Static `check_perf_rules.py`
- [H] Reference-device profiling checklist in `client/README.md`
- [S] Effekseer spike scene + go/no-go note in LESSONS

## Test plan

- Unit: pool acquire/release leak test (peak returns to 0).
- Integration: expedition slice 3 min soak; p95 frame < 18 ms on mid quality (CI device farm later; local manual now).
- Load: 300 enemies + 500 bullets simultaneous.
- Manual: iPhone 11 / mid Android capture screenshots of monitors.

## Rollout and rollback

Ship mid quality default. Rollback: force `low` via remote config if crash/thermal spikes.

## Open questions

- Exact reference Android SKU for CI loaner devices?
- Metal vs Vulkan variance — budget headroom 10% on Android?
- World-map Terrain3D separate budget doc later, or extend this plan at Phase 4?
