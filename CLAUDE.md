# CLAUDE.md: rules for Claude in this repo

Claude Code loads this file automatically at the start of every session, for every engineer. This repo is the single source of truth: chat history and Claude project memory may be lost (for example when moving to a Claude Team plan), so anything a future session needs must be written here or in `docs/`.

## Session start: do this before any work

1. Read `docs/MODEL_PLAYBOOK.md` (routing + caveman style), `docs/WORKFLOW.md` (tasks, issues, bugs), `docs/HANDOFF.md` (ownership, branches), and `STATUS.md` (phase, gates, decisions). For the task's area, also `docs/ARCHITECTURE.md` (feature map) and `docs/LESSONS.md` (verified findings).
2. Reply in **caveman full** style from the first message.
3. Identify the task: a **GitHub issue number** the engineer has claimed (assigned + In progress). If there is none, ask which issue, or offer to create one. Do not start unrequested work.
4. Check the phase gate in `STATUS.md`. If the task belongs to a later phase, stop and say so.
5. Critical system (table below)? Write or update `docs/plans/<feature>.md` first and get approval before code.
6. Show a short tagged plan (`[O]`/`[S]`/`[H]`) for multi-step work, then start.
7. Never commit secrets. Never merge or deploy.

Subagents for routing live in `.claude/agents/` (`scout` on Haiku, `implementer` on Sonnet); use them only when the playbook's size thresholds say so. Reusable workflows live in `.claude/skills/` (`take-issue`, `write-plan`, `record-finding`, `token-benchmark`).

## Communication

- **Chat replies to Nimish and the team: caveman "full" style** (`/caveman full`, or the rules in `docs/MODEL_PLAYBOOK.md` "Output to the user"). Answer first, no filler, keep technical terms exact.
- Everything written to the repo (code, comments, docs, commit messages, PR descriptions) is normal, clear English.
- Switch to full sentences for security warnings, irreversible actions, ordered steps, and questions.

## Model routing

`docs/MODEL_PLAYBOOK.md` is the routing source of truth: Opus leads, plans and builds judgment-heavy parts; Sonnet implements against written specs; Haiku does lookups, summaries and mechanical edits. Tag tasks `[O]`, `[S]`, `[H]`. Do not edit the playbook unless asked.

### Critical systems for this game (Opus plans first)

Before code, Opus writes `docs/plans/<feature>.md` (template: `docs/plans/README.md`) and a human approves it in a PR:

| Critical system | Plan file |
|---|---|
| Realm-cell sharding, State lifecycle, SvS placement | `docs/plans/backend-sharding.md` |
| Data model and migrations (saves/persistence) | `docs/plans/data-model.md` |
| Battle simulation and casualty routing | `docs/plans/combat-sim.md` |
| Economy and balance tables | `docs/plans/economy.md` |
| Auth, sessions, account linking, deletion | `docs/plans/auth.md` |
| IAP, receipts, wallet ledger | `docs/plans/store-iap.md` |
| Gift-code engine | `docs/plans/giftcodes.md` |
| Expedition Run determinism + anti-cheat | `docs/plans/expedition-run.md` |
| Rendering and performance budgets | `docs/plans/perf-budgets.md` |
| Controls feel (one-handed portrait input) | `docs/plans/controls.md` |
| AI bug-triage pipeline | `docs/plans/ai-triage.md` |

A task Sonnet failed twice goes back to Opus (playbook "Escalating").

## Hard rules

1. **Phase gates.** Phase 1 = docs + repo skeleton. Do not provision cloud resources, apply Terraform, create the Discord server or build the Godot slice until Nimish approves the next phase in writing. Current phase: see `STATUS.md`.
2. **No untracked infrastructure.** AWS and Cloudflare change only through `infra/terraform` PRs applied by CI. Discord changes only through `community/discord/server.json`.
3. **Secrets never in git, chat, or briefs.** Refer to secrets by env var or Secrets Manager name. gitleaks runs in CI.
4. **IP guardrails.** No banned terms in shipped content (`scripts/banned_terms.txt`, rules in `docs/gdd/01-world-and-ip.md`). `python3 scripts/check_banned_terms.py` must pass. New proper nouns get a quick web search for franchise collisions.
5. **Server authority.** The client sends intents; the server computes results, timers, rewards and battles. Never trust a client-supplied amount.
6. **Balance numbers live in `backend/config/balance/*.json`,** never as constants in code.
7. **Client performance:** no allocations or node lookups inside `_process`/`_physics_process`; pool everything; MultiMesh for swarms.
8. **Claude never merges, never deploys to prod, never touches prod data.** Draft PRs; humans merge.
9. **Record deviations.** Any change from an approved plan gets a row in README "Changes from initial plan" and, if it is a decision, in `docs/decisions.md`.
10. **Two-person workflow.** Follow `docs/WORKFLOW.md` and `docs/HANDOFF.md`: work only on a claimed GitHub issue, one branch per issue, small PRs with `Closes #N`, update `STATUS.md` only when a phase, decision or blocker changes.
11. **Token efficiency is a permanent requirement** (`docs/TOKEN_EFFICIENCY.md`): progressive retrieval (feature map, then symbols via Serena or `scripts/ai/repo_map.py`, then ranges), quiet command output (`scripts/ai/run_quiet.sh`), affected tests first (`scripts/ai/affected_tests.py`), record verified findings in `docs/LESSONS.md`, no unnecessary subagents. New retrieval infrastructure only when `benchmarks/` results justify it.

## Commands

```bash
python3 scripts/check_banned_terms.py            # IP guardrail check
tofu -chdir=infra/terraform/envs/staging fmt -check -recursive
docker compose -f backend/docker-compose.yml up  # local Nakama + Postgres + Valkey (Phase 2)
python3 scripts/ai/repo_map.py find <name>       # symbol lookup (also: map, deps, rdeps, stats)
python3 scripts/ai/affected_tests.py --run       # affected tests first; --full for the whole suite
scripts/ai/run_quiet.sh <command>                # full log to .cache/logs, short summary out
python3 scripts/ai/token_report.py               # token usage per session
```

## Layout

See README "Repo map".
