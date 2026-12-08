# GDD 07: Accounts, Live-Ops, Discord, Gift Codes, AI Bug Triage, Compliance

## Accounts

| Feature | Design |
|---|---|
| Guest | Silent device account on first launch (Nakama device auth). Prompt to link at FTUE minute ~12 and before any purchase. |
| Apple | Sign in with Apple (required by Apple when any third-party login is offered). |
| Google | Google Play Games Services v2 (Android). Godot Foundation now maintains the Play Games Services and StoreKit 2 plugins (Apr 2026 update). |
| Binding | Guest → Apple/Google link keeps the same user ID. Unlinking is allowed only if another method remains. |
| Multi-character | One character per State, max 3; switch in Settings. |
| UID | Public 10-digit player UID (not the internal UUID) for support, Discord linking and gift-code portal. |
| Account deletion | In-app Settings → Account → Delete. 14-day grace (login cancels), then hard delete of personal data; purchase records kept anonymized as law requires. Also a web form for users who lost the app (Google Play requires a web link). |

Server authority: every timer, inventory change, battle and purchase grant happens on the server. The client sends **intents** (`build(building_id)`, `march(target, troops)`), never results.

## Remote config and OTA

- Balance tables (`backend/config/balance/*.json`) are versioned in git, validated by JSON Schema in CI, pushed to the DB `remote_config` table by a GitHub Action (staging on merge, production on manual approval).
- Clients fetch config on login and on a `config_changed` notification. Each config has `min_client_version`.
- OTA content: Godot `.pck` resource packs (art, audio, localized text, non-code data) on Cloudflare R2 behind the CDN, versioned by hash. **No new executable code via OTA** (Apple 2.5.2 / Google Play policy). GDScript inside downloaded packs is not allowed in production builds; packs are data only.

## Push notifications

APNs (token-based auth key) and FCM HTTP v1. Sent by a small Go worker reading a Valkey queue.

| Push | Default | Throttle |
|---|---|---|
| Incoming attack / rally | On | 1 per 10 min |
| Shield expiring (1 h before) | On | |
| Convoy Patrol full | On | 1 per day |
| Builder/research done | Off (opt-in) | |
| Weekly gift code | On | Friday only |
| Clan rally scheduled | On | |

Quiet hours per device local time (default 23:00-07:00, except incoming attacks if the player opts in).

## Telemetry

Events from client and server go to a single `events` pipeline: client batches to a Nakama RPC, server writes to Postgres partitioned table for 30 days and streams to S3 (Parquet via Firehose) for long-term analysis. FTUE funnel, retention (D1/D7/D30), economy sources/sinks, crash-free sessions. No third-party ad SDKs at launch (privacy + ATT simplicity).

## Discord server (built as code)

Desired state lives in `community/discord/server.json` and is applied by an idempotent script (dry run by default, never deletes), the same pattern as the Gamehost repo's Cobble Discord. That keeps Discord tracked in git like Terraform.

| Category | Channels | Permissions |
|---|---|---|
| WELCOME & INFO | `#rules-and-verify`, `#announcements`, `#patch-notes`, `#event-calendar`, `#faq-and-guides` | Read-only except staff; verify via Rules Screening |
| REWARDS & COMMUNITY | `#weekly-gift-codes` (read-only feed, webhook posts), `#giveaways-and-milestones`, `#general-chat`, `#media-and-clips`, `#strategy-and-builds` | Gift codes: only the Sunscorch bot posts |
| STATES & DIPLOMACY | `#clan-recruitment` (forum), `#svs-war-room`, per-State `#state-001-chat` … | Per-State channels visible only to role `State 001` etc. (granted by account linking) |
| SUPPORT & BUG TRIAGE | `#bug-reports` (forum with tags: crash, gameplay, purchase, account, visual; template post), `#account-help` | Public |
| STAFF (private) | `#staff-chat`, `#dev-feed` (GitHub webhook), `#ai-triage-logs`, `#ops-alerts`, `#svs-telemetry`, `#mod-log`, voice `Studio` | Staff role only |

Roles: `Staff`, `Moderator`, `Linked Rigrunner`, `State NNN` (auto-created when a State opens), `Clan Leader` (verified R5), ping roles (patch notes, events, gift codes).

### Discord ↔ game account linking

1. Player runs `/link` in Discord. Bot replies (ephemeral) with a one-time 8-character code, valid 10 min.
2. Player enters the code in game: Settings → Community → Link Discord.
3. Server binds `discord_user_id ↔ account_id`, then calls the bot to grant `Linked Rigrunner` and the `State NNN` role(s) for their characters.
4. One-time welcome bundle goes to Oasis Mail. Unique constraint on both sides so one Discord account links one game account and vice versa.

Per-State channels are created by the bot when a State opens (the State lifecycle job emits `state_opened`).

## Gift code engine

### Tables (Postgres, migrations in Phase 2)

```sql
CREATE TABLE promo_codes (
  code            TEXT PRIMARY KEY CHECK (code ~ '^[A-Z0-9-]{4,24}$'),
  campaign        TEXT NOT NULL,                 -- 'weekly', 'discord_link', 'creator', 'support'
  reward_payload  JSONB NOT NULL,                -- validated against schema; item ids from balance tables
  starts_at       TIMESTAMPTZ NOT NULL,
  expires_at      TIMESTAMPTZ NOT NULL,
  max_global      INTEGER,                       -- NULL = unlimited
  claimed_count   INTEGER NOT NULL DEFAULT 0,
  min_citadel     SMALLINT NOT NULL DEFAULT 1,
  state_ids       INTEGER[],                     -- NULL = all States
  vip_min         SMALLINT,                      -- NULL = no VIP rule
  per_account     SMALLINT NOT NULL DEFAULT 1,
  created_by      TEXT NOT NULL,                 -- 'scheduler', staff email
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
  PRIMARY KEY (code, account_id)          -- per-account single use enforced by the DB
);
```

### Redemption flow

1. Rate limit: Valkey token bucket per account (5 attempts / min, 30 / day) and per IP (web portal). Failed attempts beyond 10/day lock code entry for 24 h (stops brute force).
2. Normalize (uppercase, strip spaces), look up code; check window, Citadel, State, VIP, disabled.
3. Valkey `SET NX` claim lock `claim:{code}:{account}` (30 s) to collapse double taps.
4. One Postgres transaction: `UPDATE promo_codes SET claimed_count = claimed_count + 1 WHERE code=$1 AND (max_global IS NULL OR claimed_count < max_global) RETURNING …` then `INSERT code_redemptions`, then insert Oasis Mail with the rewards. The DB is the source of truth; Valkey is only the fast lock.
5. Rewards arrive in **Oasis Mail** (claim button), so redemption works offline-safe and the web portal path is identical.

### Weekly drop (every Friday 16:00 UTC)

1. EventBridge Scheduler triggers the `giftcode-weekly` task.
2. It picks the next code from a reviewed name list (`backend/config/giftcodes/names.txt`, e.g. `SCORCH-WK01`, `OASIS-DROP`) or generates `WORD-WORD-NN` from a curated word list, then checks it against the banned-terms list.
3. Inserts the code with the reward payload from `weekly_rewards.json` (Amber Cells, speed-ups, Rigrunner shards), valid 7 days.
4. Posts a Discord embed via webhook to `#weekly-gift-codes` (code, rewards, expiry as a Discord timestamp `<t:…:R>` which shows a live countdown) and sends the opt-in push.

Claude is **not** in the production path. Claude drafts next month's code names and reward payloads as a PR for human review; the scheduler executes approved data. That keeps the weekly drop working even if no AI session is running.

### Apple / Google compliance note

Apple guideline 3.1.1 forbids using codes to unlock **paid** content or features outside IAP. Free promotional codes that grant in-game items are common in this genre and generally accepted, provided codes are never sold, never unlock IAP products, and the app does not direct users to buy elsewhere. We keep both: in-game Settings → Redeem Code, and a web portal at `sunscorch.com/redeem` (UID + code, Turnstile-protected, rate-limited) as a fallback if App Review objects. Record App Review's answer in `docs/decisions.md`.

## AI bug research and fix pipeline

```
Player ──in-game report──┐                                 ┌─▶ #ai-triage-logs (summary)
                         ├─▶ bug_tickets (Postgres) ──▶ Triage worker ──▶ GitHub issue (labels, repro)
Discord #bug-reports ────┘     ▲                          │
                               │                          ▼
                     CloudWatch Logs Insights      Claude Code (GitHub Action, on label "ai-triage")
                     read-only replica views         - reads issue + attached logs
                                                     - opens draft PR with fix + test
                                                     - never merges, never touches prod
                                                     ▼
                                     Human review ─▶ merge ─▶ deploy pipeline ─▶ bot updates Discord thread
```

In-game reports bundle: State ID, public UID, device model, OS, build hash, last 200 client log lines, last error trace, and (opt-in) a screenshot. Discord forum posts are linked to the account if the user is linked.

Guardrails (see `docs/security.md` §AI pipeline):

- The triage worker, not Claude, queries CloudWatch and the **read-only replica** through pre-written, parameterized queries, and attaches results to the issue with PII redacted (no emails, IPs, device IDs; UID only).
- Claude runs in GitHub Actions with repo-scoped permissions (`contents: write` on branches, `pull-requests: write`). No AWS credentials, no DB credentials.
- Player-written text is untrusted input (prompt-injection risk). It is quoted inside the issue as data; the Action's prompt says to treat it as data.
- Status posts back to Discord go through the bot with fixed templates ("Investigating", "Fix in review", "Fixed in build X").

## Compliance checklist (launch blockers)

| Item | Requirement | Where |
|---|---|---|
| Account deletion in app + web | Apple 5.1.1(v), Google Play | Settings, `sunscorch.com/delete-account` |
| Gacha odds disclosure | Apple 3.1.1, Google Play, CN/KR/JP law | Banner info + Help |
| Privacy policy + labels | App Store privacy nutrition label, Play Data safety form | Website + store listings |
| ATT | Only if we track across apps; we plan not to at launch | |
| GDPR / UK GDPR | Consent for analytics in EU/UK, data export, deletion, DPA with vendors | Consent screen on first launch (region by store country) |
| COPPA | Game targets 13+; neutral age gate; under-13 blocked or limited (no chat, no purchases, no analytics) | Age gate at first launch |
| Chat moderation | Profanity filter, report, block, mute; Apple 1.2 requires UGC filtering and reporting | Chat system |
| Loot box rules | Belgium (paid loot boxes effectively banned): disable paid pulls for BE storefront | Remote config per country |
| Refunds | Honor store refunds; revoke items | IAP service |
| Accessibility | Text scaling, colorblind-safe faction colors, haptics toggle | Settings |
