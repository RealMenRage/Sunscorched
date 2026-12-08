# GDD 04: Oasis Outpost, Tech Research and World-Map Farming

## Resources

| Resource | Source | Main sink |
|---|---|---|
| Water | Water Condenser, Moisture Vents, Dust-Glider Supply Run | Troop upkeep, training, healing |
| Scrap | Scrap Yards, barricades in runs | Buildings, rig parts |
| Alloy | Alloy Foundry (refines scrap), Canyon Convoy Defense | Higher-tier buildings, gear, T6+ troops |
| Amber Cells | Amber Veins, Deep-Core Laser Drilling | Research, energy for turrets |
| Relic Shards | Ancient Relics (contested), Clan Boss | Late tech, hero gear upgrades |
| Gems (premium) | IAP, achievements, events, capped mini-game payouts | Speed-ups, recruitment, cosmetics |
| Blueprints | All arcade modes, events | Gear crafting (endgame sink for arcade play) |
| Season tokens | Arcade modes, season tasks | Season store, pass XP |
| Alliance points | Clan activities, rallies, help | Clan store, clan tech |

## Buildings

Command Citadel (CC) gates everything: no building can exceed CC level. Max CC 30 at launch (30+ via season "Ascension" tiers later).

| Building | Function | Key gate |
|---|---|---|
| **Command Citadel** | Gates all levels; march slots (1 at CC1, up to 5) | Needs Wall, Barracks, Tech Lab at CC−1 |
| Outpost Wall | Defense HP, garrison bonus, breach threshold | Needs CC level |
| **Barracks** (x3: one per troop type) | Train troops, tier unlocks | Tier also needs Wasteland Warfare tech |
| **Tech Lab** | Research queue | Needs Amber storage |
| **Water Condenser** | Water production | |
| **Alloy Foundry** | Converts scrap to alloy | CC5 |
| **Caravan Garage** | March capacity, convoy load, gather rigs | |
| **Trading Post** | Clan resource transfers (tax 10%), daily merchant (fixed prices, no gacha) | CC6 |
| **Oasis Med-Bay** | Home-defense wounded capacity and recovery speed | |
| Infirmary | Attack/field wounded capacity | |
| Warehouse | Protected (unlootable) resources | |
| Arcade Hall | Hosts the 3 mini-games; level raises reward tier | CC3 |
| Signal Tower | Scouting, incoming-attack warnings, rally list | CC4 |
| Hero Hall | Hero upgrades, gear forge | |
| Embassy | Clan reinforcement capacity | CC8 (clan join) |

Build time curve: `t(L) = t0 * 1.28^L` (tunable), capped at 4 days real time for any single build at CC30 before buffs. **Dual builder queue** is a paid convenience (monthly card) but a second builder is also granted free for 3 days every season to avoid a hard wall.

## Tech research: three branches

Each branch is a tree of ~40 nodes over 10 tiers; tiers unlock by Tech Lab level. Research costs Amber and Alloy plus time.

| Branch | Theme | Sample nodes |
|---|---|---|
| **Frontier Economy** | Growth | Gathering speed (+3%/lvl), convoy load (+5%/lvl), build speed, research speed, Convoy Patrol cap, Warehouse protection |
| **Outpost Defense** | Safety | Med-Bay capacity and recovery, wall HP, wall turrets (auto-fire in defense battles), garrison DEF, Overflow Ward speed, shield duration on breach (+30 min, max +2 h) |
| **Wasteland Warfare** | Power | Troop tier unlocks (T4, T7, T10), ATK/DEF/HP/LETH per troop type, march speed, rally capacity, infirmary capacity, SvS siege damage (only active during SvS) |

Seasonal tech tracks: each season adds a 4th short track (10 nodes) that resets each season, so returning players can catch up without the main tree resetting.

## World map: the Glass Flats

Per State: a 1200 x 1200 tile grid (hex not needed; square tiles with 8-way paths). Zones form concentric rings: outer Fringe (levels 1-3 nodes, beginner area), Canyonlands (4-6), Glass Core (7-8), and the center with the State capital.

### Resource nodes

| Node | Yields | Levels | PvP rule |
|---|---|---|---|
| Scrap Yards | Scrap | 1-8 | Safe in Fringe; contestable elsewhere |
| Moisture Vents | Water | 1-8 | Same |
| Amber Veins | Amber Cells | 3-8 | Always contestable |
| Ancient Relics | Relic Shards | 6-8, few per map | Contestable; only in clan territory or neutral Glass Core; attacking gives 0 plunder from the node's owner outpost |

Convoys: each gather march has load = troop LOAD x Caravan Garage bonus. Node level gates required march power. Gathering speed buffs from tech, heroes, clan territory (+10%).

Risk/reward: Fringe nodes are PvP-safe but slow. Core nodes are 2-3x faster but contestable. Gathering troops attacked on a node follow "contested node" casualty rules (GDD 03).

### Movement and timers

Marches move at server-computed speed along a straight-line path with terrain multipliers. Arrival times are server timestamps; Valkey sorted sets hold march arrival events; a tick worker resolves arrivals at ±100 ms precision. Client shows interpolated position only.
