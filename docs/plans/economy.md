# Plan: economy
Status: draft   Owner: Cursor   Approved by: —

## Goal and done criteria

Authoritative economy: resources, timers, buildings, research, troop training/healing costs, hero pity pulls, wallet grants/spends, balance JSON layout. Done when: all mutable numbers live in `backend/config/balance/*.json`, grant/spend APIs are transactional with idempotency, pity is deterministic and disclosed, and nightly ledger reconciliation is specified.

## Context

- GDD 04 resources/buildings/tech; GDD 03 pity; GDD 02 reward caps; GDD 06 products; security §5; `plans/data-model.md` inventory + wallet_ledger; `plans/store-iap.md` / `giftcodes.md` grant into mail/ledger.

## Design

### Interfaces (RPCs, tables, messages, function signatures)

**Balance files**

| File | Contents |
|---|---|
| `buildings.json` | per-type level costs, `t0`, time curve `1.28^L`, caps |
| `research.json` | three branches × nodes, costs, effects |
| `troops.json` | T1–T10 ATK/DEF/HP/LETH/LOAD/SPD/POW/upkeep |
| `heroes.json` | roster, skills, shard costs, gear slots |
| `pity.json` | rates, soft/hard pity, featured 50/50 |
| `arcade_rewards.json` | per-mode tables by Citadel; daily full-reward allowance |
| `store.json` | see store-iap |
| `convoy_patrol.json` | offline rates, 12 h / 16 h caps |

**RPCs (`features/outpost`, `research`, `troops`, `heroes`, `economy`)**

| RPC | Request | Response |
|---|---|---|
| `rpc_intent_build` | `{ "building_type", "slot" }` | `{ "completes_at" }` |
| `rpc_intent_research` | `{ "node_id" }` | `{ "completes_at" }` |
| `rpc_intent_train` | `{ "unit_type", "tier", "count" }` | `{ "completes_at" }` |
| `rpc_claim_timer` | `{ "kind", "id" }` | `{ "applied": true }` |
| `rpc_recruit_pull` | `{ "banner_id", "count": 1|10 }` | `{ "results": [...], "pity": {...} }` |
| `rpc_wallet_balance` | `{}` | `{ "gems", "season_token", "alliance_point" }` |
| `rpc_claim_mail` | `{ "mail_id" }` | `{ "granted": [...] }` |
| `rpc_claim_convoy_patrol` | `{}` | `{ "resources": {...} }` |

**Go**

```go
func SpendResources(ctx context.Context, tx pgx.Tx, charID uuid.UUID, costs map[string]int64, idem string) error
func GrantRewards(ctx context.Context, tx pgx.Tx, charID uuid.UUID, payload RewardPayload, idem string) error
func CreditWallet(ctx context.Context, tx pgx.Tx, accountID uuid.UUID, currency string, delta int64, reason, idem string) error
func Recruit(ctx context.Context, tx pgx.Tx, charID uuid.UUID, banner string, n int, cfg PityConfig) ([]PullResult, error)
// Pity state row: pulls_since_legendary, lost_5050 bool; seeded RNG from (account_id, banner, pull_index)
```

**Timers**

- Completions: server `completes_at`; Valkey ZSET `timers:{state_id}` score = unix ms; cell tick worker pops due timers.
- Client shows countdown only; early complete with speed-ups = spend items server-side then rewrite `completes_at`.

### Data and state

- Resources in `inventory`; gems account-level via ledger; never client-trusted amounts.
- Warehouse protection / plunder caps enforced on raid resolve (combat + worldmap).
- Arcade: after daily allowance, 20% rewards (server table).
- Dual builder: entitlement from supply card or seasonal free grant.
- Nightly job: `SUM(wallet_ledger.delta)` vs cached balance; alert on drift.

### Failure modes and concurrency

- Build/research: lock character row; reject if queue full or CC gate fails.
- Pity pull: single tx increments counter + grants; idempotency on client `pull_id`.
- Timer double-claim: CAS on building/research row `status`.
- Negative wallet after refund: block purchases (`purchase_blocks`), allow gameplay sinks that don't require gems.

### Security and abuse cases

- Speed-up / gem spend: server computes time saved from balance tables.
- Recruit: rates from config; client display must match `pity.json` (CI check).
- Mail claim idempotent; reward_payload schema-validated.
- Multi-accounting farm: risk_score + device attestation signals (auth plan).

## Task split

- [O] Approve balance file split + pity determinism seed
- [S] Spend/Grant/CreditWallet helpers + reconciliation job
- [S] Build/research/train intents + timer worker
- [S] Recruit pity engine + disclosure table export for Help UI
- [S] Arcade reward grant path shared with expedition-run
- [H] JSON Schema for every balance file + CI validate
- [H] Seed starter `*.json` with GDD starting numbers

## Test plan

- Unit: time curve; CC gates; pity hard at 50; lost 50/50 forces featured; allowance → 20%.
- Integration: concurrent train + spend same water; mail claim once; ledger drift job dry-run.
- Load: timer pop 10k due entries / tick.
- Manual: FTUE build condenser instant; claim patrol after accelerated clock.

## Rollout and rollback

Remote config `economy_version`; push via `remote_config` table. Rollback: pin previous JSON version; pause recruit if pity bug.

## Open questions

- Soft currency cap on Water/Scrap inventory? Recommend soft cap with abandon-on-gather overflow.
- Hero gear crafting blueprint sink — Phase 4 detail; stub item ids now?
- Clan help 1% Med-Bay: economy vs combat ownership — recommend combat applies, economy tracks help counts.
