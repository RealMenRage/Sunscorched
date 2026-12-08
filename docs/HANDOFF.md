# Handoff and Two-Person Workflow

How Nimish and the second engineer work independently without stepping on each other, and how either of you (or a fresh Claude session) picks up the other's work.

## 1. Ownership areas

Each area has one **owner** (decides, reviews) and may have a **backup**. Proposed split; change it in this table by PR.

| Area | Paths | Owner | Backup |
|---|---|---|---|
| Product, GDD, economy, live-ops | `docs/gdd/`, `backend/config/balance/` | Nimish | Engineer |
| Infra + security | `infra/`, `docs/security.md`, `.github/workflows/` | Nimish (approver), Claude drafts | Engineer |
| Backend (Nakama modules, frontier services, DB) | `backend/` | Engineer | Nimish |
| Client (Godot) | `client/` | Engineer | Nimish |
| Art/audio pipeline | `client/assets/`, `art/` | Nimish | Engineer |
| Website | `website/` | Nimish | Engineer |
| Community (Discord) | `community/` | Nimish | Engineer |

Rule: you can change anything, but a PR touching another owner's area needs that owner's review (`.github/CODEOWNERS` enforces it once the repo is in a GitHub org).

## 2. Where the truth lives

| Question | Look in |
|---|---|
| What phase are we in, who is doing what, what is blocked? | `STATUS.md` |
| What is the game? | `docs/gdd/` |
| How is it built? | `docs/blueprint/MASTER_BLUEPRINT.md`, `docs/BUILD_GUIDE.md` |
| Why was X decided? | `docs/decisions.md` |
| What changed from the original brief? | README "Changes from initial plan" |
| Detailed design of a critical system | `docs/plans/<feature>.md` |
| Rules for Claude | `CLAUDE.md`, `docs/MODEL_PLAYBOOK.md` |

Never keep important state only in chat, DMs, or a Claude conversation.

## 3. Daily flow

Full detail with an example: `docs/WORKFLOW.md`. Tasks live on the GitHub Projects board, not in chat.

1. Pull `main`. Glance at the board (In progress, In review) and `STATUS.md` (phase, blockers).
2. Pick an issue in **Ready**. Assign yourself and move it to **In progress**. That is how you accept a task.
3. Branch: `<area>/<issue#>-<slug>` (e.g. `infra/12-budgets`, `client/57-bullet-pool`). Claude: `claude/<issue#>-<slug>`.
4. Small PRs (aim < 400 lines of non-generated change). Use the PR template; body says `Closes #N`.
5. CI must be green. Owner of the area reviews. Squash-merge; the issue closes itself.
6. Update `STATUS.md` only when a phase, decision or blocker changes.

## 4. Picking up someone else's work

1. Read the issue (description, comments, linked PR, branch).
2. Read the linked plan in `docs/plans/` and the open PR description.
3. Check out the branch; read the last commits. The issue or PR should end with "Handoff notes". If it does not, ask the other person before rewriting.
4. If you take over, reassign the issue to yourself and say so in a comment.

### Handoff notes template (paste as an issue or PR comment when you stop mid-task)

```
### Handoff notes
- Done: …
- Next step: …
- Open questions: …
- How to run/test: …
- Gotchas: …
```

## 5. Working with Claude

- Start every Claude session in this repo; it reads `CLAUDE.md` automatically.
- Give Claude a task from `STATUS.md`; ask it to update `STATUS.md` in its PR.
- Critical systems: ask for the `docs/plans/<feature>.md` first, review it, then ask for code.
- Each person can run Claude independently on separate branches. Do not run two Claude sessions on the same branch.
- Claude opens PRs as drafts; the area owner reviews and merges.

## 6. Communication

- Async by default: GitHub PRs and issues.
- Quick chat and alerts: Discord STAFF category (`#staff-chat`, `#ops-alerts`).
- Weekly 30-min sync: review `STATUS.md`, phase gate decisions, and `docs/decisions.md` open questions.

## 7. Secrets and access handoff

- Shared credentials: password manager vault "Sunscorch" only. Never in git, Discord, or Claude chats.
- Each person has their own AWS Identity Center user, Cloudflare member, GitHub account, Apple/Google console role. No shared logins.
- Offboarding: remove from vault, AWS, Cloudflare, GitHub, Apple, Google, Discord staff role; rotate any secret they could read.
