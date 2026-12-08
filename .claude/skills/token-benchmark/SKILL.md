---
name: token-benchmark
description: Run the token-efficiency benchmark (baseline vs optimized) on representative tasks and record results. Use when asked to benchmark tokens, or before adding new retrieval infrastructure.
---

1. Follow `benchmarks/README.md`. Tasks are in `benchmarks/tasks.json`.
2. Each run is a fresh Claude Code session on a throwaway branch, one task per session.
3. Variant `baseline`: Serena disabled (`/mcp` → disable), no repo_map, no ARCHITECTURE/LESSONS hints in the prompt. Variant `optimized`: everything on.
4. After each session: `python3 scripts/ai/token_report.py --session <id> --csv`, then append a row to `benchmarks/results.csv` with success, regressions, retrieval accuracy (expected files found / opened).
5. Summarize median tokens per variant and the % change in `benchmarks/README.md` "Results". Recommend new infrastructure only if the numbers justify it.
