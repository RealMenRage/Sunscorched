# GDD 05: Cities, Clans, States, Seasons and SvS

## Capturable cities and strongholds

| Tier | Count per State | Garrison | Clan reward while held | Unlock |
|---|---|---|---|---|
| Outposts | 48 | NPC lvl 1-3 | +5% gather in territory radius, territory border | Season week 1 |
| Trade Hubs | 16 | NPC lvl 4-6 | +5% Trading Post tax share, alliance-point income | Week 2 |
| Regional Citadels | 4 | NPC lvl 7-8 | Resource tax: +2% of all gathering in the region goes to the holder's clan store | Week 4 |
| **The Zenith Citadel** (capital) | 1 | Boss garrison | Clan leader becomes **State President**; President assigns titles (buffs/debuffs) | Week 5, first "Zenith War" |

Capture: defeat garrison, then hold for 1 h (Outpost) to 6 h (Citadel) while the clan's "Claim Banner" timer runs. Cities have open windows (scheduled, 2 h, announced in-game and on Discord) so no clan must stay awake 24/7. One clan can hold at most: 6 Outposts, 3 Trade Hubs, 1 Regional Citadel (prevents one clan owning the State).

### Presidency (anti-dictator rules)

- Term: one Zenith War cycle (2 weeks).
- **Max 2 consecutive terms** for the same player **and** the same clan; then a 1-term cooldown.
- Titles: President can grant 4 buff titles and 2 debuff titles. Debuff titles cannot target the same player more than once per week, and cannot be given to players below 70% of the President's power.
- **State vote of no confidence:** if 60% of State players active in the last 7 days (Citadel 15+) vote within 24 h, the President's titles are frozen until the next war.

## Clans

| Feature | Detail |
|---|---|
| Size | 100 members (Clan Hall upgrades: 60 → 100) |
| Ranks | R5 leader, R4 officers (max 8), R3-R1 |
| Territory towers | Clan builds towers to claim map area; territory gives gather +10%, teleport-to-territory, defense +5% for members inside |
| Clan Tech | Shared tree funded by member donations (resources and alliance points); daily donation cap per member; leader picks focus node |
| Rallies | Scheduled rallies, auto-rally queue, offline joiners (GDD 03) |
| Clan Boss | Weekly raid on a canyon crawler brood-mother; damage from rallies and from Expedition Run "boss practice" counts; rewards by tier for all participants |
| Help clicks | Help reduces build/research/heal times (1% or 60 s, max 30 helps per task) |
| Clan Store | Alliance points buy speed-ups, teleports, resources, gear blueprints |
| Leadership hand-off | Leader inactive 7 days: auto-transfer to most active R4 (prevents dead clans) |
| Event automation | Officers schedule weekly recurring events once |

## States (server shards)

A **State** is one world map with its own population, cities and President. Player-facing naming: "State 001", "State 002", etc.

| Rule | Value (remote-config) |
|---|---|
| Registration cap | New State opens when the newest has 4,000 registrations **or** is 7 days old, whichever first |
| Spawn | New players always spawn into the newest open State (chronological aging: no new player lands in a veteran State) |
| Concurrency target | ~1,500 peak CCU per State |
| Low-activity merge | At season end, a State with < 30% of its cap active over 14 days is merged with the closest-age State in the same activity bracket. Players keep everything; cities reset; names with conflicts get a suffix. Merges are announced 2 weeks ahead in-game and on Discord. |
| Migration | Migration window: first 72 h of each season. Rules: Citadel ≥ 10; target State must be younger or same age bracket ±60 days; power cap = target State's 80th percentile power (stops whales farming new States); cost scales with power, 1 free migration every 3 seasons; no migration for 30 days after a merge. |
| Multi-character | One account can have one character per State, max 3 characters; characters share account cosmetics only, never resources. |

Backend note: a State is the unit of sharding. Each State is pinned to one "realm cell" (GDD backend section, `docs/infra/topology.md`).

## Seasons (8 weeks)

| Season | Theme | New content |
|---|---|---|
| S1: The Glass Awakening | Discovery | Base game, first Zenith Wars, launch heroes |
| S2: Dust Storm Exodus | Weather | Dust storms on the map (vision and speed effects), Gen-2 heroes, storm-rig skins |
| S3: Relic Wars | Ancient tech | Relic sites, automaton faction raids, Gen-3 heroes, relic tech track |

Season calendar: week 1 opening (new zone unlock), weeks 2-6 city captures and events, week 6 SvS Prep, week 7 SvS Invasion, week 8 cooldown, rewards, merges, migration window opens.

**Carry-over:** buildings, heroes, troops, main tech all persist. Seasonal tech track, season pass and season currency reset. **Legacy badges** (permanent cosmetic and small permanent buff, max +3% total) record achievements.

## State vs State (SvS)

| Phase | Duration | What happens |
|---|---|---|
| Matchmaking | Week 5 end | Pair States by **top-200 player power sum** (±10%) within the same age bracket. Odd State out gets a bot-free "Expedition Trial" instead. |
| Prep Phase | 6 days | Daily theme gives points: Day 1 building, Day 2 research, Day 3 gathering, Day 4 hero upgrades, Day 5 troop training, Day 6 mixed. State with more points per day wins that day. Days won give the winning State a capital-invasion buff (+2% ATK per day won, max +10%). **Power-bracketed personal rewards:** each player's personal milestones are scaled to their own power, so a small player can max their rewards. |
| Capital Invasion | 24 h | Players teleport across the border into the enemy State (event zone). Fight for the enemy Zenith Citadel. Event-infirmary rules: no permanent deaths. Home outposts in the event are shielded from cross-State attack except within 50 tiles of the capital. |
| Rewards | After | Winning State gets a 1-week resource bonus; personal rewards by points; clan rewards by participation. |

Backend: both States are placed on the same realm cell for the SvS week (cell rebalancing happens in the week-8 maintenance window, so no live migration during the event). See `docs/plans/backend-sharding.md`.
