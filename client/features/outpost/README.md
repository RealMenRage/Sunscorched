# Feature: Oasis Outpost Hub

Hub scene with building slots driven by `backend/config/balance/buildings.json` (`hub_slots` + `buildings` defs). Shows balance names, placeholder levels, and an inspect panel. No build timers, spend, or client-side grants — server owns economy.

## Public interface

| Symbol | Role |
|---|---|
| `balance_loader.gd` | Loads monorepo `buildings.json`; exposes hub_slots + building defs |
| `outpost_hub.gd` | Spawns labeled slot markers from balance; level badges; inspect panel; selection feedback |
| `outpost_hub.tscn` | Openable hub with dunes, oasis glow, heat haze, HUD panels |
| `heat_haze.gdshader` | Banded shimmer tint placeholder (no screen sample; mobile-safe) |
| `scenes/outpost_hub.tscn` | Thin scene wrapper |

## Files

- `balance_loader.gd`
- `outpost_hub.gd`
- `outpost_hub.tscn`
- `heat_haze.gdshader`

## Tests

```bash
godot --headless --path client --script res://tools/smoke_outpost.gd
```

## Gotchas

- Client shows layout + inspect only; build / upgrade intents are server RPCs.
- Do not hardcode costs or grant resources here — read `buildings.json` / remote config.
- Levels are placeholders (`Lv 1`) until outpost persistence ships.
- Cache slot nodes; `_process` only updates cached positions (no lookups / allocations).
- Heat haze is a tint placeholder — real distortion lands with the art pass.
