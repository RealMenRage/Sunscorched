# Gift code service (Phase 2 stub)

Frontier HTTP stub for promo-code redeem validation. Shape follows `docs/plans/giftcodes.md` and GDD 07; persistence, Oasis Mail, Valkey rate limits, and the weekly job are **not** wired yet.

## What this stub does

| Check | Behavior |
|---|---|
| Format | Normalize (upper + strip spaces); must match `^[A-Z0-9-]{4,24}$` |
| Window | Rejects `CODE_NOT_STARTED`, `CODE_EXPIRED`, `CODE_DISABLED` |
| One-time | In-memory claim per `(code, account)`; second call → `ALREADY_REDEEMED` |
| Global cap | Optional `MaxGlobal`; over cap → `CODE_EXHAUSTED` |
| Rewards | Always from the stored promo row. Client `rewards` / `amount` fields are ignored |

Server authority: `RedeemInput` has no reward fields. HTTP JSON that includes grant amounts is dropped by decode; response qty comes only from the store.

## Endpoints

| Method | Path | Notes |
|---|---|---|
| `GET` | `/healthz` | `{ ok, service }` |
| `POST` | `/svc/giftcode/redeem` | Plan path; body below |

**Request** (web portal / in-game shape):

```json
{
  "public_uid": "1000000001",
  "account_id": "optional-uuid",
  "character_id": "optional-uuid",
  "code": "scorch-wk01",
  "channel": "in_game"
}
```

`account_id` wins when set; otherwise `public_uid` is used as the claim key. Default `channel` is `in_game` (`web_portal` also allowed).

**Success**

```json
{
  "mail_id": "…",
  "code": "SCORCH-WK01",
  "rewards": { "items": [{ "item_id": "amber_cells", "qty": 100 }] }
}
```

`mail_id` is a stub UUID-like string; no mail row is written.

**Errors** (`{ "error": "<CODE>" }`): `BAD_FORMAT`, `INVALID_CODE`, `CODE_DISABLED`, `CODE_NOT_STARTED`, `CODE_EXPIRED`, `CODE_EXHAUSTED`, `ALREADY_REDEEMED`, `BAD_CHANNEL`, `MISSING_ACCOUNT`.

## Run

```bash
cd backend/services/giftcode
go test ./...
go run .
curl -s localhost:8081/healthz
curl -s -X POST localhost:8081/svc/giftcode/redeem \
  -H 'Content-Type: application/json' \
  -d '{"public_uid":"1000000001","code":"SCORCH-WK01","channel":"web_portal"}'
```

Process start seeds demo codes from `backend/config/giftcodes/names.txt` style (`SCORCH-WK01`, `OASIS-DROP`, expired `GLASS-DAWN`).

## Not in this stub (plan next)

- Postgres `promo_codes` / `code_redemptions` + migrate
- Valkey rate limit / claim NX lock
- Oasis Mail insert inside a transaction
- Nakama `rpc_redeem_code`
- Staff create + weekly Friday job + Discord webhook
- Turnstile on the web portal path

## Layout

| File | Role |
|---|---|
| `engine.go` | `Engine.Redeem` orchestration |
| `redeem.go` | Types, normalize, format, errors |
| `store.go` | `MemoryStore` + demo seed |
| `main.go` | HTTP mux |
| `*_test.go` | Table-driven unit + HTTP tests |
