# Plan: controls
Status: draft   Owner: Cursor   Approved by: —

## Goal and done criteria

One-handed portrait input layer for Expedition Run and mini-games: thumb-zone drag, dead zones, haptics, accessibility (text scale, colorblind-safe, haptics toggle). Done when: shared `InputLayer` API is specified, Expedition drag→lane mapping is deterministic with the sim tick, and FTUE teach prompts are listed.

## Context

- GDD 02 Expedition (drag L/R, auto-fire) + mini-game inputs; GDD 07 accessibility; CLAUDE.md controls critical system; Phase 3 slice; `plans/expedition-run.md` 20 Hz input log.

## Design

### Interfaces (RPCs, tables, messages, function signatures)

No server RPCs beyond run input log format. Client:

```gdscript
# client/core/input/input_layer.gd
class_name InputLayer
signal lane_axis_changed(axis: float)   # -1.0 .. 1.0
signal tap(position: Vector2)
signal hold_started(position: Vector2)
signal hold_ended(position: Vector2)
signal drag(position: Vector2, delta: Vector2)

func set_mode(mode: StringName) -> void  # expedition|convoy|drill|glider|ui
func set_enabled(on: bool) -> void
func calibrated_axis() -> float          # after deadzone + curve
```

```gdscript
# client/features/expedition/player_rig_controller.gd
# Reads InputLayer at physics tick; writes lane position into sim + recorder
func _physics_process(delta: float) -> void  # fixed step; no alloc
```

**Expedition mapping**

| Gesture | Effect |
|---|---|
| Thumb drag horizontal in lower 45% screen | Lane axis; vertical ignored |
| Release | Axis eases to 0 over 80 ms (tunable) |
| No virtual joystick chrome in default | Optional faint lane guide during FTUE only |

**Deadzone / curve (`controls.json` remote)**

```json
{
  "deadzone": 0.08,
  "response_curve": 1.25,
  "ease_ms": 80,
  "invert_x": false,
  "haptics_on_gate": true,
  "haptics_on_hit": true
}
```

**Mini-game modes**

| Mode | Primary | Secondary |
|---|---|---|
| Canyon Convoy Defense | Tap place turret on mount | Drag rotate selected |
| Deep-Core Laser Drilling | Hold drill; release vent | Tap green window |
| Dust-Glider Supply Run | Hold climb thermal | Tilt/drag steer |

**Accessibility**

- Text scale 100–150% (Settings); no clipped FTUE.
- Faction colors: colorblind-safe palette variants (deuteranopia option).
- Haptics master toggle; respect OS reduce-motion → disable non-essential shake.
- One-handed: all critical actions reachable in bottom 40% (portrait).

**Input log (expedition)**

- Sample axis @ 20 Hz into ring buffer; compress for `rpc_run_submit`.
- Must match sim fixed step (record tick index, not wall ms alone).

### Data and state

- Settings persisted locally + server `player_settings` JSON on account.
- FTUE overlays: run1 drag teach, boost-gate teach, boss weak-point teach — telemetry `ftue_control_*`.

### Failure modes and concurrency

- Multi-touch: primary finger only for lane; second finger ignored in expedition mode.
- Interrupted by OS call: pause run; axis reset; ticket still valid until expiry.
- Aspect ratios / notches: safe-area insets shrink playfield, not thumb zone.

### Security and abuse cases

- Injected touch events via accessibility APIs: still bound by server bounds/replay (expedition-run).
- Macro timing: verifier + duration bounds.

## Task split

- [O] Approve thumb-zone + deadzone defaults
- [S] InputLayer + expedition rig controller wiring
- [S] Input recorder @ 20 Hz aligned to sim
- [S] Settings toggles (haptics, invert, colorblind, text scale)
- [H] FTUE overlay copy + telemetry event names
- [S] Mini-game mode adapters (can follow Phase 5; stub modes now)

## Test plan

- Unit: deadzone/curve mapping table; ease-to-zero timing.
- Integration: recorded axis replays to same lane path in headless sim.
- Manual: right-thumb play 3 min without top-screen reaches; a11y text scale screenshots.
- Device: notch/fold safe-area smoke.

## Rollout and rollback

Remote `controls_profile`. Rollback: widen deadzone / disable ease if overshoot complaints.

## Open questions

- Optional on-screen ghost stick for players who request it? Default off.
- Gyroscope assist for glider — ship off; add if playtests ask.
- Left-hand mode (mirror thumb zone) — include at soft launch or later?
