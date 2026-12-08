#!/usr/bin/env python3
"""Lightweight, incremental code symbol index for AI sessions (standard library only).

Gives any session (with or without Serena) a cheap way to orient before opening files:
  repo_map.py map [PATH]       compact file -> symbols listing (default: whole repo)
  repo_map.py find NAME        where a symbol is defined (substring, case-insensitive)
  repo_map.py deps PATH        what a file depends on (imports, preloads, module sources, links)
  repo_map.py rdeps PATH       what depends on a file (reverse dependencies)
  repo_map.py stats            index size and languages
Options: --limit N (default 80 output lines), --rebuild.

The index is cached in .cache/ai-index.json and updated incrementally: only files whose
content hash changed are re-parsed. Keyword search: use `rg` (ripgrep) directly.
Semantic retrieval is deliberately not built in; see docs/TOKEN_EFFICIENCY.md for the trigger.
"""
import hashlib
import json
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE = ROOT / ".cache" / "ai-index.json"
VERSION = 1

SYMBOLS = {
    ".go": [r"^func\s+(?:\([^)]*\)\s*)?(\w+)", r"^type\s+(\w+)"],
    ".gd": [r"^class_name\s+(\w+)", r"^(?:static\s+)?func\s+(\w+)", r"^signal\s+(\w+)", r"^const\s+(\w+)", r"^class\s+(\w+)"],
    ".py": [r"^(?:async\s+)?def\s+(\w+)", r"^class\s+(\w+)", r"^    (?:async\s+)?def\s+(\w+)"],
    ".tf": [r'^(?:resource|data)\s+"(\w+)"\s+"(\w+)"', r'^(?:module|variable|output)\s+"(\w+)"'],
    ".sql": [r"(?i)^create\s+(?:table|index|view|function)\s+(?:if\s+not\s+exists\s+)?([\w.]+)"],
    ".md": [r"^(#{1,3})\s+(.+)"],
    ".js": [r"^export\s+(?:async\s+)?function\s+(\w+)", r"^(?:async\s+)?function\s+(\w+)", r"^export\s+const\s+(\w+)"],
    ".mjs": [r"^export\s+(?:async\s+)?function\s+(\w+)", r"^(?:async\s+)?function\s+(\w+)"],
}
SYMBOLS[".ts"] = SYMBOLS[".js"]

DEPS = {
    ".go": [r'^\s*(?:import\s+)?(?:\w+\s+)?"([\w./-]+)"'],
    ".gd": [r'(?:preload|load)\("res://([^"]+)"\)', r'^extends\s+"res://([^"]+)"'],
    ".py": [r"^(?:from\s+([\w.]+)\s+import|import\s+([\w.]+))"],
    ".tf": [r'^\s*source\s*=\s*"(\.[^"]+)"'],
    ".md": [r"\]\(((?!https?:|#|mailto:)[^)#\s]+)"],
    ".js": [r'(?:import|from)\s+["\'](\.[^"\']+)["\']'],
}
DEPS[".ts"] = DEPS[".mjs"] = DEPS[".js"]


def tracked_files():
    try:
        out = subprocess.run(["git", "-C", str(ROOT), "ls-files"], capture_output=True, text=True, check=True).stdout
        files = out.splitlines()
    except (OSError, subprocess.CalledProcessError):
        files = [str(p.relative_to(ROOT)) for p in ROOT.rglob("*") if p.is_file() and ".git" not in p.parts]
    return [f for f in files if pathlib.Path(f).suffix in SYMBOLS or pathlib.Path(f).suffix in DEPS]


def parse(rel, text):
    ext = pathlib.Path(rel).suffix
    syms, deps = [], []
    in_go_import = False
    for n, line in enumerate(text.splitlines(), 1):
        for pat in SYMBOLS.get(ext, []):
            m = re.match(pat, line)
            if m:
                if ext == ".md":
                    syms.append([n, m.group(1) + " " + m.group(2).strip()[:70]])
                elif ext == ".tf" and m.lastindex == 2:
                    syms.append([n, f"{m.group(1)}.{m.group(2)}"])
                else:
                    syms.append([n, m.group(1)])
                break
        if ext == ".go":
            if line.startswith("import ("):
                in_go_import = True
                continue
            if in_go_import and line.startswith(")"):
                in_go_import = False
            if not (in_go_import or line.startswith("import ")):
                continue
        for pat in DEPS.get(ext, []):
            for m in re.finditer(pat, line):
                dep = next((g for g in m.groups() if g), None)
                if dep:
                    deps.append(resolve(rel, ext, dep))
    return syms, sorted(set(deps))


def resolve(rel, ext, dep):
    if ext == ".gd":
        return "client/" + dep
    if ext in (".tf", ".md", ".js", ".ts", ".mjs") and dep.startswith("."):
        p = (ROOT / rel).parent / dep
        try:
            return str(p.resolve().relative_to(ROOT))
        except ValueError:
            return dep
    return dep


def load_index(rebuild=False):
    idx = {"version": VERSION, "files": {}}
    if CACHE.exists() and not rebuild:
        try:
            idx = json.loads(CACHE.read_text())
            if idx.get("version") != VERSION:
                idx = {"version": VERSION, "files": {}}
        except (OSError, ValueError):
            pass
    files = tracked_files()
    changed = 0
    live = set(files)
    for rel in files:
        p = ROOT / rel
        try:
            data = p.read_bytes()
        except OSError:
            continue
        h = hashlib.sha1(data).hexdigest()
        if idx["files"].get(rel, {}).get("h") == h:
            continue
        syms, deps = parse(rel, data.decode("utf-8", "replace"))
        idx["files"][rel] = {"h": h, "s": syms, "d": deps}
        changed += 1
    for gone in set(idx["files"]) - live:
        del idx["files"][gone]
        changed += 1
    if changed:
        CACHE.parent.mkdir(exist_ok=True)
        CACHE.write_text(json.dumps(idx, separators=(",", ":")))
    return idx


def emit(lines, limit):
    for line in lines[:limit]:
        print(line)
    if len(lines) > limit:
        print(f"... {len(lines) - limit} more lines (narrow the path or raise --limit)")


def main(argv):
    limit = 80
    if "--limit" in argv:
        i = argv.index("--limit")
        limit = int(argv[i + 1])
        del argv[i:i + 2]
    rebuild = "--rebuild" in argv
    argv = [a for a in argv if a != "--rebuild"]
    cmd = argv[0] if argv else "map"
    arg = argv[1] if len(argv) > 1 else ""
    idx = load_index(rebuild)["files"]
    out = []
    if cmd == "map":
        for rel in sorted(idx):
            if rel.startswith(arg):
                names = [s[1] for s in idx[rel]["s"]]
                out.append(f"{rel}: " + (", ".join(names[:12]) + (" …" if len(names) > 12 else "")))
    elif cmd == "find":
        q = arg.lower()
        for rel in sorted(idx):
            for n, name in idx[rel]["s"]:
                if q in name.lower():
                    out.append(f"{rel}:{n}: {name}")
    elif cmd == "deps":
        out = [f"{arg} -> {d}" for d in idx.get(arg, {}).get("d", [])]
    elif cmd == "rdeps":
        out = [f"{rel} -> {arg}" for rel in sorted(idx) if arg in idx[rel]["d"]]
    elif cmd == "stats":
        by = {}
        for rel, v in idx.items():
            ext = pathlib.Path(rel).suffix
            by[ext] = by.get(ext, 0) + 1
        out = [f"files indexed: {len(idx)}", "by type: " + ", ".join(f"{k} {v}" for k, v in sorted(by.items())),
               f"symbols: {sum(len(v['s']) for v in idx.values())}"]
    else:
        print(__doc__)
        return 2
    emit(out or ["(no results)"], limit)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
