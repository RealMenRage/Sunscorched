# Plan: store-iap
Status: draft   Owner: Cursor   Approved by: —

## Goal and done criteria

Server-side IAP validation (Apple JWS + Google Play), idempotent grants via wallet/mail, refund/revoke hooks, product catalog from balance tables. Done when: `purchases` unique on `(store, transaction_id)`, grant path is transactional, ASN v2 / RTDN handlers specified, and security R4 race tests exist.

## Context

- GDD 06 monetization + receipts; GDD 07 refunds; security §5, R4; blueprint frontier `iap`; Nakama 3.40+ Apple JWS / 3.42 Go purchase hooks; `plans/data-model.md` wallet_ledger; `plans/auth.md` link-before-purchase.

## Design

### Interfaces (RPCs, tables, messages, function signatures)

**DDL**

```sql
CREATE TABLE products (
  product_id TEXT PRIMARY KEY,           -- 'gems_500', 'monthly_supply', …
  store_sku_ios TEXT,
  store_sku_android TEXT,
  kind TEXT NOT NULL CHECK (kind IN ('consumable','subscription','non_consumable')),
  grant_payload JSONB NOT NULL,
  active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE purchases (
  purchase_id UUID PRIMARY KEY,
  account_id UUID NOT NULL REFERENCES accounts(account_id),
  character_id UUID,
  store TEXT NOT NULL CHECK (store IN ('apple','google')),
  transaction_id TEXT NOT NULL,
  product_id TEXT NOT NULL REFERENCES products(product_id),
  status TEXT NOT NULL CHECK (status IN ('pending','granted','refunded','revoked','blocked')),
  raw_receipt JSONB,
  granted_mail_id UUID,
  idempotency_key TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (store, transaction_id),
  UNIQUE (idempotency_key)
);

CREATE TABLE purchase_blocks (
  account_id UUID PRIMARY KEY REFERENCES accounts(account_id),
  reason TEXT NOT NULL,                  -- 'negative_balance','chargeback'
  blocked_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

**RPCs / HTTP**

| Call | Request | Response |
|---|---|---|
| `rpc_store_catalog` | `{}` | `{ "products": [...], "offers": [...] }` from `store.json` + remote config |
| `rpc_purchase_begin` | `{ "product_id", "character_id" }` | `{ "purchase_id", "sku" }` — requires linked Apple/Google |
| `rpc_purchase_commit` | `{ "purchase_id", "store", "jws_or_token" }` | `{ "status": "granted", "mail_id" }` |
| `POST /svc/iap/apple/asn` | App Store Server Notification v2 | 200 |
| `POST /svc/iap/google/rtdn` | Pub/Sub push | 200 |

**Go**

```go
func ValidateAppleJWS(ctx context.Context, jws string) (tx Transaction, err error)
func ValidateGoogleToken(ctx context.Context, pkg, sku, token string) (tx Transaction, err error)
func GrantPurchase(ctx context.Context, tx pgx.Tx, p Purchase) (mailID uuid.UUID, err error)
func HandleRefund(ctx context.Context, store, transactionID string) error
// Grant: insert purchases granted + wallet_ledger / mail with idempotency_key = store:transaction_id
```

**Balance / catalog**

- `backend/config/balance/store.json`: products, gem pack sizes, supply card entitlements, season pass tracks.
- Prices are store-managed; client shows localized store price only.

### Data and state

- Grant destination: gems → `wallet_ledger`; items/skins/cards → Oasis Mail or entitlement row; never trust client amount.
- Monthly Supply Card / Season Pass: entitlement table or inventory flag with `expires_at`; renew extends.
- Refund: if items unspent, reverse ledger / delete unclaimed mail; if spent, set negative gem balance + `purchase_blocks` until resolved (ToS disclosed).

### Failure modes and concurrency

- Double commit same receipt: UNIQUE `(store, transaction_id)` → return prior grant (idempotent success).
- ASN arrives before commit: upsert `pending` then grant when validated.
- Store API outage: leave `pending`; client retry; alert if >15 min.
- Subscription renew: new transaction_id each period; extend entitlement, do not re-grant one-time items.

### Security and abuse cases

- No grant without server validation of JWS / Play API.
- Attestation soft-check on `rpc_purchase_commit`; high risk → manual review queue, still validate receipt.
- Replay of old receipts: unique tx id.
- Gift codes must not map to paid SKUs (cross-rule with giftcodes plan).
- Under-age / BE loot-box remote config: hide gacha SKUs; server rejects purchase_begin.

## Task split

- [O] Approve grant/refund state machine (R4)
- [S] `products`/`purchases` migration + GrantPurchase + ledger
- [S] Apple JWS validate + ASN handler
- [S] Google Play verify + RTDN handler — independent of Apple
- [S] Catalog RPC + link-before-buy gate
- [H] `store.json` + JSON Schema + sandbox SKU list

## Test plan

- Unit: idempotent grant; refund unspent vs spent; subscription extend.
- Integration: mock Apple/Google validators; ASN refund after grant; blocked account cannot begin.
- Load: 20 parallel commits same tx → one grant.
- Manual: sandbox StoreKit 2 + Play test track purchase → mail → claim.

## Rollout and rollback

Flag `iap_grants_enabled` (validate-only mode first). Rollback: stop grants, queue commits; never delete `purchases`.

## Open questions

- Nakama built-in purchase validation vs custom frontier — recommend frontier for ASN/RTDN control, call shared Grant.
- Growth fund milestone grants: event-driven on Citadel level-up — same ledger path?
- Soft-launch countries affecting tax/VAT display — store handles; confirm no custom price UI.
