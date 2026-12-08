# Moving to a Claude Team Plan

## Recommendation

**Yes, switch, ideally before Phase 2.** Reasons for a 2-person studio:

- One organization: both engineers share Projects, connectors and this repo's Claude setup instead of two personal accounts.
- Claude Code is included on every seat. Mix seats: **1 Premium** ($125/mo monthly or $100/mo annual; ~6.25x Pro usage) for whoever drives Claude hardest, **1 Standard** ($25/$20) for the other. Team needs at least 2 seats.
- Admin controls: SSO/domain capture, roles, org spend caps, connector management.
- Connectors included: GitHub, Google Drive/Gmail/Calendar, Microsoft 365, Slack.

What Team does **not** include: no Microsoft 365 or Azure licenses or credits, no AWS credits. The M365 connector only reads M365 data you already pay for. So it does not change the AWS + Cloudflare plan. (Checked on Anthropic's Team plan page, Dec 2026.)

## Assume nothing carries over

Personal-account Projects, chat history and Claude project memory may not move to the Team org. This repo is built to survive that:

| Needed by a fresh Claude session | Where it lives in the repo |
|---|---|
| Rules, communication style, phase gates | `CLAUDE.md` |
| Model routing | `docs/MODEL_PLAYBOOK.md` |
| Current phase, tasks, blockers, open decisions | `STATUS.md` |
| Why things were decided | `docs/decisions.md` |
| Changes from the original brief | `README.md` "Changes from initial plan" |
| The original brief (verbatim) | `docs/brief/original-brief.md` |
| How two people work together | `docs/HANDOFF.md` |
| Shared Claude Code settings (safe permissions, no secrets) | `.claude/settings.json` |
| Feature map, verified findings, token rules | `docs/ARCHITECTURE.md`, `docs/LESSONS.md`, `docs/TOKEN_EFFICIENCY.md` |
| Skills, subagents, code-index MCP config | `.claude/skills/`, `.claude/agents/`, `.mcp.json`, `.serena/project.yml` |

## Switch checklist

Owner: Nimish, unless noted.

1. [ ] Create the Team org at claude.com (Team plan). Pick seat types (Premium + Standard).
2. [ ] Invite the second engineer. Set roles (both Admin or Nimish Owner + engineer Member).
3. [ ] Connect GitHub for the org (Claude GitHub App on the Sunscorched repo, and gamehost-platform read-only if you still want the website reference).
4. [ ] Re-add connectors: Cloudflare (check it points at the Sunscorch account), Figma, AWS MCP (read-only role, Phase 2), Slack only if adopted.
5. [ ] Create a Project "Sunscorch" in the Team org; add the repo.
6. [ ] Paste the **project instructions** below into the Project's instructions.
7. [ ] Upload or link `docs/MODEL_PLAYBOOK.md` (it is already in the repo; uploading is optional).
8. [ ] Start a first session with: "Read CLAUDE.md, STATUS.md and docs/decisions.md, then summarize where we are." Check the summary matches reality.
9. [ ] Each person: install Claude Code locally (`claude` CLI or desktop app), sign in with the Team account, clone the repo. Personal `~/.claude` settings stay personal; shared settings come from `.claude/settings.json` in the repo.
10. [ ] Secrets: never paste into Claude. Claude reads them only via environment variables or Secrets Manager in CI.
11. [ ] Set org spend caps.
12. [ ] Cancel the old personal subscription only after step 8 works.

### Project instructions to paste

```
Project: Sunscorch (repo RealMenRage/Sunscorched). The repo is the source of truth: read CLAUDE.md, STATUS.md and docs/decisions.md before working.
Reply to the team in caveman "full" style (/caveman full). Repo files, commits and PRs are written normally.
Model routing: follow docs/MODEL_PLAYBOOK.md (Opus leads/plans critical systems in docs/plans/<feature>.md first, Sonnet implements, Haiku for lookups and mechanical work).
Respect phase gates in STATUS.md: no cloud provisioning, Discord changes or Godot builds without written approval for that phase.
IP guardrails: no banned terms (scripts/banned_terms.txt); never merge or deploy to prod; never handle secrets in chat.
```
