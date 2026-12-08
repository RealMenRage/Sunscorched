# GDD 01: World, Tone and IP Guardrails

## Pitch

**Sunscorch** is a portrait, one-handed mobile game. You run a nomad scavenger guild across **the Glass Flats**, a desert of sun-fused sand. Short arcade runs and skill mini-games feed a long 4X meta: build an oasis outpost, research tech, raise heroes, join a clan and fight for your State against rival States.

## Setting: the Glass Flats

A century ago a solar-array failure ("the Flash") fused the inland basin into glittering glass plains broken by red canyons. Water is pumped from deep aquifers by oasis condensers. Power comes from **amber cells**: resin-like crystals that store sunlight and glow orange when charged. Guilds live in armored **dust-rigs**: tracked, solar-sailed convoys of copper and canvas.

Threats:

| Threat | Description | Used in |
|---|---|---|
| Burrow-stalkers | Armored desert arthropods that tunnel under glass and surface in swarms. Six legs, mandibles, amber-lit carapace seams. | Expedition Run swarms, world-map beasts |
| Canyon crawlers | Larger, slow burrow-stalker broods that carry egg-sacs; bosses split into stalkers. | Bosses, Clan Boss raids |
| Scrap-raiders | Rival human gangs of salvagers in patchwork rigs. No face paint cults, no vehicle worship. | Raids, PvE camps |
| Rogue automatons | Old array-maintenance robots running corrupted orders. Drones, walkers, siege crawlers. | Drones in runs, Relic sites |

Visual direction: stylized low-poly, warm palette (sun-bleached sand, oxidized copper, teal patina, faded canvas, amber glow). Dust storms as a recurring weather event. No gore. Rated target: ESRB T / PEGI 12 (fantasy violence, in-game purchases).

## The four guilds (factions)

| Guild | Fantasy | Color | Strength | Counter-wheel |
|---|---|---|---|---|
| **The Heliograph Union** | Signal-mirror engineers and scouts who talk by flashing light across the flats | Brass and white | Vision, speed, crit | beats Canyon Ironworks |
| **Canyon Ironworks** | Miners and smelters who armor everything | Rust and charcoal | Defense, HP, siege | beats Oasis Wardens |
| **Oasis Wardens** | Keepers of the condensers; medics and water-priests (secular) | Teal and sand | Healing, shields, sustain | beats Dust-Viper Nomads |
| **Dust-Viper Nomads** | Fast raiders who ride glider-sails and strike from storms | Ochre and black | Burst damage, lethality | beats Heliograph Union |

Lore of the wheel: light blinds the miners in their pits; iron breaks the condenser seals; Warden medics out-last viper raids; vipers strike from storms the Union cannot see through.

## Naming rules

1. Every proper noun is original and checked against the banned list below and a quick web search before it ships.
2. Prefer plain compound English words from the scrap-frontier vocabulary: amber, glass, rig, condenser, harpoon, arc, copper, canvas, canyon, dust, signal, mirror.
3. Do not name things after existing games, films, books or toys, even generic-sounding ones, if a search shows a well-known franchise use.
4. `scripts/check_banned_terms.py` runs in CI and fails on any banned term in game content, client code or the website.

### Banned terms (from the brief, plus additions)

Brief: spice, sandworm, Fremen, Arrakis, stillsuit, ornithopter, guzzoline, war boys. Also banned: "Dune" as a proper name for anything, plus a short list of additions from our own review in `scripts/banned_terms.txt` (for example sandcrawler, Jawa, Tatooine, Immortan, Fury Road, Wasteland as a title word).

The check scans shipped content (`client/`, `backend/`, `website/`, `community/`). Planning docs under `docs/` are exempt so they can record renames like the table below.

### Renames made in Phase 1 (see README "Changes from initial plan")

| Brief name | New name | Why |
|---|---|---|
| Dune Rig Convoy Defense | **Canyon Convoy Defense** | "Dune" ties to the banned franchise. |
| Dune Sharpshooters | **Ridgeline Sharpshooters** | Same reason. |
| Sand-Skiff Supply Run | **Dust-Glider Supply Run** | "Sand skiff" and "desert skiff" are strongly associated with an existing film franchise. |
| sand-crawlers (enemies) | **burrow-stalkers** / **canyon crawlers** | "Sandcrawler" is a franchise vehicle name. Brief already suggests "canyon crawlers". |
| Outriders (heroes, troops, "+6 Outriders" gate, "Linked Outrider" role) | **Rigrunners** (`+6 Rigrunners`, "Linked Rigrunner") | *Outriders* is a registered video-game title by a major publisher. **Needs Nimish sign-off.** |
| The Sunspire Capital | **The Zenith Citadel** | "Sunspire" is a well-known zone in a major MMO. **Needs Nimish sign-off.** |

Everything else in the brief (Glass Flats, amber cells, Heliograph Union, Canyon Ironworks, Oasis Wardens, Dust-Viper Nomads, Oasis Med-Bay, harpooners, arc-casters, season names) passed review.

## Asset licensing

| Source | License | Rule |
|---|---|---|
| Poly Haven | CC0 | Free to use; record source URL in `client/assets/CREDITS.md`. |
| Kenney.nl, Quaternius | CC0 | Same. Restyle (palette swap, kitbash) so the game does not look like a stock-asset game. |
| Mixamo | Adobe terms: free for commercial use in a game, but raw files may not be redistributed | Never commit raw Mixamo FBX to a public repo. This repo is private, keep it that way or store in R2. |
| Freesound.org | Mixed per file (CC0, CC-BY, CC-BY-NC) | **Only CC0 or CC-BY.** Never CC-BY-NC (non-commercial). Credit CC-BY in the credits screen. |
| Sonniss GDC bundles | Royalty-free, commercial use allowed | Keep the license PDF in the repo. |
| ElevenLabs | Commercial use needs a paid plan; voice must be a library/designed voice we have rights to | Never clone a real person's voice. Keep generation logs. |
| AI-generated art | Apple and Google allow it; copyright protection may be weak | Use for concepts and placeholders; final hero art should be human-directed and edited. |
