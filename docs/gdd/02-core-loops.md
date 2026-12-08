# GDD 02: Core Loops, Expedition Run and Mini-Games

## Loop map

```
 Session (5-15 min)                         Day                         Season (8 weeks)
 ┌───────────────────────┐   rewards   ┌────────────────────────┐   ┌───────────────────────────┐
 │ Expedition Run         │ ─────────▶ │ Outpost: build, research│ ─▶│ Season pass, SvS, new zone │
 │ Mini-games (3)         │            │ Heroes, troops          │   │ Legacy badges carry over   │
 │ World map: gather/raid │ ◀───────── │ Clan help, rallies      │ ◀─│ State merge/migration      │
 └───────────────────────┘  power/needs└────────────────────────┘   └───────────────────────────┘
```

Design rule against "bait-and-switch fade-out": every arcade mode pays a reward that stays useful forever. At endgame they pay **blueprints** (gear crafting), **season tokens** (season store, pass XP) and **alliance points** (clan store, clan tech). Rewards scale with Citadel level so a level-30 player is not playing for level-5 rewards.

Anti-farming: arcade rewards have a daily **full-reward allowance** (default 10 runs per mode, remote-config). After that a run pays 20% and still counts for event points. No energy wall: you can always play.

## 1. Expedition Run (vertical arcade shooter)

Portrait. The rig drives "up" the screen along a canyon track. Player drags left/right; the squad auto-fires forward.

| Element | Behavior |
|---|---|
| Rig + squad | Squad is a crowd of 1-200 Rigrunners rendered with one `MultiMeshInstance3D`. Squad size = firepower and HP pool. |
| Enemies | Burrow-stalker swarms (surface from sand in waves), scrap-drones (strafe), raider buggies (ram). |
| Lane objects | Fuel drums (shoot to explode, AoE), scrap barricades (HP walls; break for scrap), ramps. |
| Boost gates | Pairs of gates across lanes: `+6 Rigrunners`, `x2 Rigrunners`, `Overcharge Barrels` (fire-rate +50% for 10 s), `Solar Shield` (absorb 1 hit wave), and negative gates (`-10`, `/2`). Gates can be shot to raise their value (Last-Z-style risk/reward). |
| Boss | End-of-run siege boss (canyon crawler brood-mother, raider war-rig, automaton siege walker). Weak points; boss splits into stalkers. |
| Run length | 90-150 s. 3 stars: finish, keep >50% squad, no shield break. |
| Rewards | Alloy, hero XP, blueprint fragments, season tokens. Stage clears unlock outpost features in FTUE. |

Endless mode "Storm Front" unlocks at Citadel 10: weekly seeded leaderboard per State and per power bracket.

### Determinism and anti-cheat

The run is simulated on the client (real-time server sim of a twitch game is not practical on mobile). We still give the client zero authority over rewards:

1. Server issues `run_ticket {seed, stage_id, loadout_hash, issued_at}` signed with HMAC.
2. Client plays the run with that seed (spawns, gate values, drops are all seed-derived).
3. Client submits `{ticket, input_log (compressed lane positions @ 20 Hz), result_summary}`.
4. Server checks: ticket valid and unused; duration within bounds; result within the max possible for that seed and loadout (precomputed bound table); rewards come from a server table, never from the client.
5. A sample (5%, plus all leaderboard top 100) is re-simulated headless by a Go "replay verifier" worker. Mismatch flags the account.

This is why the run logic must be **deterministic** (fixed-step 60 Hz, seeded PRNG, no frame-time-dependent gameplay). Jolt physics is used for collision queries only, not for gameplay-critical motion; bullets use analytic hit tests. See `docs/plans/expedition-run.md` (Opus writes it before Phase 3 code).

### Performance budget (iPhone 11 / Snapdragon 730 class, 60 FPS)

| Budget | Value |
|---|---|
| Frame | 16.6 ms; target 12 ms CPU, 12 ms GPU |
| Draw calls | < 120 |
| Triangles on screen | < 150k |
| Active enemies | 300 (MultiMesh), bullets 500 (pooled, MultiMesh) |
| Heap allocations in `_process`/`_physics_process` | 0 (pre-allocated pools, cached node refs, typed arrays) |
| Texture memory | < 300 MB, ASTC 6x6 (iOS + modern Android), ETC2 fallback |

## 2. Mini-games (inside the Oasis Outpost)

Each is a separate scene sharing the pool manager and input layer. 60-120 s per play.

### 2a. Canyon Convoy Defense

Top-down. Your convoy crawls along a canyon floor; ambushes come from both rims. Tap to place up to 4 turrets (harpoon, arc-caster, mortar, flak) on rig mount points; drag to rotate. Waves: raiders, drones, stalkers. Pays **Alloy and Blueprints**. Skill: placement, target priority, triangle matchups (turret types mirror the 3-unit triangle so it teaches combat).

### 2b. Deep-Core Laser Drilling

Timing and push-your-luck. Hold to drill down through strata; a heat bar rises; release to vent. Each layer has a hit window (tap in the green band for a clean cut, bonus). Deeper = richer veins and more hazard (gas pockets, cave-ins). Cash out any time; overheat loses the unbanked haul. Pays **Amber Cells and Gems** (gems capped daily). Gem payout is a fixed table by depth, disclosed in the info panel (not random), so it is not a loot box.

### 2c. Dust-Glider Supply Run

Side-on endless racer. Glide a sail-board through canyon gaps, ride thermals (hold to climb), dodge rock arches and drone nets, collect water canisters. Pays **Water and Hero XP**. Weekly ghost race against clan-mates.

## 3. Idle: Convoy Patrol

A patrol rig earns resources while offline, up to a 12 h cap (16 h with monthly supply card). Claim in one tap. Push notification when full (opt-in).

## FTUE (first 15 minutes)

| Minute | Beat | Telemetry event |
|---|---|---|
| 0-1 | No login wall: guest account created silently. Cold open: first Expedition Run. | `ftue_run1_start/complete` |
| 1-3 | Arrive at the oasis. Build Water Condenser (instant). | `ftue_build_condenser` |
| 3-5 | Recruit first hero (guaranteed Epic, faction choice). | `ftue_hero_recruit` |
| 5-8 | Run 2 with hero; unlock Canyon Convoy Defense. | `ftue_minigame1` |
| 8-11 | World map: send first gather convoy; meet the Convoy Patrol. | `ftue_gather` |
| 11-15 | Join a recommended clan (auto-suggest by language and activity); prompt to link Apple/Google to protect progress. | `ftue_clan_join`, `ftue_account_link` |

Funnel is tracked per step with drop-off dashboards. Any step with >8% drop gets a fix ticket.
