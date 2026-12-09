# Client (Godot 4.6, 4.8-compatible APIs)

Portrait mobile client for Sunscorch. Engine pin: `.godot-version` (`4.6.stable`). Renderer: **Mobile**. Physics: **Jolt**. Main scene: `scenes/boot.tscn`. Viewport: 1080×1920.

Design: `docs/blueprint/MASTER_BLUEPRINT.md` §3, loops in `docs/gdd/02-core-loops.md`, map in `docs/ARCHITECTURE.md`. Critical gameplay plans (`expedition-run`, `perf-budgets`, `controls`) must be approved before Phase 3 logic beyond this scaffold.

## Layout

```
client/
  project.godot              # Mobile renderer, Jolt, portrait, autoloads, touch emulate
  .godot-version             # 4.6.stable (APIs kept 4.8-friendly)
  VERSIONS.md                # addon pins + checksums (none vendored yet)
  icon.svg
  core/
    pool_manager.gd          # pre-allocated pools (autoload PoolManager)
    net/nakama_client.gd     # intent-only Nakama facade (autoload NakamaClient)
    telemetry/telemetry.gd   # event buffer (autoload Telemetry)
    config/remote_config.gd  # remote config cache (autoload RemoteConfig)
    input/one_hand_drag.gd   # one-thumb horizontal drag (thumb-zone)
    ui/touch_chrome.gd       # shared hit-target + ScrollContainer touch helpers
  features/
    expedition/              # run director, waves, gates, MultiMesh squad/bullets, HUD
    minigames/               # convoy_defense, laser_drilling, glider_run (+ touch HUD)
  scenes/
    boot.tscn / boot.gd      # title beat → expedition run
    expedition_run.tscn      # local playable vertical slice
  assets/CREDITS.md
  addons/                    # pinned plugins only (see VERSIONS.md)
  tools/smoke_expedition.gd  # headless script smoke
```

## Controls (one-handed portrait)

Target: right-thumb play. Critical actions live in the **bottom ~40%** of the screen (`docs/plans/controls.md`).

| Surface | Gesture / control | Notes |
|---|---|---|
| Expedition Run | Horizontal drag in lower ~48% | `OneHandDrag`; vertical ignored; no virtual stick by default |
| Expedition HUD | Pause / Resume button bottom-right | ≥168×72 game px via `TouchChrome` |
| Convoy Defense | Tap Place Turret (thumb zone) or empty ground | Status scrolls if wrapped |
| Laser Drilling | Hold Drill button (or hold anywhere) | Release vents heat |
| Glider Run | Hold Thermal button (or hold anywhere) | Climb while held |
| Boot | Start Run | Large centered hit target |

Shared helpers: `core/ui/touch_chrome.gd` (`class_name TouchChrome`).

- Buttons: `TouchChrome.apply_button` — min size, font, no keyboard focus sticky.
- Readouts / hints: `mouse_filter = IGNORE` so labels never steal taps from drag.
- `ScrollContainer`: `TouchChrome.configure_scroll` — vertical only, `scroll_deadzone = 16`.

### Godot 4.8 touch notes

Engine pin stays **4.6.stable** until CI bumps. Client code prefers APIs that remain valid on **4.8**:

- Project setting `input_devices/pointing/emulate_touch_from_mouse=true` so desktop mouse drag scrolls `ScrollContainer` the same way as a device (4.8 fixed emulated-touch scroll).
- `emulate_mouse_from_touch=true` (default-friendly) keeps GUI buttons working from real fingers.
- `Input.is_emulating_touch_from_mouse()` gates mouse fallbacks in `OneHandDrag` / `TouchChrome` to avoid double-fire under emulation.
- 4.8 Game view can manipulate live `CanvasItem`s (editor tooling); use that when tuning HUD anchors — do not bake editor-only APIs into runtime scripts.
- 4.8 adds stronger native touch on `TabBar` / `PopupMenu`; fine when those land in settings/store UI.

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
# Pause via bottom-right HUD button. Gates modify squad count; boss near end of timer.
# Balance: ../backend/config/balance/expedition.json (repo-relative from client/)
```

Desktop touch check: leave `emulate_touch_from_mouse` on (already in `project.godot`), then click-drag the end-of-run summary scroll and mini-game status scrolls.

## Verify

```bash
godot --headless --path client --quit-after 5
godot --headless --path client --script res://tools/smoke_expedition.gd
godot --headless --path client --script res://tools/smoke_touch_hud.gd
python3 scripts/check_banned_terms.py
```

Addon install order and checksums: `VERSIONS.md`. Do not vendor unpinned plugins.
