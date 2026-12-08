#!/usr/bin/env python3
"""Pick and run only the tests affected by the current change, before any full regression run.

  affected_tests.py            list affected test commands (changed vs origin/main + uncommitted)
  affected_tests.py --run      run them (quiet: full logs in .cache/logs)
  affected_tests.py --full     print the full suite (run it before merge, or when > 1/5 of areas changed)
  affected_tests.py --base REF compare against REF instead of origin/main

Rules live in scripts/ai/test_map.json. "{feature}" in a command is replaced by the
folder name right after the matched prefix (e.g. backend/services/giftcode/x.go -> giftcode).
"""
import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]


def changed_files(base):
    files = set()
    for args in (["diff", "--name-only", f"{base}...HEAD"], ["diff", "--name-only", "HEAD"], ["ls-files", "--others", "--exclude-standard"]):
        r = subprocess.run(["git", "-C", str(ROOT)] + args, capture_output=True, text=True)
        if r.returncode == 0:
            files.update(f for f in r.stdout.splitlines() if f)
    return sorted(files)


def affected(files, rules):
    cmds = []
    for f in files:
        for rule in rules:
            p = rule["prefix"]
            if f.startswith(p):
                rest = f[len(p):].split("/")
                feature = rest[0] if len(rest) > 1 else ""
                for c in rule["run"]:
                    if "{feature}" in c and not feature:
                        continue
                    c = c.replace("{feature}", feature)
                    if c not in cmds:
                        cmds.append(c)
    return cmds


def main(argv):
    cfg = json.loads((ROOT / "scripts/ai/test_map.json").read_text())
    if "--full" in argv:
        print("\n".join(cfg["full_suite"]))
        return 0
    base = argv[argv.index("--base") + 1] if "--base" in argv else "origin/main"
    files = changed_files(base)
    cmds = affected(files, cfg["rules"])
    print(f"changed files: {len(files)}; affected test commands: {len(cmds)}")
    for c in cmds:
        print("  " + c)
    if "--run" not in argv:
        return 0
    failed = 0
    for c in cmds:
        r = subprocess.run(["bash", str(ROOT / "scripts/ai/run_quiet.sh"), "bash", "-c", c], cwd=ROOT)
        failed += r.returncode != 0
    print(f"affected tests: {len(cmds) - failed} passed, {failed} failed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
