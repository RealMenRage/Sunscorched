# Changelog

Repo-level changes by date. Design deviations from the original brief are tracked in README "Changes from initial plan".

## 2026-12-09: Decisions round 1
- Added `docs/BUDGET.md`: 12-month lean budget per service, credits, month-by-month ramp, alarms.
- Terraform: lean staging (no NAT/interface endpoints, public-subnet tasks, t4g.micro DB/cache, $75 alarm); prod single cell, db.t4g.medium, cache.t4g.small, $500 alarm. New module inputs `enable_interface_endpoints`, `assign_public_ip`, `task_subnet_ids`.
- Website plan switched to React (Vite + TS) with GSAP + three.js; Cobble site is the animation direction only.
- Recorded D1, D2, D3, D5 approved and D7 deferred in STATUS and the decisions log.

## 2026-12-08: Token-efficient AI development setup
- Added `docs/ARCHITECTURE.md` (feature-based layout + feature map), `docs/LESSONS.md`, `docs/TOKEN_EFFICIENCY.md`, `benchmarks/`.
- Added Serena code-index MCP config (`.mcp.json`, `.serena/project.yml`) and `scripts/ai/` tools (`repo_map.py`, `affected_tests.py` + `test_map.json`, `run_quiet.sh`, `token_report.py`) with unit tests in CI.
- Added Claude skills: take-issue, write-plan, record-finding, token-benchmark. Concise AGENTS.md; CLAUDE.md rule 11.
- Added account ownership model and Apple/Google enrollment notes to BUILD_GUIDE.

## 2026-12-08: Phase 1 (planning)
- Added GDD (7 files), master blueprint, build guide, security plan, infra topology.
- Added skeleton Terraform (bootstrap, 7 modules, staging/prod envs). Not applied. AWS modules validated with OpenTofu 1.10.7 offline; Cloudflare modules validate in CI.
- Added CLAUDE.md (session-start checklist), AGENTS.md, .cursor rules, .claude agents + shared settings, model playbook, STATUS, decisions log, handoff, workflow, seed backlog, Claude Team migration guide, original brief.
- Added CI (banned terms, gitleaks, tofu fmt/validate, Trivy), issue/PR templates, CODEOWNERS, Discord desired state, local dev compose.
