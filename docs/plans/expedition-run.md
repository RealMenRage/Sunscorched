# Plan: expedition-run
Status: draft   Owner: Cursor   Approved by: —

## Goal and done criteria

Client-simulated Expedition Run with signed `run_ticket`, compressed input log, server bounds check, reward tables, and sampled Go replay verifier. Done when: ticket HMAC schema is fixed, submit RPC rejects out-of-bound results, verifier mismatches flag accounts, and sim is fixed-step deterministic (60 Hz).

## Context

- GDD 02 Expedition Run + anti-cheat; decisions: arcade client-sim + signed tickets; security §1 #7; blueprint `services/replayverify`; `plans/economy.md` arcade rewards; Phase 3 slice.

## Design

### Interfaces (RPCs, tables, messages, function signatures)

**Ticket**

```go
type RunTicket struct {
  TicketID    string `json:"ticket_id"`
  AccountID   string `json:"account_id"`
  CharacterID string `json:"character_id"`
  StageID     string `json:"stage_id"`
  Seed        uint64 `json:"seed"`
  LoadoutHash string `json:"loadout_hash"` // heroes+squad snapshot
  IssuedAt    int64  `json:"issued_at"`
  ExpiresAt   int64  `json:"expires_at"`  // issued_at + 15m
}
// Wire: base64(payload) + "." + hex(HMAC-SHA256(payload, RUN_TICKET_KEY))
```

**RPCs**

| RPC | Request | Response |
|---|---|---|
| `rpc_run_begin` | `{ "stage_id", "mode": "campaign"|"storm_front" }` | `{ "ticket": string, "bound_hints": {...} }` |
| `rpc_run_submit` | `{ "ticket", "input_log_b64", "summary": ResultSummary }` | `{ "rewards_mail_id", "stars", "verify": "accepted"|"queued" }` |

```go
type ResultSummary struct {
  DurationMs   int32   `json:"duration_ms"`
  SquadEnd     int32   `json:"squad_end"`
  SquadPeak    int32   `json:"squad_peak"`
  BossKilled   bool    `json:"boss_killed"`
  ShieldBreaks int16   `json:"shield_breaks"`
  Score        int64   `json:"score"`
  Stars        int8    `json:"stars"`
}
```

**DDL**

```sql
CREATE TABLE run_tickets (
  ticket_id UUID PRIMARY KEY,
  account_id UUID NOT NULL,
  character_id UUID NOT NULL,
  stage_id TEXT NOT NULL,
  seed BIGINT NOT NULL,
  loadout_hash TEXT NOT NULL,
  issued_at TIMESTAMPTZ NOT NULL,
  expires_at TIMESTAMPTZ NOT NULL,
  consumed_at TIMESTAMPTZ
);

CREATE TABLE run_submissions (
  submission_id UUID PRIMARY KEY,
  ticket_id UUID NOT NULL REFERENCES run_tickets(ticket_id),
  summary JSONB NOT NULL,
  input_log_sha256 BYTEA NOT NULL,
  input_log_s3_key TEXT,              -- large logs to S3; small inline optional
  verify_status TEXT NOT NULL CHECK (verify_status IN ('accepted','queued','match','mismatch','error')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

**Bounds (`arcade_rewards.json` / `expedition_bounds.json`)**

- Precomputed per `(stage_id, loadout_power_bucket)`: max score, max squad_peak, min/max duration_ms.
- Submit fails if outside bounds or ticket expired/reused.

**Replay verifier (`services/replayverify`)**

```go
func Verify(ticket RunTicket, inputs InputLog, summary ResultSummary, cfg StageConfig) (match bool, got ResultSummary, err error)
```

- Sample: 5% random + 100% Storm Front leaderboard top 100 + any `risk_score` high.
- Fixed-step 60 Hz; seeded PRNG; analytic bullets; Jolt queries non-authoritative for gameplay motion.
- Mismatch → raise risk_score, void leaderboard row, hold rewards if not yet claimed (mail delayed until verify for top ranks).

### Data and state

- Input log: lane position @ 20 Hz, compressed (delta + varint); boost-gate choices as events.
- Rewards: **server table only**; summary never carries reward amounts.
- Daily full-reward allowance shared with economy plan (default 10).

### Failure modes and concurrency

- Double submit: `consumed_at` CAS on ticket.
- Verifier backlog: queue in Valkey/SQS; lag alert >10 min.
- Clock skew: duration vs wall clock ±2 s tolerance; sim duration from input length primary.

### Security and abuse cases

- Forged ticket: HMAC fail.
- Speed hack: duration too short vs input samples / bounds.
- Modified spawn tables: replay mismatch.
- Ticket farming without play: empty/short input_log rejected.
- HMAC key in Secrets Manager; rotate with dual-key accept window.

## Task split

- [O] Approve ticket fields + verify sampling policy
- [S] `rpc_run_begin/submit` + ticket table + bounds check
- [S] Headless Go port of spawn/gate/boss rules for verifier (share golden tests with client)
- [S] Verifier worker + mismatch → risk_score
- [S] Client fixed-step sim + input recorder (Phase 3)
- [H] Bound tables generator script from offline sims

## Test plan

- Unit: HMAC round-trip; expired/reused ticket; bounds reject.
- Integration: begin→submit→mail; verifier match on golden input; mismatch flags.
- Load: 100 submits/s bounds path; verifier throughput target 20 replays/s/task.
- Manual: play stage 1 on device; confirm stars + allowance.

## Rollout and rollback

Flag `expedition_verify_sample_rate` (start 100% internal, 5% prod). Rollback: accept-with-bounds only, pause leaderboards.

## Open questions

- Delay mail until verify for all runs or only leaderboard? Recommend delay for Storm Front, instant for campaign under bounds.
- Share sim code via codegen from one source — Go canonical + GDScript port, or vice versa?
- Mini-games reuse same ticket pattern in Phase 5 — keep interfaces generic now?
