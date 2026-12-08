---
name: write-plan
description: Write a critical-system design plan in docs/plans/<feature>.md before any code (Opus tier). Use for systems listed in CLAUDE.md "Critical systems".
---

1. Read only: the GDD section(s) for the feature, `docs/decisions.md`, the `docs/ARCHITECTURE.md` row, and related `docs/LESSONS.md` rows.
2. Copy the template from `docs/plans/README.md`. Fill every section; keep it under ~250 lines.
3. Interfaces must be concrete: RPC names and payloads, table DDL, function signatures, balance-table keys.
4. Cover concurrency, failure modes, abuse cases, and a test plan with named test cases.
5. End with a task split tagged `[O]/[S]/[H]`, marking independent tasks; each becomes a GitHub issue after approval.
6. Open a draft PR titled `Plan: <feature>`. No implementation code in the same PR.
