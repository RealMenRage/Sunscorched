# GDD 03: Combat, Troops, Heroes and the Protective Battle System

All numbers are starting values in remote-config balance tables (`backend/config/balance/*.json`), not constants in code. The server runs every battle; the client only plays back the server's battle log.

## Troops: the 3-unit triangle

| Unit | Role | Beats (+25% damage dealt) | Weak to |
|---|---|---|---|
| **Vanguard Bruisers** | Close-range heavy shotgunners, front line | Ridgeline Sharpshooters | Arc-Rig Artillery |
| **Ridgeline Sharpshooters** | Long-range harpoon riflemen | Arc-Rig Artillery | Vanguard Bruisers |
| **Arc-Rig Artillery** | AoE plasma mortars on rigs | Vanguard Bruisers | Ridgeline Sharpshooters |

Tiers T1-T10 (T11+ seasonal). Each tier: ATK, DEF, HP, LETH (lethality), LOAD (carry), SPD (march), POW (power score), upkeep (water/hour).

Formation: Bruisers stand in front and absorb hits first; Sharpshooters and Artillery fire from the back. Bruisers are targeted first until a row is broken (Sharpshooters can target any row at 50% chance, so the back line is never fully safe).

## Heroes

- Rarity: Rare, Epic, Legendary (seasonal generations from S2).
- Each hero: faction, troop type affinity, 1 expedition skill (Expedition Run / mini-game), 2 battle skills, 1 passive. Levels 1-80, stars 0-5 (shards), gear (4 slots, crafted from blueprints).
- A march has up to 3 heroes (leader + 2). A defense line has 3.

### Faction counter-wheel and auras

- Wheel: Heliograph > Ironworks > Wardens > Dust-Viper > Heliograph. A march whose **leader** has the advantaged faction gets +10% damage vs the enemy leader's faction (−0% when disadvantaged: we buff the winner instead of punishing the loser, so the wheel matters but never feels like a wall).
- Deployment auras (count the heroes deployed across the leader's march **and** its active rally slots up to 5):
  - 3 matching faction heroes: +5% ATK and DEF for all troops in the march.
  - 5 matching: +10% ATK and DEF and a faction perk (Union +8% march speed, Ironworks +8% HP, Wardens +10% Med-Bay recovery speed for that battle's wounded, Vipers +5% LETH).

### Pity (deterministic, disclosed)

Recruitment ("Signal Flare" pulls):

| Rule | Value |
|---|---|
| Legendary base rate | 1.5% |
| Soft pity | from pull 40, +6% per pull |
| Hard pity | Legendary guaranteed on pull 50 |
| Featured hero 50/50 | Lose the 50/50 once, the next Legendary is the featured hero |
| Counter visibility | Pity counter shown on the banner; carries across banners of the same type |

Rates appear on the banner and in a full table (Apple 3.1.1 and Google Play require odds disclosure; China/Korea/Japan rules are stricter and are covered before any launch there).

## Battle simulation (server)

Deterministic, seeded, max 10 rounds. Each round, every stack attacks once in speed order.

```
damage(attacker_stack → target_stack) =
    sqrt(N_att) * N_att^0.5 * ATK_eff                  # effective units: soft cap on huge stacks = N_att
  * M_triangle      (1.25 if counters target, else 1.0)
  * M_faction       (1.10 if leader wheel advantage, else 1.0)
  * (1 + LETH_bonus_att - HP_reduction_def)
  * DEF_factor      where DEF_factor = K / (K + DEF_eff_target), K = 400 (tunable)
  * roll            uniform [0.95, 1.05] from the battle seed

casualties_target = floor(damage / HP_eff_target_per_unit)
```

Notes for implementers: `sqrt(N) * N^0.5` simplifies to `N`; it is written this way because `docs/plans/combat-sim.md` will tune the exponent (0.85-1.0) to stop single mega-stacks dominating. The exponent is a balance-table value.

Battle log is a compact list of `(round, stack, target, damage, casualties)` tuples. The client animates it. Logs are kept 30 days (Combat Logs table) for support and bug triage.

## Casualty routing: the protective, asymmetric rules

This is the core fix for "24/7 zeroing". The rule in one line: **attacking is risky, defending your home never permanently kills your troops.**

| Situation | Loser's casualties go to | Permanent death? |
|---|---|---|
| **Defending your home outpost** | 100% to **Oasis Med-Bay**. If Med-Bay is full, overflow goes to the **Overflow Ward** (unlimited, recovers at 25% speed, free). | **Never** |
| Attacking a player outpost | Attacker infirmary up to capacity (wounded, heal for resources). Beyond capacity: 50% die, 50% return lightly wounded. | Yes, beyond capacity |
| Contested resource node / city (attacker or defender) | Infirmary up to capacity; beyond capacity: 30% die. | Yes, beyond capacity |
| PvE (beasts, camps, bosses) | All return lightly wounded, heal free over time. | Never |
| SvS Capital Invasion (inside the event zone) | Event infirmary: 100% revived at event end. | Never |

### Anti-zeroing limits

| Rule | Value |
|---|---|
| Post-breach peace shield | When an attack **breaches your wall** (defender loses), you get an automatic **8 h shield**. It cannot be removed by your own attacks for the first 30 min (stops "breach and re-bubble" griefing loops), then attacking breaks it as normal. |
| Repeat-target cooldown | One attacker can hit the same outpost at most 3 times per 24 h. |
| Rally cap on a single target | Max 2 rallies on the same outpost per 6 h. |
| Plunder cap | Only resources above your Warehouse protection are lootable; 1 attacker can loot at most 10% of protected-excess per hit. |
| Power-bracket penalty | Attacking an outpost with < 60% of your power: zero plunder, zero kill points, "Bully" debuff (−20% gather speed, 12 h). Bracket is by **troop power**, not total power, so low-troop whales are not shielded. |
| New-player protection | 7-day beginner shield, removed early only if the player attacks or reaches Citadel 15. |

### Med-Bay recovery

`recovery_per_hour = base(Med-Bay level) * (1 + Outpost-Defense tech + Warden aura + clan help)`. Recovery is free for home-defense wounded (they were defending). Clan members can tap "help" to cut 1% (max 30 helps). Healing can be sped up with speed-ups but never requires spending.

## Rallies and offline joiners (anti officer burnout)

- **Auto-rally queue:** a clan officer schedules rallies (target, start time, join window). Joiners are filled from the queue automatically.
- **Offline joiners:** a player can register a standing "rally preset" (hero + troops + max share of army). While offline, they auto-join scheduled clan rallies within their limits. Wounded go to their infirmary, never die beyond capacity for offline joiners (we refund overflow deaths as wounded, so automation never punishes the player).
- **Event automation:** recurring clan events (Clan Boss, mobilization) can be scheduled weekly once; the game starts them and pings members.
