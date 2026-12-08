# Token-Efficient AI Development (permanent requirement)

Goal: spend as few LLM tokens as possible **without** lowering code quality, security, maintainability or test reliability. This is a standing rule for every engineer and every AI tool (CLAUDE.md hard rule 11). Start simple; add heavier retrieval only when the benchmarks justify it.

## What is in place (and where)

| Requirement | How we do it | Where |
|---|---|---|
| Modular, feature-based architecture | One folder per game feature on server and client, each with its own README, tests, config; files < 400 lines | `docs/ARCHITECTURE.md` |
| Concise repo instructions | `AGENTS.md` (all tools) and `CLAUDE.md` (Claude, session-start checklist) | root |
| Persistent architecture docs, decisions, feature locations, lessons | Architecture + feature map, decision log, verified-findings log | `docs/ARCHITECTURE.md`, `docs/decisions.md`, `docs/LESSONS.md` |
| Lightweight, incremental symbol index | **Serena** (language-server symbol index, on now via `.mcp.json`) plus a zero-dependency fallback index for any tool or cloud session | `.mcp.json`, `.serena/project.yml`, `scripts/ai/repo_map.py` |
| Keyword search | `rg` (ripgrep); Claude Code's Grep tool | — |
| Dependency analysis | Serena `find_referencing_symbols`; `repo_map.py deps/rdeps` (imports, preloads, Terraform module sources, doc links) | |
| Semantic retrieval | **Deferred** until benchmarks justify it (see "When to add semantic search") | |
| Evaluate existing retrieval MCPs before building | Evaluation below; nothing custom built except a 200-line fallback script | this file |
| Progressive context retrieval | Feature map → feature README → symbol → range → whole file only if needed | `docs/ARCHITECTURE.md` "How a session finds things" |
| Limit tool output, filter logs | `scripts/ai/run_quiet.sh` keeps full logs in `.cache/logs/`, prints exit code, error lines, last 20 lines | |
| Affected tests first | `scripts/ai/affected_tests.py --run` maps changed paths to test commands (`test_map.json`); full suite before ready-for-review | |
| Record verified findings | `docs/LESSONS.md` + `record-finding` skill | |
| Reusable skills | `take-issue`, `write-plan`, `record-finding`, `token-benchmark` | `.claude/skills/` |
| Avoid unnecessary multi-agent orchestration | Default is a single session; subagents only when the playbook's size thresholds say so | `docs/MODEL_PLAYBOOK.md`, `take-issue` skill |
| Track input, cached input, output, reasoning tokens | `scripts/ai/token_report.py` reads Claude Code transcripts (input, cache write, cache read, output; reasoning is billed inside output and the API does not split it). Optional team metrics via Claude Code OpenTelemetry | |
| Benchmark against a baseline | 5 representative tasks, baseline vs optimized, 2 runs each, medians | `benchmarks/` |
| Measure success, regressions, retrieval accuracy, savings | Columns in `benchmarks/results.csv`; decision rule in `benchmarks/README.md` | |

## Everyday rules (short version, also in AGENTS.md)

1. One issue per session; fresh session for the next issue.
2. Orient with `docs/ARCHITECTURE.md`, then symbols. Never open a folder file by file.
3. Read `docs/LESSONS.md` for the area before investigating.
4. Read ranges, not whole files, unless most of the file matters.
5. Run commands through `run_quiet.sh` when output may exceed ~200 lines.
6. Affected tests first; full suite once at the end.
7. Record verified findings; update the feature map when features move.
8. No subagents for work smaller than its brief.
9. Caveman full in chat; no pasted files.

## Retrieval MCP evaluation (Dec 2026)

| Option | Type | Cost / setup | Languages we need | Verdict |
|---|---|---|---|---|
| **Serena** (`serena-agent` 2.1.0, oraios) | LSP symbol index + symbolic edits | Free, local, no API keys; `uv` install; GPL-3.0 (dev tool, not shipped) | Go, GDScript, Python, Terraform, Markdown, YAML, JSON, Bash | **Use now** |
| Claude Context (Zilliz) | Semantic (embeddings + Milvus/Zilliz), Merkle-tree incremental reindex | Needs embedding provider (OpenAI/Voyage/Gemini key or local Ollama) and a vector DB | Any (text chunks) | Later, only if benchmarks justify |
| claude-context-local / CocoIndex code / other local embedding MCPs | Semantic, local | Local embedding model + index; more moving parts | Any | Candidate for the semantic pilot |
| Custom MCP | — | Build + maintain | — | Not justified; `repo_map.py` covers the gap |

### When to add semantic search

Run a pilot only when **one** of these is true, then apply the decision rule in `benchmarks/README.md`:

- Code passes ~100k lines, or
- benchmark retrieval accuracy drops below 80%, or
- "find by meaning" questions (no known names) become a regular part of tasks.

Preferred pilot: a local embedding model (Ollama) with a local index, so no code leaves the machine. A cloud embedding API needs Nimish's approval (it sends code to a third party).

## Setup (each engineer, once, about 10 minutes)

Prerequisites: `uv` ([docs.astral.sh/uv](https://docs.astral.sh/uv/)), Go toolchain (`gopls`) once Go code exists, and for GDScript the Godot editor open on `client/` (Serena talks to Godot's built-in language server).

```bash
uv tool install -p 3.13 serena-agent==2.1.0   # pinned; update on purpose
serena init                                    # one-time global config
cd Sunscorched
serena project index                           # builds the index using .serena/project.yml
```

Open the repo in Claude Code. It reads `.mcp.json` and asks once to enable the `serena` server; approve it. Check with `/mcp`. If startup times out, add `export MCP_TIMEOUT=60000` to your shell profile. Install Serena with `uv` only, not from an MCP marketplace (Serena's own advice).

Other tools: Cursor/Codex use the same command with their context name (`serena start-mcp-server --context=codex --project-from-cwd`, etc.; see Serena's client docs).

Without Serena (cloud sessions, other tools): `python3 scripts/ai/repo_map.py map|find|deps|rdeps|stats`. It needs nothing but Python 3 and caches in `.cache/ai-index.json`.

### Keeping indexes fresh

- Serena reads files live through language servers; edits show up right away. Run `serena project index` after big pulls, branch switches or dependency upgrades (incremental).
- `repo_map.py` rehashes files on every call and re-parses only changed ones (≈30 ms on the current repo).
- Both caches are local and git-ignored. `.serena/project.yml` is shared and committed.

### Token tracking for the team (optional)

Per person, no setup: `python3 scripts/ai/token_report.py` (or `/cost` inside Claude Code). Team-wide: Claude Code can export OpenTelemetry metrics (`CLAUDE_CODE_ENABLE_TELEMETRY=1` plus an OTLP endpoint) including token usage by type. If we move to a Claude Team plan, the admin console also shows usage per seat.

## Security notes (R-tools)

Serena runs locally with your permissions and can edit files; keep Claude Code's edit prompts on until you trust it. Its dashboard binds to localhost only. Pin versions. No code leaves the machine with the current setup.
