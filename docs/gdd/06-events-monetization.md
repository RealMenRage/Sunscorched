# GDD 06: Events, Monetization and Fair-Play Rules

## Event calendar

| Cadence | Event |
|---|---|
| Daily | 7-day rotating calendar: Mon builder day, Tue research, Wed arcade (2x mini-game rewards), Thu hero, Fri training, Sat gathering, Sun Storm Front leaderboard. Daily tasks give pass XP. |
| Weekly | Clan Boss raid; Storm Front leaderboard reset; Friday gift code drop (GDD 07) |
| Bi-weekly | Alliance Mobilization: clan-wide task board, clans matched by power bracket |
| Bi-weekly | Zenith War (capital fight) |
| Per season | Season pass, SvS, new zone, hero generation |

All events are scheduled data (`event_schedule` rows from remote config), not hard-coded. Ops can shift, extend or cancel without a client release.

## Monetization (player-friendly)

| Product | Price (USD tier) | What it gives | Why it is fair |
|---|---|---|---|
| Monthly Supply Card | $4.99 / 30 days | Daily gems, 2nd builder queue, +4 h Convoy Patrol cap | Convenience; F2P gets the 2nd builder free 3 days per season |
| Season Pass | $9.99 per season | Premium reward track, exclusive rig skin | Free track exists and is ~60% of total value |
| Cosmetic rig skins | $2.99-$14.99 | Cosmetic (max +1% stat bonus each, capped at +3% total from skins) | No power wall |
| Gem packs | $0.99-$99.99 | Gems | Standard |
| Growth fund | $9.99 once | Gems returned at CC milestones | One-time, transparent |
| Hero banner pulls | Gems | Heroes | Deterministic pity (GDD 03), odds always visible |

### Store rules (no pop-up spam)

- **No interstitial pop-up offers** on launch, level-up or after defeat. Offers live in the Store tab only.
- At most **one** contextual "you might need this" card per day, dismissible, with a "don't show offers like this" toggle that sticks.
- Every bundle shows its contents and a plain price. No fake "1000% value" labels; we show "contains X gems-equivalent" computed from the base gem price.
- No time-limited offers shorter than 24 h.
- Spending caps: optional self-set monthly cap in settings; mandatory minor caps where law requires.
- Under-18 accounts (age gate) see no gacha banners where required by local law.

### Receipt validation

All purchases are validated server-side before granting:

- iOS: StoreKit 2 signed transactions (JWS) + App Store Server Notifications v2 for refunds. Nakama 3.40+ improved Apple JWS validation; 3.42 added Go-runtime purchase/subscription validation with refund hooks.
- Android: Google Play Billing; verify `purchaseToken` with the Play Developer API; Real-time Developer Notifications (Pub/Sub) for refunds and voids.
- Refund or chargeback: revoke the granted items if possible; if spent, mark negative balance and block further purchases until resolved (standard industry practice; disclosed in ToS).
- Idempotency: grant keyed on `(store, transaction_id)` unique constraint.

## Power-bracketed competition

Leaderboards and events that pay big rewards use **brackets by troop power** (5 brackets per State, recomputed daily), so small players compete with small players. Global "top power" board still exists but pays cosmetics only.
