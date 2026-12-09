# Plan: data-model
Status: draft   Owner: Cursor   Approved by: —

## Goal and done criteria

Postgres schema for all Phase 2+ game tables (plus Nakama's own), migration layout, ID conventions, retention, and wallet/mail/character invariants. Done when: DDL for every table named in blueprint §4 is specified, FKs and uniqueness rules are fixed, migration numbering and `golang-migrate` apply path are clear, and Sonnet can land `backend/db/migrations/` without new design questions.

## Context

- Blueprint §4; GDD 04–07; `docs/ARCHITECTURE.md` feature folders; `plans/backend-sharding.md` (states/cells already specified — reuse, do not redefine); `docs/security.md` §5 (ledger, idempotency).

## Design

### Interfaces (RPCs, tables, messages, function signatures)

**Migration convention**

- Path: `backend/db/migrations/NNNN_<feature>_<change>.up.sql` + matching `.down.sql`.
- Apply: `golang-migrate` one-off ECS task; staging on merge to `main`, prod manual approval.
- Numbering: `0001` = sharding tables (from backend-sharding); this plan owns `0002`–`0015` below.

**Shared Go helpers (`platform/`)**

```go
type TxRunner interface {
  WithinTx(ctx context.Context, fn func(tx pgx.Tx) error) error
}

// IDs: internal UUID v7; public_uid = 10-digit numeric string, unique.
func NewPublicUID(ctx context.Context, db pgx.Tx) (string, error)
```

**Core DDL (abridged; full files in migrations)**

```sql
-- 0002_accounts
CREATE TABLE accounts (
  account_id UUID PRIMARY KEY,           -- Nakama user_id
  public_uid CHAR(10) NOT NULL UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,                -- soft until grace ends
  deletion_requested_at TIMESTAMPTZ,
  age_gate_ok BOOLEAN NOT NULL DEFAULT FALSE,
  risk_score INT NOT NULL DEFAULT 0
);

CREATE TABLE account_links (
  account_id UUID NOT NULL REFERENCES accounts(account_id),
  provider TEXT NOT NULL CHECK (provider IN ('device','apple','google','discord')),
  provider_subject TEXT NOT NULL,
  linked_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (provider, provider_subject),
  UNIQUE (account_id, provider)
);

CREATE TABLE characters (
  character_id UUID PRIMARY KEY,
  account_id UUID NOT NULL REFERENCES accounts(account_id),
  state_id INT NOT NULL REFERENCES states(state_id),
  name TEXT NOT NULL,
  citadel_level SMALLINT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (account_id, state_id)          -- one char per State
);
CREATE UNIQUE INDEX characters_account_active_limit
  ON characters (account_id) WHERE true; -- enforce ≤3 in app + CHECK via trigger

-- 0003_outpost
CREATE TABLE outposts (
  character_id UUID PRIMARY KEY REFERENCES characters(character_id),
  tile_x INT NOT NULL, tile_y INT NOT NULL,
  wall_hp INT NOT NULL, shield_until TIMESTAMPTZ,
  version INT NOT NULL DEFAULT 1
);
CREATE TABLE buildings (
  character_id UUID NOT NULL REFERENCES characters(character_id),
  building_type TEXT NOT NULL,
  slot SMALLINT NOT NULL,
  level SMALLINT NOT NULL,
  completes_at TIMESTAMPTZ,
  PRIMARY KEY (character_id, building_type, slot)
);
CREATE TABLE research (
  character_id UUID NOT NULL REFERENCES characters(character_id),
  node_id TEXT NOT NULL,
  level SMALLINT NOT NULL,
  completes_at TIMESTAMPTZ,
  PRIMARY KEY (character_id, node_id)
);

-- 0004_troops_heroes
CREATE TABLE troops (
  character_id UUID NOT NULL REFERENCES characters(character_id),
  unit_type TEXT NOT NULL CHECK (unit_type IN ('bruiser','sharpshooter','artillery')),
  tier SMALLINT NOT NULL,
  alive INT NOT NULL DEFAULT 0,
  medbay INT NOT NULL DEFAULT 0,
  overflow_ward INT NOT NULL DEFAULT 0,
  infirmary INT NOT NULL DEFAULT 0,
  PRIMARY KEY (character_id, unit_type, tier)
);
CREATE TABLE heroes (
  hero_instance_id UUID PRIMARY KEY,
  character_id UUID NOT NULL REFERENCES characters(character_id),
  hero_id TEXT NOT NULL,                 -- balance table key
  level SMALLINT NOT NULL DEFAULT 1,
  stars SMALLINT NOT NULL DEFAULT 0,
  shards INT NOT NULL DEFAULT 0
);

-- 0005_economy
CREATE TABLE inventory (
  character_id UUID NOT NULL REFERENCES characters(character_id),
  item_id TEXT NOT NULL,
  qty BIGINT NOT NULL CHECK (qty >= 0),
  PRIMARY KEY (character_id, item_id)
);
CREATE TABLE wallet_ledger (
  entry_id BIGSERIAL PRIMARY KEY,
  account_id UUID NOT NULL REFERENCES accounts(account_id),
  character_id UUID,                     -- NULL = account-level gems
  currency TEXT NOT NULL CHECK (currency IN ('gems','season_token','alliance_point')),
  delta BIGINT NOT NULL,
  balance_after BIGINT NOT NULL,
  reason TEXT NOT NULL,
  idempotency_key TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (idempotency_key)
);

-- 0006_mail_combat_misc
CREATE TABLE mail (
  mail_id UUID PRIMARY KEY,
  character_id UUID NOT NULL REFERENCES characters(character_id),
  subject TEXT NOT NULL,
  body TEXT,
  reward_payload JSONB,
  claimed_at TIMESTAMPTZ,
  expires_at TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE combat_logs (
  log_id UUID NOT NULL,
  day DATE NOT NULL,
  state_id INT NOT NULL,
  attacker_id UUID, defender_id UUID,
  seed BIGINT NOT NULL,
  log_blob BYTEA NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (day, log_id)
) PARTITION BY RANGE (day);

CREATE TABLE remote_config (
  key TEXT PRIMARY KEY,
  version INT NOT NULL,
  payload JSONB NOT NULL,
  min_client_version TEXT NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE audit_log (
  id BIGSERIAL PRIMARY KEY,
  actor TEXT NOT NULL,
  action TEXT NOT NULL,
  target TEXT,
  meta JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

Tables specified elsewhere (reference only): `realm_cells`, `states`, `state_cell_map` (sharding); `promo_codes`, `code_redemptions` (giftcodes); `purchases` (store-iap); `bug_tickets` (ai-triage); `discord_links` (auth); `marches`, `clans`, `clan_members`, `cities`, `season_progress`, `event_schedule` (later feature plans — stub empty migrations OK).

### Data and state

- **Truth:** Postgres. Valkey = cache/locks/timers only.
- **Resources** (water/scrap/alloy/amber/relics): `inventory` rows; gems/season/alliance via `wallet_ledger` sum + cached balance column on `accounts` refreshed in same tx.
- **Retention:** `combat_logs` 30 d (drop old partitions); `audit_log` 1 y; telemetry events separate (GDD 07).
- **Character cap:** ≤3 per account, enforced in `rpc_create_character` + DB trigger.

### Failure modes and concurrency

- All grants/spends: single tx + `SELECT … FOR UPDATE` on character/outpost row or optimistic `version`.
- Migration failure mid-apply: `down.sql` must reverse cleanly; never edit applied migrations — add new.
- Partition create for `combat_logs`: weekly cron creates next 14 days; missing partition → write fails loud.

### Security and abuse cases

- No client-supplied balances; only deltas via server RPCs with idempotency keys.
- `public_uid` not guessable sequentially (random 10-digit with check digit + uniqueness retry).
- PII only on `accounts` / link tables; triage views redact (ai-triage plan).

## Task split

- [O] Approve schema + ID rules
- [S] Migrations 0002–0006 + platform Tx/UID helpers — independent of combat/IAP code
- [S] Inventory + ledger grant helpers with idempotency tests
- [S] `combat_logs` partition maintenance job
- [H] Schema diagram in `backend/db/README.md`
- [H] JSON Schema stubs for `reward_payload` / `remote_config`

## Test plan

- Unit: ledger idempotent double-insert; character-per-state unique; ≤3 chars.
- Integration: migrate up/down on empty Postgres; partition drop after 30 d.
- Load: 10k concurrent inventory increments with row locks (no lost updates).
- Manual: local compose migrate + `\d` smoke.

## Rollout and rollback

Ship migrations before Nakama feature RPCs. Rollback: `migrate down` one version; never drop `wallet_ledger` / `purchases` in prod without export.

## Open questions

- Store gems at account vs character level? Plan: account-level gems, character-scoped season/alliance — confirm.
- Nakama Storage vs custom tables for inventory — recommend custom tables only for authoritative economy.
- Exact `public_uid` algorithm (mod-11 check digit vs UUID truncation) — pick before soft launch.
