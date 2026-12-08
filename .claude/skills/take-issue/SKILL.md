---
name: take-issue
description: Start work on a GitHub issue in the Sunscorch repo with minimal tokens. Use when asked to "take issue #N", "work on #N", or to start any task.
---

1. Read the issue (`gh api repos/RealMenRage/Sunscorched/issues/N`); note area, done-criteria, linked plan.
2. Check `STATUS.md` phase gate. Later phase: stop and say so.
3. Critical system without an approved plan (CLAUDE.md table): use the `write-plan` skill instead of coding.
4. Locate code progressively: `docs/ARCHITECTURE.md` feature row, feature `README.md`, then symbols (Serena `find_symbol`, or `python3 scripts/ai/repo_map.py find NAME`). Read only needed ranges.
5. Check `docs/LESSONS.md` for the area before investigating anything.
6. Post a short tagged plan (`[O]/[S]/[H]`). Delegate only if work is large vs its brief (playbook); default is no subagents.
7. Branch `claude/N-slug`. Make the change.
8. Tests: `python3 scripts/ai/affected_tests.py --run` first; full suite (`--full`) only before marking ready or if > 1/5 of areas changed.
9. Record any verified non-obvious finding with `record-finding`. Update `docs/ARCHITECTURE.md` if features moved.
10. Draft PR with `Closes #N`, handoff notes if unfinished. Never merge.
