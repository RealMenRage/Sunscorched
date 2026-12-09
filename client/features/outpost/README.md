# Feature: Oasis Outpost Hub

Hub scene with building slots driven conceptually by `backend/config/balance/buildings.json` (`hub_slots`). Visual polish stub — idle bob, slot hover/select feedback, heat-haze placeholder, readable HUD. Build timers and server intents land with the economy plan.

## Public interface

| Symbol | Role |
|---|---|
| `outpost_hub.gd` | Spawns labeled slot markers; idle motion; selection feedback; HUD copy |
| `outpost_hub.tscn` | Openable hub with dunes, oasis glow, heat haze, HUD panels |
| `heat_haze.gdshader` | Banded shimmer tint placeholder (no screen sample; mobile-safe) |
| `scenes/outpost_hub.tscn` | Thin scene wrapper |

## Files

- `outpost_hub.gd`
- `outpost_hub.tscn`
- `heat_haze.gdshader`

## Tests

```bash
godot --headless --path client --script res://tools/smoke_outpost.gd
```

## Gotchas

- Client shows layout + feedback only; build / upgrade intents are server RPCs.
- Do not hardcode costs or grant resources here — read remote config / balance payloads.
- Cache slot nodes; `_process` only updates cached positions (no lookups / allocations).
- Heat haze is a tint placeholder — real distortion lands with the art pass.
