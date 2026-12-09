# Plan: store, IAP and web shop
Status: draft (web shop section first; in-app sections filled in Phase 2)   Owner: Claude (Opus)   Approved by: (pending, Nimish)

Critical system (CLAUDE.md). Nothing here takes real money until Nimish approves this plan **and** the LLC exists (D7) **and** security review R4 passes.

## Goal and done criteria

Players can buy the same products in three places, and every purchase lands in the game the same way:

1. **In-app** (StoreKit 2 / Google Play Billing): GDD 06 "Receipt validation".
2. **Web shop** on sunscorch.com/shop: cleaner and cheaper than in-app, because no app-store cut. Nimish, 2026-12-09: "nice and easy and clean to purchase", "in app will be more expensive than on website", "kind of like Last Z, just a lot cleaner".
3. **Gift codes** (separate plan, `giftcodes.md`) reuse the same grant path.

Done when (web shop): a logged-in player picks a character, picks a pack, pays in one screen, and the items arrive in in-game mail within seconds; refunds and chargebacks claw back automatically; tax/VAT is handled; no client ever decides what was paid.

## Context

- GDD 06 (products, store rules: plain prices, no fake value labels, no offers shorter than 24 h, spending caps, minors).
- GDD 07 (age gate, Belgium loot boxes, refunds), `docs/security.md` (wallet ledger, R4), blueprint §2.2 (server authority), §5 (website login).
- Decisions: D7 LLC before paid launch. New open decision **D8: web-shop payment provider** (below).

## Store rules that shape the design (checked 2026-12-09; re-check before launch)

| Store / region | Can the app link to the web shop? | Fee on web purchases that came from an in-app link |
|---|---|---|
| Apple, US storefront | Yes, buttons and links allowed since the Epic v. Apple injunction (Apr 2025); Apple may cap prominence but no scare screens | 0% today; Ninth Circuit (Dec 2025) lets Apple set a cost-based commission once the district court rules. Treat as "small, unknown" |
| Apple, EU | Only with the External Purchase Link Entitlement; cannot mix with IAP on the same storefront | Store services 5-13% + 5% Core Technology Commission (+2% initial acquisition) |
| Apple, Japan | Link allowed under the Mobile Software Competition Act terms | ~15% on purchases within 7 days of a link tap |
| Apple, Korea | External purchase entitlement only, no mixing with IAP | 26% |
| Apple, rest of world | **No in-app links or mentions.** The web shop still exists; players find it from the website, Discord, socials, gift-code posts | 0% (Apple takes nothing on purchases it never touched) |
| Google Play, US / EEA / UK | Yes, via the billing choice / external links programs | Service fee (10% on first $1M/yr; higher tiers by install cohort) applies; no 5% billing fee on web links. Rate cards from 2026-09-30 |

Consequences:
- The web shop must work fully on its own (direct traffic), not only as a link-out.
- In-app "Buy on web" button is a **remote-config flag per storefront country**, off by default, on only where the rule above allows it. The in-app store stays complete everywhere.
- Web price = in-app price in every region (Nimish, 2026-12-09); the web bonus is sized from the *net* we keep so a web-linked sale stays better value even after a future Apple/Google link fee.
- Sources: neonpay.com Apple fees 2026 summary, Android Developers Blog "Expanded billing choice" (Jun 2026), Allocents web-store comparison. Vendor blogs; confirm on Apple/Google developer docs before launch.

## Design

### D8: payment provider (decision for Nimish)

| Option | What it is | Cost | Who handles tax/VAT, fraud, chargebacks | Fit |
|---|---|---|---|---|
| **A. Web-shop merchant of record** (Xsolla, Appcharge, Stash, Allocents; pick after quotes) | They sell to the player; we get paid out | ~5% + per-transaction fee; chargeback fees | **They do**, in 190+ countries | **Recommended for launch.** A two-person studio cannot register for VAT/GST everywhere. Most have game-specific features: player-ID login, server-to-server grant webhooks, regional price points, Apple Pay/Google Pay/PayPal |
| B. Stripe direct + Stripe Tax | We are the seller | ~2.9% + 30c, + Stripe Tax ~0.5% | **We do**: VAT/GST registrations, filings, disputes | Cheapest per sale; revisit after revenue justifies an accountant |
| C. Paddle / Lemon Squeezy style generic MoR | Generic software MoR | ~5% + 50c | They do | Weaker game features (no player-ID storefront) |

Recommendation: **A**, shortlist two vendors, get quotes, choose by: fee at our volume, payout terms, Apple Pay/Google Pay, regional pricing, webhook signing, refund API, and whether the checkout can be embedded in our page (cleaner) or must redirect.

### Flow

```
Player on sunscorch.com/shop
  1. Sign in with Apple / Google (same identity as the game; website login plan, blueprint §5)
  2. Pick State + character (list comes from Nakama for this account; never typed)
  3. Pick product  -> POST /api/shop/checkout {sku, character_id}   (Pages Function, session cookie)
       server looks up price for the player's region from store.json, creates an order row (status=pending)
       and a provider checkout session; returns the provider's checkout URL/token
  4. Pay in provider checkout (Apple Pay / Google Pay / card / PayPal)
  5. Provider -> POST /webhooks/shop (signed)  -> verify signature, amount, currency, sku, order id
       -> grant via the same economy RPC as IAP: wallet_ledger + inventory in one transaction
       -> in-game mail "Your Web Shop order" ; order status=granted
  6. Page polls GET /api/shop/order/{id} and shows "Delivered to <character>"
```

### Interfaces

- `backend/config/balance/store.json`: products (sku, contents, gem-equivalent, region price points, web bonus, limits per account, age restrictions, country blocks). One catalog for IAP and web; prices are the same on both, the web adds `web_bonus` on every product. Website reads a public, filtered copy at build time. (Balance numbers never in code: hard rule 6.)
- Pages Functions: `POST /api/shop/checkout`, `GET /api/shop/order/:id`, `GET /api/shop/catalog` (region-priced), `POST /webhooks/shop`.
- Nakama Go RPC (server-to-server key, never exposed): `economy_grant(source, external_id, character_id, sku)`, `economy_revoke(source, external_id)`.
- Tables: `shop_orders (id, account_id, character_id, sku, region, price, currency, provider, provider_ref, status, created_at, granted_at)`, unique `(provider, provider_ref)`; grants reuse `wallet_ledger` with `source='web'`.

### Data and state

`pending -> paid -> granted`, `paid -> refunded|charged_back -> revoked`. Grant is idempotent on `(provider, provider_ref)`. Webhook retries are safe. A nightly job reconciles provider payouts against `shop_orders`.

### Failure modes and concurrency

- Webhook arrives before redirect: fine, polling sees `granted`.
- Webhook never arrives: reconciliation job queries provider for `pending` orders older than 15 min.
- Character deleted or migrated between checkout and grant: grant to account-level mailbox, claimable on any character in that State.
- Double click: one open checkout per account at a time; provider idempotency key = order id.

### Security and abuse

- Server authority: the client sends `{sku, character_id}` only. Price, currency, contents come from `store.json` and the provider's signed webhook. Amount mismatch = no grant + alert.
- Webhook: signature check, timestamp window, allow-list provider IPs where offered, replay protection by `provider_ref`.
- Chargeback / refund: revoke; if already spent, negative balance and purchase block (GDD 06, disclosed in ToS).
- Fraud: provider risk scoring + our own velocity limits per account/IP/card fingerprint; first purchase cap per day for new accounts.
- Minors: age from the game's age gate; under-18 caps and banner restrictions apply on the web too; Belgium blocks paid pulls.
- Account takeover: purchases require a fresh login (< 24 h) and show the character name and State before pay.
- Turnstile on checkout start. WAF rate limit on `/api/shop/*`.

### Web shop UX rules (cleaner than the typical web store)

- One page: sign in, character chip, catalog, one-tap buy in a side panel. No account creation, no cart for single items.
- Plain local price incl. tax where required; "contains X gems" computed from the base rate; web bonus shown as a plain number.
- No countdown under 24 h, no "best value" fakery, no pop-ups. Optional free daily web gift (small, drives visits; counts toward no balance edge).
- Receipt email from the provider + in-game mail + order history page.

## Task split

| Task | Tier | When |
|---|---|---|
| This plan; D8 quotes and choice | [O] + Nimish | now |
| Web shop UI shell (mock catalog, demo checkout) in style A | [O] | now (PR #18) |
| `store.json` schema + loader + catalog endpoint | [S] | Phase 2 |
| Website login (Apple/Google -> Nakama session) | [O] then [S] | Phase 2 (`auth.md`) |
| `shop_orders` migration, grant/revoke RPCs, ledger tests | [O] | Phase 2 (`data-model.md`) |
| Provider integration + webhooks + reconciliation | [S] against this plan | after D8 and LLC |
| Security review R4 incl. web shop | [O] + human | before any real-money test |
| In-app IAP sections of this plan | [O] | Phase 2 |

## Test plan

Unit: price lookup by region, signature verification, idempotent grant, revoke with spent balance. Integration: provider sandbox end to end (checkout -> webhook -> mail), webhook replay, out-of-order events, refund. Load: 200 webhooks/s burst. Manual: sandbox buys on iOS Safari and Android Chrome, EU and US test accounts.

## Rollout and rollback

Sandbox on staging -> internal testers with real cards and immediate refunds -> soft launch countries -> global. Kill switch: remote-config flag hides the shop and pauses checkout creation; webhooks keep processing so paid orders still grant.

## Open questions

1. D8 provider: direction approved (games web-shop merchant of record); quote kit in `docs/store/web-shop-vendor-quotes.md`, vendor pick pending.
2. ~~Web discount policy~~ **Decided 2026-12-09 (Nimish):** same price as in-app; the web adds a bonus on **every** product (gems, passes, bundles); in-app has no bonus. Bonus sizes live in `store.json` (`web_bonus`).
3. Which countries at soft launch (drives tax, payment methods, link-out rules)?
4. Privacy policy and ToS (refunds, negative balance) must be live before the first real sale.
5. LLC (D7) must exist before payouts; most providers require a business entity.
