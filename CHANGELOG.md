# Changelog

Repo-level changes by date. Design deviations from the original brief are tracked in README "Changes from initial plan".

## 2026-12-08: Phase 1 (planning)
- Added GDD (7 files), master blueprint, build guide, security plan, infra topology.
- Added skeleton Terraform (bootstrap, 7 modules, staging/prod envs). Not applied. AWS modules validated with OpenTofu 1.10.7 offline; Cloudflare modules validate in CI.
- Added CLAUDE.md (session-start checklist), AGENTS.md, .cursor rules, .claude agents + shared settings, model playbook, STATUS, decisions log, handoff, workflow, seed backlog, Claude Team migration guide, original brief.
- Added CI (banned terms, gitleaks, tofu fmt/validate, Trivy), issue/PR templates, CODEOWNERS, Discord desired state, local dev compose.
