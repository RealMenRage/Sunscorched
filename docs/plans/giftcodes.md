# Plan: giftcodes
Status: draft   Owner: Cursor   Approved by: —

## Goal and done criteria

Promo-code create/redeem engine with Oasis Mail delivery, weekly Friday drop, in-game + web portal paths, concurrency-safe claims. Done when: GDD 07 SQL is migrated, redeem RPC + `/svc/giftcode/redeem` work under race tests, weekly scheduler posts Discord without Claude in the prod path.

## Context

- GDD 07 Gift code engine (SQL + flow + weekly drop + Apple 3.1.1 note); security §1 #6, §5; blueprint frontier `giftcode`; decisions open: App Review stance.

## Design

### Interfaces (RPCs, tables, messages, function signatures)

**DDL (exact from GDD 07)**

```sql
CREATE TABLE promo_codes (
  code            TEXT PRIMARY KEY CHECK (code ~ '^[A-Z0-9-]{4,24}$'),
  campaign        TEXT NOT NULL,
  reward_payload  JSONB NOT NULL,
  starts_at       TIMESTAMPTZ NOT NULL,
  expires_at      TIMESTAMPTZ NOT NULL,
  max_global      INTEGER,
  claimed_count   INTEGER NOT NULL DEFAULT 0,
  min_citadel     SMALLINT NOT NULL DEFAULT 1,
  state_ids       INTEGER[],
  vip_min         SMALLINT,
  per_account     SMALLINT NOT NULL DEFAULT 1,
  created_by      TEXT NOT NULL,
  disabled        BOOLEAN NOT NULL DEFAULT FALSE,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE code_redemptions (
  code         TEXT REFERENCES promo_codes(code),
  account_id   UUID NOT NULL,
  character_id UUID NOT NULL,
  redeemed_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  channel      TEXT NOT NULL CHECK (channel IN ('in_game','web_portal')),
  mail_id      UUID NOT NULL,
  PRIMARY KEY (code, account_id)
);
```

**RPCs / HTTP**

| Call | Request | Response |
|---|---|---|
| Nakama `rpc_redeem_code` | `{ "code": string, "character_id": string }` | `{ "mail_id": string, "rewards": object }` |
| `POST /svc/giftcode/redeem` | `{ "public_uid", "code", "turnstile_token" }` | same; resolves active character or prompts |
| Staff `POST /svc/giftcode/admin/create` | Cloudflare Access; body = promo row | `{ "code" }` |

**Go**

```go
type RewardPayload struct {
  Items []struct{ ItemID string `json:"item_id"`; Qty int64 `json:"qty"` } `json:"items"`
}

func Redeem(ctx context.Context, db DB, valkey Valkey, in RedeemInput) (mailID uuid.UUID, err error)
// steps: rate limit → normalize → eligibility → SET NX claim:{code}:{account} → tx UPDATE+INSERT+mail
```

**Valkey**

- Rate: `rl:code:acct:{id}` 5/min, 30/day; `rl:code:ip:{ip}` for web.
- Lockout: `lock:code:acct:{id}` 24 h after 10 failed/day.
- Claim: `claim:{code}:{account}` NX EX 30.

**Weekly job `job-giftcode-weekly` (Fri 16:00 UTC)**

1. Pick next name from `backend/config/giftcodes/names.txt` or `WORD-WORD-NN`; run `check_banned_terms`.
2. Insert code; payload from `backend/config/giftcodes/weekly_rewards.json`; expires +7 d.
3. Discord webhook → `#weekly-gift-codes`; optional push queue.

### Data and state

- Rewards land in **Oasis Mail** only (claim button). Never auto-wallet.
- `reward_payload` validated against JSON Schema; item ids must exist in balance tables.
- Codes never unlock IAP SKUs; free promotional items only (Apple 3.1.1).

### Failure modes and concurrency

- Global cap race: `UPDATE … WHERE claimed_count < max_global RETURNING` — 0 rows → `CODE_EXHAUSTED`.
- Double tap: PK `(code, account_id)` + Valkey NX.
- Mail insert fails after claim: tx rolls back entire redeem.
- Scheduler duplicate Friday run: unique code PK; second insert fails → job no-ops.

### Security and abuse cases

- Brute force: rate limits + lockout + ≥8 chars for high-value campaigns.
- Web portal: Turnstile + WAF 5/10s/IP.
- Staff create: Cloudflare Access + audit_log; no Claude in prod path (Claude only drafts names/rewards as PR).
- Disabled / not-yet-started / expired / wrong State / Citadel / VIP → typed errors, no timing oracle on existence beyond generic `INVALID_CODE` after auth.

## Task split

- [O] Approve redeem + weekly + compliance note
- [S] Migration + Redeem tx + mail insert — core
- [S] Nakama RPC + frontier HTTP + Turnstile verify — independent UI
- [S] Weekly EventBridge job + Discord webhook
- [H] `names.txt` + `weekly_rewards.json` stubs + schema
- [H] Banned-terms check wired into generator

## Test plan

- Unit: normalize; eligibility matrix; payload schema reject.
- Integration: 100 parallel redeems same code/account → 1 success; global cap exact; mail claim grants inventory.
- Load: 50 rps redeem sustained with rate limiter.
- Manual: in-game Settings redeem + `sunscorch.com/redeem` with test UID.

## Rollout and rollback

Flag `giftcode_enabled`. Rollback: set `disabled=true` on active codes; stop scheduler. Keep redemptions immutable.

## Open questions

- Web redeem without character: which character gets mail if multi-char? Recommend last-active.
- App Review: keep in-game redeem or web-only? Record in `docs/decisions.md` after first TestFlight.
- Creator campaign codes: manual staff create vs self-serve portal (defer self-serve).
