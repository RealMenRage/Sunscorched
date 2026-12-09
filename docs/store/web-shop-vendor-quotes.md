# Web shop payment provider: quote kit (D8)

Status: Nimish approved getting quotes from games web-shop merchants of record (2026-12-09). Nobody has been contacted yet. Fill in the table as answers come back, then record the choice in `STATUS.md` (D8) and `docs/decisions.md`.

Plan context: `docs/plans/store-iap.md`. Pricing rule (decided): web price = in-app price, web bonus on every product, no bonus in-app.

## Shortlist

| | Xsolla | Appcharge | Stash |
|---|---|---|---|
| What | Long-running games commerce company; Web Shop, Pay Station checkout, Buy Button | Mobile-game web store builder + checkout | Direct-to-player web shop for games; also offers itself as merchant of record |
| Published pricing | None on pricing page (third parties quote ~5% + payment-method costs, chargebacks ~$7-15) | None (custom, volume-based) | None (calculator only) |
| Merchant of record | Yes | Yes | Yes (`docs.stash.gg` "Stash as MoR") |
| Player linking / grant | Web Shop with player-ID login; webhooks for grants | Store builder, API-driven catalog | Account linking game → web; calls our backend endpoint on each purchase; catalog API |
| How to reach | xsolla.com contact form ("I'm a publisher/developer") or "Schedule a meeting" | Contact / demo form on appcharge.com | Live chat or email on stash.gg |

Backup if all quotes are poor: Stripe direct + Stripe Tax (~3.4% all-in, but we register and file VAT/GST ourselves; needs the LLC and an accountant).

## Questions to ask every vendor

1. Fee at our volume: % + fixed per transaction, by payment method (card, Apple Pay, Google Pay, PayPal). Any monthly minimum, setup fee or revenue floor? Pre-launch / startup pricing?
2. Chargebacks and refunds: fee per chargeback, who fights disputes, refund API, webhook on refund/chargeback so we can revoke items.
3. Tax: do you collect and remit VAT/GST/sales tax in all countries, and show tax-inclusive prices? Which countries can you **not** sell to?
4. Payouts: frequency, minimum payout, currency, reserve/holdback, payout to an individual vs LLC (we have no LLC yet; can we onboard now and switch entity later?).
5. Login: can players sign in with Apple and Google (same identity as the game), or only by player ID? Can we host the shop on our own domain and design (sunscorch.com/shop, React) with your checkout embedded, or must we use your hosted store?
6. Grants: signed server-to-server webhook to our backend (Nakama, Go) with idempotency keys? Retries? Sandbox environment?
7. Pricing: regional price points matching App Store / Play tiers; can we show "same price as in-app + web bonus" per item?
8. Compliance: minors / age limits, spending caps, Belgium loot-box restrictions, PCI scope on our side (should be none).
9. Fraud: built-in risk scoring, 3-D Secure, velocity rules we can set.
10. In-app link-outs: do you support US link-out flows (iOS "Buy on web" button) and Google Play external offers reporting?
11. Contract: term length, exit terms, data export (player purchase history), who owns the player/customer data.

## Ready-to-send message

Send from a studio role address (for example `dev@` or `billing@` on our domain, per `docs/HANDOFF.md` account model), not a personal inbox. Fill in the bracketed parts.

> Subject: Web shop for a new mobile game (pre-launch), pricing and onboarding
>
> Hi,
>
> We are a small studio building **Sunscorch**, a free-to-play mobile game for iOS and Android (one-handed arcade shooter with a 4X strategy layer). We plan a web shop on our own site where players sign in with the same Apple/Google account as the game and buy gems, a monthly card, a season pass and bundles at the same price as in-app plus a web-only bonus. Items are granted by our backend (Nakama, Go) from a signed server webhook.
>
> We are looking for a merchant of record that handles payments, tax/VAT, fraud and chargebacks. Timeline: soft launch [quarter/year]; expected web revenue in year one [range or "unknown yet"]. We do not have a legal entity yet and plan to form one before launch.
>
> Could you send your pricing (percentage and fixed fees by payment method, chargeback fees, any minimums) and answer the questions below?
>
> [paste the 11 questions above]
>
> Thanks,
> [name], Sunscorch
> [role email]

## Comparison (fill in)

| | Xsolla | Appcharge | Stash | Stripe direct (baseline) |
|---|---|---|---|---|
| Total fee on a $9.99 card sale | | | | ~2.9% + $0.30 + Stripe Tax ~0.5% |
| Apple Pay / Google Pay / PayPal | | | | Yes / Yes / extra |
| Chargeback fee | | | | $15 |
| Tax handled for us | | | | No |
| Own-domain React shop + embedded checkout | | | | Yes |
| Apple/Google login supported | | | | We build it |
| Signed grant webhook + sandbox | | | | Yes |
| Payout terms / reserve | | | | |
| Works before LLC | | | | Individual OK, but tax burden on us |
| Minimums / contract | | | | None |

Pick by: total cost at our volume, then own-domain + embedded checkout (the clean one-panel flow in `/shop`), then webhook quality and sandbox, then payout terms.
