# Plan: combat-sim
Status: draft   Owner: Cursor   Approved by: —

## Goal and done criteria

Deterministic server battle simulator (GDD 03 formula), battle log format, casualty routing (home Med-Bay / Overflow Ward / infirmary / PvE / SvS), anti-zeroing hooks that feed the sim result. Done when: pure Go sim has golden logs, exponent in balance table, casualty router covered by table-driven tests, and client only plays back logs.

## Context

- GDD 03 combat + casualty + anti-zeroing; blueprint §2.2 battles; `plans/data-model.md` troops/combat_logs; balance `combat.json`, `troops.json`.

## Design

### Interfaces (RPCs, tables, messages, function signatures)

**Balance keys (`backend/config/balance/combat.json`)**

```json
{
  "max_rounds": 10,
  "stack_exponent": 1.0,
  "def_k": 400,
  "triangle_bonus": 1.25,
  "faction_advantage": 1.10,
  "damage_roll_min": 0.95,
  "damage_roll_max": 1.05,
  "overflow_ward_speed_factor": 0.25
}
```

**Go sim API (`nakama/features/combat`)**

```go
type Stack struct {
  UnitType string // bruiser|sharpshooter|artillery
  Tier     int16
  Count    int64
  ATK, DEF, HP, LETH float64 // per-unit effective after buffs
}
type Side struct {
  LeaderFaction string
  Heroes        []HeroBuff
  Stacks        []Stack // front = bruisers first
}
type BattleInput struct {
  Seed   uint64
  Atk, Def Side
  Context BattleContext // HomeDefense|AttackOutpost|ContestedNode|PvE|SvSCapital
}
type LogEntry struct {
  Round, AtkStack, DefStack int
  Damage float64
  Casualties int64
}
type BattleResult struct {
  Winner string // atk|def|draw
  Log []LogEntry
  AtkCasualties, DefCasualties map[UnitKey]int64
  Seed uint64
}

func Simulate(in BattleInput, cfg CombatConfig) BattleResult
func RouteCasualties(ctx BattleContext, loserLosses map[UnitKey]int64, caps Capacity) RoutedTroops
```

**Damage (GDD 03)**

```
eff_N = N ^ stack_exponent          # default 1.0; tune 0.85–1.0
damage = eff_N * ATK_eff
       * M_triangle * M_faction
       * (1 + LETH_bonus_att - HP_reduction_def)
       * (def_k / (def_k + DEF_eff_target))
       * roll[seed]
casualties = floor(damage / HP_eff_per_unit)
```

**RPCs**

| RPC | Request | Response |
|---|---|---|
| `rpc_resolve_battle` | internal from march/tick — not client-callable with fabricated sides | `{ "log_id", "result_summary" }` |
| `rpc_get_combat_log` | `{ "log_id" }` | `{ "entries": [...], "seed" }` |

Client never sends troop counts as results — only march intents.

**Casualty routing table (loser)**

| Context | Destination | Permanent death |
|---|---|---|
| HomeDefense | 100% Med-Bay; overflow → Overflow Ward (unlimited, 25% speed) | Never |
| AttackOutpost | Infirmary to cap; over: 50% die / 50% light wounded | Yes over cap |
| ContestedNode | Infirmary to cap; over: 30% die | Yes over cap |
| PvE | All light wounded, free heal | Never |
| SvSCapital | Event infirmary; revive at event end | Never |

Offline rally joiners: overflow deaths refunded to wounded (GDD 03).

### Data and state

- Persist `combat_logs` (30 d); apply troop deltas in same tx as battle resolve.
- Targeting: bruisers front; sharpshooters 50% any-row chance (seeded).
- Post-resolve hooks (anti-zeroing): breach → 8 h shield (30 min locked); repeat-target / rally caps / plunder / bully bracket enforced in march feature before sim runs.

### Failure modes and concurrency

- Sim must be pure: same input → identical log (no time, no map iteration randomness).
- Tick worker double-resolve: march row `status` CAS `arriving→resolved`.
- Cap overflow arithmetic uses int64; clamp at 0.

### Security and abuse cases

- Client cannot call sim with arbitrary sides; only server-built `BattleInput` from DB troops.
- Seed from server CSPRNG per battle; stored with log for support replay.
- Modified clients watching logs gain no economy power (rewards/plunder server-side).

## Task split

- [O] Approve formula + casualty matrix + exponent default
- [S] Pure `Simulate` + golden vector tests
- [S] `RouteCasualties` + Med-Bay capacity integration
- [S] Wire march arrival → sim → troop tx → log write
- [H] Export golden JSON fixtures from spreadsheet
- [H] `combat.json` schema

## Test plan

- Unit: triangle/faction multipliers; exponent 0.85 vs 1.0; HomeDefense never kills; AttackOutpost 50% over-cap; seed stability.
- Integration: two marches resolve once under concurrency; log round-trip RPC.
- Load: 1k Simulate/sec CPU budget on cell size.
- Manual: playback log in client debug scene.

## Rollout and rollback

Flag `combat_sim_v1`. Rollback: pause PvP marches via remote config; keep PvE.

## Open questions

- Exact `stack_exponent` for soft launch (start 1.0, retune after internal playtests)?
- Sharpshooter any-row 50% — confirm vs always-backline for Artillery only.
- Draw condition: both sides 0 troops vs round cap with HP remaining — recommend higher remaining power wins.
