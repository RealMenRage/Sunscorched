#!/usr/bin/env python3
"""Token usage report from Claude Code session transcripts (standard library only).

Claude Code writes one JSONL transcript per session under ~/.claude/projects/<project>/.
Assistant entries carry API usage: input_tokens, cache_creation_input_tokens,
cache_read_input_tokens, output_tokens. Reasoning (extended thinking) tokens are billed
inside output_tokens and are not reported separately by the API.

  token_report.py                      sessions for this repo, newest first
  token_report.py --session ID         one session
  token_report.py --since 2026-12-01   sessions started on/after a date
  token_report.py --csv                CSV for benchmarks/results.csv
  token_report.py --dir PATH           read transcripts from another folder

For team-wide tracking, Claude Code can also export OpenTelemetry metrics
(CLAUDE_CODE_ENABLE_TELEMETRY=1; metric claude_code.token.usage by type). See docs/TOKEN_EFFICIENCY.md.
"""
import json
import pathlib
import sys

FIELDS = ["input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens", "output_tokens"]


def project_dir():
    key = str(pathlib.Path(__file__).resolve().parents[2]).replace("/", "-").replace(".", "-")
    return pathlib.Path.home() / ".claude" / "projects" / key


def summarize(path):
    tot = dict.fromkeys(FIELDS, 0)
    turns, first, models, seen = 0, None, set(), set()
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            try:
                e = json.loads(line)
            except ValueError:
                continue
            first = first or e.get("timestamp")
            msg = e.get("message") if isinstance(e.get("message"), dict) else None
            if e.get("type") != "assistant" or not msg or "usage" not in msg:
                continue
            mid = msg.get("id")
            if mid and mid in seen:  # streamed chunks of one response repeat the same usage
                continue
            seen.add(mid)
            turns += 1
            models.add(msg.get("model", "?"))
            for f in FIELDS:
                tot[f] += int(msg["usage"].get(f) or 0)
    total_in = tot["input_tokens"] + tot["cache_creation_input_tokens"] + tot["cache_read_input_tokens"]
    return {
        "session": path.stem, "started": (first or "")[:19], "turns": turns, "models": ",".join(sorted(models)),
        "input": tot["input_tokens"], "cache_write": tot["cache_creation_input_tokens"],
        "cache_read": tot["cache_read_input_tokens"], "output": tot["output_tokens"],
        "cache_hit_pct": round(100 * tot["cache_read_input_tokens"] / total_in, 1) if total_in else 0.0,
    }


def main(argv):
    d = pathlib.Path(argv[argv.index("--dir") + 1]) if "--dir" in argv else project_dir()
    files = sorted(d.glob("*.jsonl"), key=lambda p: p.stat().st_mtime, reverse=True) if d.exists() else []
    if "--session" in argv:
        sid = argv[argv.index("--session") + 1]
        files = [f for f in files if f.stem.startswith(sid)]
    rows = [summarize(f) for f in files]
    if "--since" in argv:
        since = argv[argv.index("--since") + 1]
        rows = [r for r in rows if r["started"] >= since]
    rows = [r for r in rows if r["turns"]]
    if not rows:
        print(f"no sessions with usage found in {d}")
        return 0
    cols = ["session", "started", "turns", "input", "cache_write", "cache_read", "output", "cache_hit_pct", "models"]
    if "--csv" in argv:
        print(",".join(cols))
        for r in rows:
            print(",".join(str(r[c]) for c in cols))
        return 0
    print(f"{'session':10} {'started':19} {'turns':>5} {'input':>9} {'cache_w':>9} {'cache_r':>10} {'output':>8} {'hit%':>5}")
    for r in rows[:30]:
        print(f"{r['session'][:10]:10} {r['started']:19} {r['turns']:>5} {r['input']:>9} {r['cache_write']:>9} {r['cache_read']:>10} {r['output']:>8} {r['cache_hit_pct']:>5}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
