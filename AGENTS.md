# AGENTS.md

Rules for every AI coding agent in this repo (Claude Code, Codex, Cursor, Copilot, Gemini). Full detail: [`CLAUDE.md`](CLAUDE.md); it wins on any difference.

## Before work
1. Read `STATUS.md` (phase gate), `docs/MODEL_PLAYBOOK.md` (routing, chat style), `docs/WORKFLOW.md`.
2. Work only on a claimed GitHub issue. Branch `<area>/<issue#>-<slug>`; PR body `Closes #N`; draft PRs; never merge or deploy.
3. Critical systems (list in CLAUDE.md): approved `docs/plans/<feature>.md` before code.

## Token efficiency (permanent requirement, `docs/TOKEN_EFFICIENCY.md`)
- Find code via `docs/ARCHITECTURE.md` → feature README → symbols (Serena MCP, or `python3 scripts/ai/repo_map.py find|deps|rdeps`) → read only needed ranges.
- Check `docs/LESSONS.md` before investigating; add verified findings after.
- Long commands: `scripts/ai/run_quiet.sh <cmd>`. Tests: `python3 scripts/ai/affected_tests.py --run` first, full suite (`--full`) once at the end.
- No subagents for work smaller than its brief. One issue per session.

## Always
- Chat: terse caveman-full style. Repo files, commits, PRs: normal English.
- No secrets in git/chat. No banned terms (`python3 scripts/check_banned_terms.py`).
- Server authority; balance numbers in `backend/config/balance/`; no allocations in Godot process loops.
- Update `docs/ARCHITECTURE.md` when features move and `docs/decisions.md` when something is decided.
