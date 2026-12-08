# Task Workflow (for a first-time two-person team)

**Short answer: use GitHub Issues + a GitHub Projects board. Not Slack, not a custom tool.** Tasks live next to the code, PRs close them automatically, Claude can read and update them, and it is free.

Discord is for talking; GitHub is for tracking. A GitHub → Discord webhook posts issue/PR activity into the private `#dev-feed` channel so you both see changes without checking GitHub.

## The pieces

| Piece | What it is | Used for |
|---|---|---|
| **Issue** | One task, bug or feature. Has a number (`#42`). | The unit of work |
| **Project board** "Sunscorch" | Kanban columns over all issues | Seeing who does what |
| **Labels** | Tags on issues | Area, type, priority |
| **Assignee** | Person on the issue | "I've got this" |
| **Milestone** | Phase 2a, 2b, 3 … | Grouping by phase gate |
| **Pull request** | Code change | Says `Closes #42` so merging closes the issue |

### Board columns

`Triage` → `Backlog` → `Ready` → `In progress` → `In review` → `Done`

- **Triage:** new bugs and player tickets land here until someone sets severity, area and owner.
- **Backlog:** ideas and tasks not yet specified.
- **Ready:** clear enough to start (has done-criteria; critical systems have an approved plan).
- **In progress:** someone is assigned and working.
- **In review:** PR open.
- **Done:** merged (moves automatically when the PR closes the issue).

### Labels

- Area: `area:client`, `area:backend`, `area:infra`, `area:art`, `area:audio`, `area:web`, `area:community`, `area:design`, `area:security`
- Type: `type:task`, `type:bug`, `type:feature`, `type:plan` (an Opus plan doc)
- Priority: `P0` (now/blocker), `P1` (this phase), `P2` (later)
- Bug severity: `S1`-`S4` (see "Bugs and player tickets"); source: `source:discord`, `source:in-game`, `source:staff`; `type:support` for player tickets
- Model tier hint (optional): `tier:O`, `tier:S`, `tier:H`
- Special: `blocked`, `needs-decision`, `ai-triage` (later: lets the Claude bug-fix Action pick it up), `good-first-task`

## The loop, in example form

> Nimish is animating rigs. The engineer opens the board, sees `#57 Pool manager for bullets` in **Ready** with `area:client`.

1. **Claim:** engineer assigns themself on `#57` and drags it to **In progress**. (That's the whole "accept a task" step. If someone is already assigned, it's taken.)
2. **Branch:** `client/57-bullet-pool` (format `<area>/<issue#>-<slug>`).
3. **Work + commit.** Push early; open a **draft PR** when there is something to see.
4. **PR body** contains `Closes #57`. Card moves to **In review**.
5. **Review:** area owner (CODEOWNERS) reviews. CI must pass.
6. **Merge:** squash-merge. Issue `#57` closes and moves to **Done** automatically.
7. **Stopping mid-task?** Comment on the issue with the handoff notes template (`docs/HANDOFF.md` §4) and unassign yourself, or leave assigned if you'll be back within 2 days.

Found a bug while working? Open a new issue with the Bug template; don't widen your PR.

## Communication (how a small game studio talks)

| Need | Use | Why |
|---|---|---|
| Discussion about a specific task or bug | Comments on that **issue** | Stays attached to the work forever |
| Code feedback | **PR review** comments | Line-level, resolves when fixed |
| Design debates, proposals, "should we…?" | **GitHub Discussions** (categories: Design, Tech, Ideas, Announcements) | Threaded, searchable, can be converted to an issue |
| Quick real-time chat, calls, screen share | Private Discord **STAFF** category: `#staff-chat`, `#dev-feed` (GitHub webhook), `#ops-alerts`, `#ai-triage-logs`, voice channel `Studio` | You already run Discord for players |
| Decisions | `docs/decisions.md` via PR | Durable record |
| Weekly sync | 30-min call in Discord voice | See below |

Rule of thumb: if it matters next week, it goes in GitHub, not only in Discord. No Slack until the team is ~5+ people or partners need Slack Connect.

## Bugs and player tickets (studio-style pipeline)

```
Player: Discord #bug-reports forum post ─┐
Player: in-game "Report bug" ────────────┼─▶ bug_tickets table ─▶ GitHub issue (auto)
Staff/QA: GitHub Bug template ───────────┘     labels: type:bug, S1-S4, area:*, source:discord|in-game
                                                   │
                                     Board column "Triage" (new bugs land here)
                                                   │  weekly or immediately for S1
                                     Triage owner sets severity + area + assignee
                                                   ▼
                                     Ready ─▶ In progress ─▶ PR "Closes #N" ─▶ Done
                                                   │
                       Bot posts status back to the Discord thread: "Investigating" → "Fix in review" → "Fixed in build X"
```

Severity labels:

| Label | Meaning | Response target |
|---|---|---|
| `S1` | Crash, data loss, payment/economy exploit, security issue, outage | Same day; hotfix or server-side kill switch via remote config |
| `S2` | Major feature broken for many players, no workaround | Next build |
| `S3` | Feature broken with workaround, or affects few players | Scheduled in phase |
| `S4` | Cosmetic, typo, minor polish | Backlog |

Player support tickets (account help, purchase problems) follow the same path with `type:support` and the `#account-help` channel; anything involving account recovery follows `docs/security.md` §1 #10 (never move accounts without provider proof). Duplicates get closed with a link to the main issue; the bot still replies to the player's thread.

Until the backend intake exists (Phase 2b, backlog #17), triage Discord bug posts by hand: copy into a GitHub Bug issue and paste the issue link in the Discord thread.

Security bugs: never discussed in public channels or public issues. Use a private GitHub security advisory and `#staff-chat`.

## Weekly rhythm (30 minutes)

1. Walk the board right-to-left (Done, In review, In progress).
2. Pull the next tasks from Backlog to Ready; check each has done-criteria.
3. Review `needs-decision` issues and `STATUS.md` decisions table.

## Where `STATUS.md` fits

`STATUS.md` holds only the high-level picture: current phase, phase-gate decisions, owner actions (sign-ups), blockers. Day-to-day tasks live on the board. Claude updates `STATUS.md` when a phase changes or a decision is made.

## Claude in the loop

- Ask Claude: "take issue #57". It reads the issue, follows `CLAUDE.md`, branches `claude/57-bullet-pool`, opens a draft PR with `Closes #57`.
- Claude can create issues from plans: each approved `docs/plans/<feature>.md` ends with a task split; Claude turns it into issues with labels and tier hints.
- Claude never assigns humans or merges.

## Setup (one time, ~20 minutes, Nimish)

1. Move the repo into a GitHub organization (needed for CODEOWNERS teams, required reviews, Projects at org level). Free plan is fine for 2 people.
2. Invite the engineer with Write access.
3. Create labels (Claude can do this via the API once approved).
4. Create the Project (Projects → New → Board), add the columns above, enable the built-in workflows "Item closed → Done" and "Pull request merged → Done", "Auto-add to project" for this repo.
5. Branch protection on `main`: require PR, 1 approval, passing CI, no force pushes.
6. Discord `#dev-feed`: in the Discord channel settings create a webhook, then in GitHub repo Settings → Webhooks add `<discord webhook url>/github` (content type JSON; choose Issues, Pull requests, Pushes, Workflow runs). Keep the URL secret.
7. Create milestones: `Phase 2a`, `Phase 2b`, `Phase 3`, `Alpha`, `Soft launch`.
8. Seed issues from `docs/backlog.md` (Claude can do it once approved).

## Why not Slack, Jira, Linear, Trello, or a custom tool?

- **Slack:** chat, not tracking; Discord already covers chat.
- **Jira/Linear:** good, but another login and sync; overkill for two people. **Upgrade path:** Linear (or Jira) once the team passes ~5 people or adds non-engineers (QA, community managers); both sync two-way with GitHub issues, so nothing is lost.
- **Trello/Notion:** not linked to PRs; tasks drift from code.
- **Custom tool:** costs build time and maintenance for no gain over GitHub Projects.
