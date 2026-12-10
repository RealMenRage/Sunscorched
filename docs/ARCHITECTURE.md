# Architecture and Feature Locations

The map every session reads instead of exploring. Keep it current: a PR that adds, moves or removes a feature updates the table in the same PR.

## Principle: feature-based modules

Code is grouped by **game feature**, not by technical layer. One feature = one folder per side (server, client), with its own tests, config and README. A session working on gift codes opens `features/giftcodes/` and nothing else.

Rules:

1. A feature folder owns its data access, logic, RPC/API handlers, tests and a `README.md` (≤ 30 lines: purpose, public interface, files, tests, gotchas).
2. Features talk to each other only through the feature's **public interface** (Go: exported functions in `api.go`; GDScript: the feature's autoload/service script). No reaching into another feature's internals.
3. Shared code lives in `platform/` (server) or `core/` (client), and only when two or more features need it.
4. Balance numbers live in `backend/config/balance/<feature>.json`.
5. Files stay small: aim < 400 lines; split by responsibility when bigger. Small files make retrieval cheap.

## Layout (target; folders appear as features are built)

```
backend/
  nakama/                       # one Go module loaded by every realm cell
    main.go                     # InitModule: registers each feature
    platform/                   # db tx helpers, valkey, auth context, logging, errors, ids
    features/
      router/                   # state → cell routing RPC
      accounts/                 # profile, characters, linking, deletion
      outpost/                  # buildings, timers, builders
      research/                 # tech trees
      troops/                   # training, healing, med-bay
      heroes/                   # recruitment, pity, gear
      combat/                   # deterministic battle sim + casualty routing
      worldmap/                 # tiles, nodes, marches
      clans/                    # clans, rallies, territory, clan tech
      cities/                   # capture, presidency
      seasons/  svs/  events/
      mail/                     # Oasis Mail
      economy/                  # wallet ledger, grants
  services/                     # stateless Go frontier services
    giftcode/  iap/  push/  bugintake/  replayverify/  discordbot/
  db/migrations/                # NNNN_<feature>_<change>.up.sql
  config/balance/               # <feature>.json + schema/
client/
  core/                         # pool_manager, net (Nakama), telemetry, config, input, ui/touch_chrome
  features/
    expedition/                 # player_rig_controller, wave_spawner, boost_gate, boss, run_hud
    minigames/convoy_defense/  minigames/laser_drilling/  minigames/glider_run/
    outpost/  worldmap/  heroes/  clans/  store/  mail/  settings/  ftue/
  assets/                       # shared art/audio; feature-only assets live in the feature
website/                        # Cobble-style static site (see website/README.md)
infra/terraform/                # modules per AWS/Cloudflare concern
community/discord/              # Discord desired state
```

## Feature locations

| Feature | Design | Plan | Server | Client | Balance | Tests |
|---|---|---|---|---|---|---|
| State routing / realm cells | blueprint §2.1 | plans/backend-sharding.md | nakama/features/router | core/net | — | router tests |
| Accounts, auth, deletion | GDD 07 | plans/auth.md | nakama/features/accounts (`rpc_bootstrap_guest` stub) | core/net (`bootstrap_guest`), features/settings | — | accounts tests |
| Expedition Run | GDD 02 | plans/expedition-run.md | services/replayverify | features/expedition | expedition.json | sim determinism tests |
| Mini-games | GDD 02 | — | nakama/features/events (rewards) | features/minigames/* | minigames.json | |
| Outpost + timers | GDD 04 | plans/economy.md | nakama/features/outpost | features/outpost | buildings.json | |
| Research | GDD 04 | plans/economy.md | nakama/features/research | features/outpost | research.json | |
| Troops + Med-Bay | GDD 03 | plans/combat-sim.md | nakama/features/troops | features/outpost | troops.json | |
| Heroes + pity | GDD 03 | plans/economy.md | nakama/features/heroes | features/heroes | heroes.json | pity tests |
| Combat | GDD 03 | plans/combat-sim.md | nakama/features/combat | (log playback) | combat.json | golden battle logs |
| World map + marches | GDD 04 | plans/backend-sharding.md | nakama/features/worldmap | features/worldmap | worldmap.json | |
| Clans, rallies | GDD 05 | — | nakama/features/clans | features/clans | clans.json | |
| Cities, presidency | GDD 05 | — | nakama/features/cities | features/worldmap | cities.json | |
| Seasons, SvS | GDD 05 | plans/backend-sharding.md | nakama/features/seasons, svs | — | seasons.json | |
| Store, IAP, wallet | GDD 06 | plans/store-iap.md | services/iap, nakama/features/economy | features/store | store.json | receipt + ledger tests |
| Gift codes | GDD 07 | plans/giftcodes.md | services/giftcode | features/settings | giftcodes/ | concurrency tests |
| Oasis Mail | GDD 07 | — | nakama/features/mail | features/mail | — | |
| Push | GDD 07 | — | services/push | core | — | |
| Bug intake + AI triage | GDD 07 | plans/ai-triage.md | services/bugintake | features/settings | — | |
| Discord bot + linking | GDD 07 | — | services/discordbot | features/settings | — | |
| Infra | topology.md | — | infra/terraform | — | — | tofu validate |

Status today (Phase 2 start): docs + Terraform skeleton + Discord JSON; critical plans and local scaffolds landing on `cursor/phase2-code-buildout-2119`. Guest auth stub: `rpc_bootstrap_guest` in `nakama/features/accounts` (draft plan — no real secrets). Cloud still unapplied.

## How a session finds things (progressive retrieval)

1. This table → the feature folder.
2. The feature's `README.md`.
3. Symbol lookup (Serena `find_symbol` / `find_referencing_symbols`, or `python3 scripts/ai/repo_map.py <path>`).
4. Read only the function or range needed.
5. Whole files only when most of the file matters.
