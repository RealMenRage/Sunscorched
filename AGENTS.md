# AGENTS.md

Instructions for any AI coding agent (Codex, Cursor, Copilot, Gemini, etc.) working in this repo.

**The rules are in [`CLAUDE.md`](CLAUDE.md). Read it fully before doing anything, and follow its "Session start" steps.** They apply to every tool, not only Claude.

Summary (CLAUDE.md wins on any difference):

1. Read `docs/MODEL_PLAYBOOK.md`, `docs/WORKFLOW.md`, `docs/HANDOFF.md`, `STATUS.md` first.
2. Chat replies: terse "caveman full" style. Repo files, commits, PRs: normal English.
3. Work only on a claimed GitHub issue; branch `<area>/<issue#>-<slug>`; PR body `Closes #N`.
4. Respect phase gates in `STATUS.md`. Critical systems need an approved `docs/plans/<feature>.md` before code.
5. No secrets, no banned terms (`python3 scripts/check_banned_terms.py`), never merge or deploy.
