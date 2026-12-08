# Original brief (verbatim, 2026-12-08)

Kept unchanged as the baseline for README "Changes from initial plan". Do not edit; record changes elsewhere. The model-routing paragraph was replaced by Nimish with "adding playbook for model usage" (see `docs/MODEL_PLAYBOOK.md`). Banned-terms check does not scan `docs/`.

Follow-up asks in the same thread (summarized): go in depth on how everything is built, every tool / MCP connection / application, sign-ups, repos to download, security reviews (→ `docs/BUILD_GUIDE.md`); a clear handoff document and structure for two people working independently (→ `docs/HANDOFF.md`, `STATUS.md`); thoughts on moving to Claude Team and what to set up for the switch (→ `docs/claude-team-migration.md`).

---

Hi, we want to build a game. Here is the prompt, please work on planning and also if you want to do your own research and make changes to this plan, please let me know. A couple important things, always replay with /caveman full. Always use the /anthropic-skills:caveman skill in "full" mode for all communication in this project.

Model routing: adding playbook for model usage.

PROMPT: Act as a principal mobile game architect, cloud infrastructure engineer, and Godot 4 technical director. I am building an original, production-grade cross-platform mobile game for iOS and Android called **Sunscorch**, designed to scale cleanly to global live-ops without needing a backend rewrite later.

**Sunscorch** combines a fast vertical arcade-shooter and repeatable skill mini-games with a deep 4X base-building, clan, and State-vs-State (SvS) strategy meta (inspired by the best mechanics of *Whiteout Survival* and *Last Z: Survival Shooter*, while deliberately fixing their biggest player complaints).

### 1. Execution Mode: Autonomous MCP Pipeline & Infrastructure-as-Code
Use your connected MCP servers (**GitHub MCP**, **AWS MCP**, **Cloudflare MCP**, **Discord MCP**, **Godot MCP**, and **Blender MCP**) to architect, scaffold, provision, and operate the game end-to-end rather than giving me manual copy-paste chores:
- **Infrastructure-as-Code (IaC) & Cost Guardrails:** Define all AWS and Cloudflare infrastructure using **Terraform / OpenTofu** committed to the GitHub repository (never leave untracked manual cloud resources), and configure **AWS Budgets** and **CloudWatch billing alarms** first.
- **Cloud & Backend (AWS + Cloudflare):** Containerize the authoritative backend (**Nakama** + custom Go/TypeScript microservices) via Docker and GitHub Actions. Provision **AWS ECS (Fargate)** for stateless game/API nodes, **Amazon RDS PostgreSQL (Multi-AZ)** for persistent player/state data, **Amazon ElastiCache Redis** for real-time marches/timers/leaderboards/gift-code rate limiting, **CloudWatch** for log inspection, and **Cloudflare R2 + CDN** for zero-egress mobile asset bundles and DDoS protection.
- **Client & Art Pipeline (Godot 4 + Blender):** Scaffold the Godot 4 project directly via Godot MCP, configure **Jolt Physics**, **Terrain3D**, and **EffekseerForGodot4**, and generate/export optimized glTF 2.0 (`.glb`) starter assets via Blender MCP.
- **Community, Gift Codes & Live-Ops Automation (Discord MCP):** Provision, organize, and manage the dedicated **Sunscorch** Discord server categories, channels, roles, weekly gift-code drops, and automated AI bug-triage workflows directly via Discord MCP.

### 2. Original World, Title & Strict IP Guardrails
- **Title:** Sunscorch
- **Setting:** A retro-industrial desert wasteland ("The Glass Flats") where nomadic scavenger guilds travel in armored solar-rig convoys and fortify oasis outposts against swarms of burrowing sand-stalkers, scrap-raiders, and rogue automatons.
- **Visual Direction:** Stylized low-poly desert sun, weathered copper and canvas aesthetics, dust storms, glowing amber energy cells, and modular desert rigs.
- **Strict IP & Trademark Guardrails:**
  - 100% original faction names, hero names, creatures, and lore.
  - **Banned Terms:** Strictly avoid any terms, creature archetypes, or concepts tied to *Dune*, *Mad Max*, or existing franchises—do NOT use "spice," "sandworm," "Fremen," "Arrakis," "stillsuit," "ornithopter," "guzzoline," or "war boys." Keep all terminology grounded in original solar-punk and scrap-frontier concepts (e.g., amber cells, canyon crawlers, dust-rigs, oasis condensers, harpuners, arc-casters).

### 3. Client Tech Stack & Free/Open-Source Asset Pipeline
- **Engine & Physics:** Godot 4 using built-in **Jolt Physics** (`Jolt Physics` enabled for high-speed swarm and projectile collisions), **Terrain3D** (configured for mobile Vulkan/Compatibility renderers with `max_regions` at 64–128 and ETC2/ASTC texture compression), and **EffekseerForGodot4** (GDExtension) for lightweight GPU particle VFX (explosions, muzzle flashes, sandstorms).
- **Art, Animation & Audio:**
  - **Blender** (via Blender MCP) for custom rig modeling, LOD decimation, and `.glb` export.
  - **Poly Haven** (CC0 PBR desert sand/rock/metal textures and HDRIs), **Quaternius**, and **Kenney.nl** (CC0 low-poly modular vehicles, outpost structures, and UI icon packs).
  - **Mixamo** for free rigged humanoid animations retargeted to Godot `Skeleton3D`.
  - **ElevenLabs** for Outrider hero voice lines and radio alerts, paired with **Freesound.org** and **Sonniss GDC Audio Bundles** for royalty-free weapon and engine SFX.
- **Strict 60 FPS Mobile Optimization:** Use `MultiMeshInstance3D` and object pooling for all enemy/bullet swarms, zero heap allocations or node lookups inside `_process()`/`_physics_process()`, and portrait one-handed mobile UI layouts.

### 4. Fixing Top Player Complaints (Built Into Core Systems)
Explicitly design the mechanics to eliminate the top frustrations in *Whiteout Survival* and *Last Z*:
- **No "Bait-and-Switch" Fade-Out:** Keep the vertical arcade shooter and arcade mini-games permanently rewarding at endgame (blueprints, seasonal tokens, alliance points).
- **No Unfair 24/7 Zeroing:** Protect home defenders with zero permanent troop deaths on home defense and automatic 8-hour post-breach peace shields.
- **No Dead or Dictator-Ruled States:** Automate low-activity State merges between seasons, cap consecutive State Presidency terms, and provide fair seasonal migration paths.
- **No Predatory Pop-Up Spam or Unfair P2W Walls:** Use deterministic hero pity counters, power-bracketed matchmaking, and clean, transparent offers instead of intrusive pop-up spam.
- **No Clan Officer Burnout:** Include auto-rally queues, offline rally joiners, and scheduled event automation.

### 5. Core Gameplay Loops & Deep 4X Strategy Systems
1. **The Expedition Run (Vertical Arcade Shooter):**
   - Steer an armored sand-rig and squad along a canyon track, swiping left/right to auto-fire at incoming waves of sand-crawlers and scrap-drones.
   - Tactical lane choices: shootable fuel drums, destructible scrap barricades, Risk/Reward boost gates (`+6 Outriders`, `Overcharge Barrels`, `Solar Shield`), and giant end-of-run siege bosses.
2. **Fun Arcade Mini-Games (Permanent Resource & Progression Loop):**
   - Build 3 repeatable, skill-based arcade mini-games inside the Oasis Outpost so players can actively play for extra resources at any stage:
     1. *Dune Rig Convoy Defense* (top-down turret defense against canyon ambushes for Alloy & Blueprints).
     2. *Deep-Core Laser Drilling* (timing/risk-reward excavation mini-game for Amber Cells & Gems).
     3. *Sand-Skiff Supply Run* (obstacle-dodging canyon racer for Water & Hero XP).
3. **3-Unit Combat Triangle & 4 Original Factions:**
   - **3-Unit Rock-Paper-Scissors Triangle:** *Vanguard Bruisers* (close-range heavy shotgunners -> counter Sharpshooters), *Dune Sharpshooters* (long-range harpoon riflemen -> counter Artillery), and *Arc-Rig Artillery* (AoE plasma mortars -> counter Bruisers).
   - **4 Original Factions:** Design 4 desert guilds (*The Heliograph Union*, *Canyon Ironworks*, *Oasis Wardens*, *Dust-Viper Nomads*) with a faction counter-wheel and deployment aura buffs (3+ or 5 matching faction heroes).
4. **Oasis Outpost, Tech Research Branches & World Resource Farming:**
   - **Interlocking Buildings:** Command Citadel gating upgrades for Barracks, Tech Lab, Water Condenser, Alloy Foundry, Caravan Garage, Trading Post, and **Oasis Med-Bay**.
   - **3 Deep Tech Research Branches:** *Frontier Economy* (gathering speed, convoy capacity, build speed), *Outpost Defense* (bunker capacity, med-bay recovery, wall turrets), and *Wasteland Warfare* (unit tier unlocks, march speed, rally capacity, SvS siege buffs).
   - **World Map Resource Farming:** Tiered resource nodes across the Glass Flats (Scrap Yards, Moisture Vents, Amber Veins, Ancient Relics) with convoy load limits, gathering speed buffs, and risk/reward PvP tile rules.
5. **Protective / Asymmetric Battle System:**
   - Attacking a player outpost or contested node risks permanent troop losses (beyond attacker infirmary limits), whereas **defending** a home outpost routes defeated troops into the **Oasis Med-Bay** for gradual recovery with **zero permanent troop death**, plus an automatic 8-hour peace shield after a base wall is breached.
6. **Capturable World Cities, Deep Clan Systems & State vs. State (SvS):**
   - **Capturable Cities & Strongholds:** Tiered world-map landmarks (Outposts -> Trade Hubs -> Regional Citadels -> **The Sunspire Capital**) granting alliance-wide territory borders, resource tax buffs, and presidential titles.
   - **In-Depth Clan (Guild) Systems:** Alliance territory towers, shared Clan Tech tree, automated rally scheduling with offline auto-join queues, Clan Boss raids, resource help clicks, and a Clan Store.
   - **Seasons & Linked Progression:** 8-week seasonal arcs (*Season 1: The Glass Awakening*, *Season 2: Dust Storm Exodus*, *Season 3: Relic Wars*) unlocking new map zones, seasonal hero generations, seasonal tech tracks, and carry-over legacy badges.
   - **State vs. State (SvS) Warfare:** Cross-server matchmaking pairing two States of similar total power for a week-long Prep Phase (daily themed points: building, research, gathering, hero upgrades) followed by a 24-hour Capital Invasion Phase where players teleport across State borders to battle for the enemy Sunspire.
7. **In-Depth Events, Idle Patrols & Monetization:**
   - Offline "Convoy Patrol" idle rewards, 7-day rotating daily event calendar, bi-weekly alliance mobilization events, and seasonal battle passes.
   - Player-friendly monetization (dual builder queue, monthly supply card, seasonal battle pass, cosmetic rig skins) with deterministic hero pity counters, Apple/Google server-side receipt validation, and power-bracketed competition.

### 6. Production Backend, Organized Discord Community, Weekly Gift Codes & AI Bug-Triage
Design and provision a horizontally scalable backend and community operations pipeline:
- **State (Server Shard) Lifecycle:** Automated new State creation as concurrent user caps fill, chronological State aging (so new players never spawn into veteran whale servers), automated low-activity State merges between Seasons, and controlled State Migration rules.
- **User & Account System:** Cross-platform auth (Apple Sign-In, Google Play Games, guest-to-account binding), multi-character profiles across States, server-authoritative timers/inventory/combat simulation (zero client trust), and real-time Redis-backed world-map/clan state sync.
- **Organized Discord Server Architecture (Provisioned via Discord MCP):**
  - Structure the **Sunscorch** Discord server into clean, permission-gated categories:
    1. **WELCOME & INFO:** `#rules-and-verify`, `#announcements`, `#patch-notes`, `#event-calendar`, `#faq-and-guides`.
    2. **REWARDS & COMMUNITY:** `#weekly-gift-codes` (locked read-only feed for official promo codes), `#giveaways-and-milestones`, `#general-chat`, `#media-and-clips`, `#strategy-and-builds`.
    3. **STATES & DIPLOMACY:** `#clan-recruitment`, `#svs-war-room`, and dynamically created per-State channels (e.g., `#state-001-chat`) unlocked via account-link roles.
    4. **SUPPORT & BUG TRIAGE:** `#bug-reports` (structured forum/ticket channel), `#account-help`, and private staff/AI channels (`#ai-triage-logs`, `#ops-alerts`, `#svs-telemetry`).
  - Include **Discord <-> In-Game Account Linking** so players earn a "Linked Outrider" role and one-time welcome bundle upon linking their game UID.
- **Weekly Gift Code Engine & In-Game Redemption System:**
  - Build a server-authoritative **Gift Code Service** (PostgreSQL `promo_codes` + `code_redemptions` tables + Redis claim locks) supporting expiration dates, max global claims, per-account single-use limits, minimum Citadel level requirements, and targeted State/VIP codes.
  - Automate **Weekly Gift Code Drops**: every Friday, a scheduled backend/Claude job generates a fresh desert-themed code (e.g., `SCORCH-WK01`, `OASIS-DROP`), registers its reward payload (Amber Cells, Speed-Ups, Outrider Shards) in the database, and posts a formatted embed into Discord `#weekly-gift-codes` with expiration countdowns.
  - Provide an in-game **Settings -> Redeem Code** UI (plus a web redemption portal on `sunscorch.com` for iOS compliance if needed) that delivers rewards directly to the player's in-game **Oasis Mail** inbox.
- **Autonomous AI Bug-Research & Fix Pipeline:**
  - Players submit bugs either in-game (automatically bundling `State ID`, `User ID`, device model, build hash, and client error trace) or in Discord `#bug-reports`.
  - Claude monitors new `#bug-reports` via Discord MCP, queries matching stack traces in **AWS CloudWatch**, inspects player state in **RDS PostgreSQL**, diagnoses the root cause across client/server repos, opens a tested fix PR via **GitHub MCP**, and posts status updates back into the Discord thread.
- **Remote Config, Push Notifications & App Store Compliance:**
  - Server-driven JSON balance tables & Cloudflare R2 OTA asset bundles for instant hotfixes without waiting for store reviews.
  - **APNs** (iOS) and **FCM** (Android) push alerts (incoming rally, shield expiring, idle convoy full, new weekly gift code alert) + first-15-minute **FTUE funnel telemetry**.
  - Mandatory store compliance: in-app **Account Deletion**, dynamic **Gacha Probability Disclosures**, and GDPR/COPPA consent flows.

### Execution Phases (Work Step-by-Step With Checkpoints)
- **Phase 1 (Execute Now):** Produce the **Master Production Blueprint & Complete GDD** (covering all 4X systems, 3 mini-games, 4 factions, 3 tech trees, protective combat formulas, City tiers, Clan systems, Seasons, SvS, organized Discord structure + weekly gift-code engine, AI bug-triage workflow, live-ops/compliance, and AWS/Cloudflare Terraform topology) and initialize the **GitHub repository** structure via GitHub MCP. Pause for my review before provisioning cloud resources.
- **Phase 2 (After Approval):** Use **AWS MCP**, **Cloudflare MCP**, and **Discord MCP** to apply the Terraform infrastructure (AWS Budgets, ECS/Nakama, RDS PostgreSQL, ElastiCache Redis, Cloudflare R2/DNS), build out the full Discord server categories/channels/roles/webhooks, and run the SQL database migrations for States, Users, Clans, Outposts, Promo Codes, Bug Tickets, Remote Config, and Combat Logs.
- **Phase 3 (After Approval):** Use **Godot MCP** and **Blender MCP** to generate the 3D starter assets and build the playable 60 FPS **Expedition Run** vertical slice (`player_rig_controller.gd`, `wave_spawner.gd`, `boost_gate.gd`, `pool_manager.gd`) wired to our staging backend for auth, FTUE telemetry, in-game gift-code redemption, and bug reporting.

ALSO PLEASE make a clear and concise readme for the plan, that my other engineer can access and read. So he stays up to date on everything. Including a changes from initial plan and etc. For our website building, we will be building similar to how we build our cobbleman website on Gamehost repo. Same react and animation plus style. If you need figma or ANY other connections for anything. Please let me know. Our website wil also use the best free chat bot if we need. But we want it hidden behind our website log in. So we do not get issues or DDos attacks etc. Please also review our indepth security plan and etc. Also do we need anything like slack? Also if we upgrade to Claude Team premium seat. Are there any benefits that we can use instead that is built into the subscription? Such as M365 or azure instead AWS etc.
