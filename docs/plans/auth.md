# Plan: auth
Status: draft   Owner: Cursor   Approved by: —

## Goal and done criteria

Guest device auth, Apple/Google link/unlink, Discord link, multi-character, public UID, session rules, and account deletion (in-app + web) with 14-day grace. Done when: RPCs and tables are fixed, attestation + sequence rules named, deletion job specified, and security review R3 can gate staging testers.

## Context

- GDD 07 Accounts; `docs/security.md` §4–5, R3; blueprint §2.2; `plans/data-model.md` (`accounts`, `account_links`, `characters`); Apple 5.1.1(v) / Play web deletion link.

## Design

### Interfaces (RPCs, tables, messages, function signatures)

**Nakama RPCs (`features/accounts`)**

| RPC | Request | Response |
|---|---|---|
| `rpc_bootstrap_guest` | `{ "device_attest": string, "age_ok": bool }` | `{ "session", "account_id", "public_uid", "needs_link": bool }` |
| `rpc_link_apple` | `{ "id_token": string, "nonce": string }` | `{ "linked": true, "providers": string[] }` |
| `rpc_link_google` | `{ "id_token": string }` | same |
| `rpc_unlink_provider` | `{ "provider": "apple"|"google"|"device" }` | `{ "providers": string[] }` or error `LAST_PROVIDER` |
| `rpc_list_characters` | `{}` | `{ "characters": [{character_id, state_id, name, citadel_level}] }` |
| `rpc_create_character` | `{ "state_id": int, "name": string }` | `{ "character_id" }` |
| `rpc_select_character` | `{ "character_id": string }` | `{ "cell": CellInfo }` via router |
| `rpc_request_deletion` | `{ "confirm": "DELETE" }` | `{ "grace_ends_at": string }` |
| `rpc_cancel_deletion` | `{}` | `{ "cancelled": true }` |
| `rpc_discord_redeem_link` | `{ "code": string }` | `{ "linked": true }` |
| `rpc_export_my_data` | `{}` | signed download URL (GDPR) |

**Frontier / website**

| Endpoint | Notes |
|---|---|
| `POST /svc/accounts/web-delete` | UID + provider proof or one-time email code; same grace |
| `POST /svc/accounts/oauth/exchange` | Pages Function: Apple/Google → Nakama session cookie |
| Discord bot `/link` | Issues 8-char code → Valkey `discord_link:{code}` TTL 10 m |

**DDL (extends data-model)**

```sql
CREATE TABLE discord_links (
  account_id UUID PRIMARY KEY REFERENCES accounts(account_id),
  discord_user_id TEXT NOT NULL UNIQUE,
  linked_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  welcome_mail_id UUID
);

CREATE TABLE sessions_revoked (
  jti TEXT PRIMARY KEY,
  account_id UUID NOT NULL,
  revoked_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  reason TEXT NOT NULL
);

CREATE TABLE device_secrets (
  account_id UUID PRIMARY KEY REFERENCES accounts(account_id),
  secret_hash BYTEA NOT NULL,          -- server-issued; client stores in Keychain/Keystore
  rotated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

**Go**

```go
func VerifyAppleIDToken(ctx context.Context, raw, nonce, aud string) (sub, email string, err error)
func VerifyGoogleIDToken(ctx context.Context, raw, aud string) (sub, email string, err error)
func LinkProvider(ctx context.Context, tx pgx.Tx, accountID uuid.UUID, provider, subject string) error
func UnlinkProvider(ctx context.Context, tx pgx.Tx, accountID uuid.UUID, provider string) error // err if last
func RequestDeletion(ctx context.Context, accountID uuid.UUID, now time.Time) (graceEnd time.Time, err error)
```

### Data and state

- Session JWT: 1 h access + 30 d refresh; rotate refresh on use; keys in Secrets Manager.
- Every state-changing RPC: monotonic `seq` per session; reject replay / out-of-order duplicate.
- App Attest / Play Integrity at login and purchase; failure → raise `risk_score`, not instant ban.
- Guest prompt: FTUE ~12 min and before any IAP.
- Deletion: set `deletion_requested_at`; job after 14 d hard-deletes PII (email, device secret, discord link, logs with PII); keep anonymized `purchases` rows; login during grace clears request.

### Failure modes and concurrency

- Link race (two providers claim same Apple sub): unique on `(provider, provider_subject)` → second gets `PROVIDER_TAKEN`.
- Guest merge: linking never creates a second account; if Apple already bound elsewhere → `ACCOUNT_EXISTS` with support path (no silent merge).
- Deletion job crash: idempotent; re-run safe; audit_log every step.

### Security and abuse cases

- Support never moves progress without linked-provider proof; UID ≠ login.
- Unlink blocked if it would leave zero login methods.
- Web delete: rate limit + Turnstile; no deletion by UID alone without proof.
- Device ID alone is not auth — requires server-issued secret in secure storage.
- Discord link: one Discord ↔ one account (unique both sides); code single-use.

## Task split

- [O] Approve auth/deletion flows (security R3)
- [S] Guest bootstrap + device secret + session seq middleware
- [S] Apple/Google verify + link/unlink RPCs — independent of Discord
- [S] Character create/select + router handoff
- [S] Deletion request/cancel + 14 d purge job + web form
- [S] Discord `/link` + `rpc_discord_redeem_link` + welcome mail
- [H] Settings UI copy for link/delete screens (client later)

## Test plan

- Unit: unlink last provider fails; link duplicate subject fails; grace cancel on login.
- Integration: Apple/Google token verify against mock JWKS; Discord code expiry; purge removes PII keeps purchase stub.
- Load: authenticate 100/min/IP (WAF + Valkey) stays under limits.
- Manual: TestFlight guest → Apple link → delete → cancel within grace.

## Rollout and rollback

Feature flags: `auth_attestation_required` (off in staging first), `deletion_purge_enabled`. Rollback: disable purge job; keep soft-delete only.

## Open questions

- Google on iOS: Play Games vs Google Sign-In — recommend Sign-In with Apple required; Google primary on Android only?
- Soft-launch age gate: store country vs device locale for COPPA/GDPR consent?
- Account recovery when guest never linked and device lost — support policy (likely: unrecoverable; prompt early).
