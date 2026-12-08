# Token Benchmarks

Measures whether our token-saving setup works, and whether new retrieval infrastructure is worth adding. Method lives here; tasks in `tasks.json`; raw rows in `results.csv`. Skill: `.claude/skills/token-benchmark`.

## Metrics

| Metric | How |
|---|---|
| Tokens: input, cache write, cache read, output | `python3 scripts/ai/token_report.py --session <id> --csv` (reasoning tokens are inside output; the API does not split them) |
| Cache hit % | cache_read / all input |
| Task success | Done-criteria met, checks pass (yes/no) |
| Regressions | Affected tests + full suite after the task (count of new failures) |
| Retrieval accuracy | expected files found / expected files; and files opened (lower is better for the same success) |

## Protocol

1. Same model and effort for both variants. Fresh session per task. Same prompt text.
2. `baseline`: Serena off, no repo_map, prompt only (CLAUDE.md still loads; it is part of the repo).
3. `optimized`: Serena on, repo_map, ARCHITECTURE/LESSONS available.
4. Run each task 2x per variant; use medians.
5. Re-run the full benchmark at each phase gate, and before adding any new retrieval tool (semantic search, custom MCP).

## Decision rule

Add more retrieval infrastructure (embeddings, vector DB, a custom MCP) only when a pilot on the same tasks shows **both**: at least 25% fewer median total tokens (or retrieval accuracy rising from below 80% to above it), and no drop in success or rise in regressions. Otherwise keep the current setup.

## Results

No runs yet. First baseline: start of Phase 2b, when real code exists (docs-only tasks T1-T5 can run now as a reference).
