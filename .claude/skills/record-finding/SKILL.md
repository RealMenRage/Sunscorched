---
name: record-finding
description: Save a verified, non-obvious finding so no future session re-investigates it. Use after confirming a root cause, tool limit, gotcha, or external fact.
---

1. Only record what you verified (ran it, read the source/doc, saw the log). Guesses do not go in.
2. Add one row to the right section of `docs/LESSONS.md`: finding | how verified | date.
3. If it changes a decision, also add a row to `docs/decisions.md`. If it changes where code lives, update `docs/ARCHITECTURE.md`.
4. Remove or correct any row your finding makes wrong.
5. Commit it with the work that produced it.
