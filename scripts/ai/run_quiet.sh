#!/usr/bin/env bash
# Run a command, keep the full log on disk, print only what an AI session needs:
# exit code, error/failure lines (max 40), and the last 20 lines.
# Usage: scripts/ai/run_quiet.sh <command> [args...]
set -u
mkdir -p .cache/logs
log=".cache/logs/$(date +%Y%m%d-%H%M%S)-$(basename "$1").log"
"$@" >"$log" 2>&1
code=$?
lines=$(wc -l <"$log")
echo "exit=$code lines=$lines log=$log"
if [ "$code" -ne 0 ]; then
  grep -nEi '(^|[^a-z])(error|fail(ed|ure)?|panic|fatal|exception|traceback|undefined)([^a-z]|$)' "$log" \
    | grep -viE 'warn(ing)?:' | head -40
fi
echo "--- last 20 lines ---"
tail -n 20 "$log"
exit "$code"
