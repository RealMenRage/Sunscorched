# Plans for critical systems

Opus writes a plan here **before** any code for a critical system (list in `CLAUDE.md`). A human approves it in a PR. Sonnet then implements against it.

## Template

```markdown
# Plan: <feature>
Status: draft | approved | superseded   Owner: <name>   Approved by: <name, date>

## Goal and done criteria
## Context (links to GDD sections, decisions)
## Design
### Interfaces (RPCs, tables, messages, function signatures)
### Data and state
### Failure modes and concurrency
### Security and abuse cases
## Task split ([O]/[S]/[H], independent tasks marked)
## Test plan (unit, integration, load, manual)
## Rollout and rollback
## Open questions
```

## Queue (Phase 2 order)

1. `backend-sharding.md` — draft present
2. `data-model.md` — draft present
3. `auth.md` — draft present
4. `giftcodes.md` — draft present
5. `store-iap.md` — draft present
6. `combat-sim.md`, `economy.md` — draft present
7. `expedition-run.md`, `perf-budgets.md`, `controls.md` (Phase 3 impl; plans draft present)
8. `ai-triage.md` — draft present

Human approval of each plan (PR review) still required before implementation code for that system.
