# Feature: Oasis Outpost Hub

Hub scene with building slots driven conceptually by `backend/config/balance/buildings.json` (`hub_slots`). Stub only — build timers and server intents land with the economy plan.

## Public interface

| Symbol | Role |
|---|---|
| `outpost_hub.gd` | Spawns labeled slot markers from embedded starter slot data mirroring buildings.json |
| `outpost_hub.tscn` | Openable hub placeholder |

## Files

- `outpost_hub.gd`
- `outpost_hub.tscn`

## Tests

None yet.

## Gotchas

- Client shows layout only; build / upgrade intents are server RPCs.
- Do not hardcode costs here — read remote config / balance payloads.
