#!/usr/bin/env python3
"""Fail if any banned franchise term appears in shipped content.

Scans client/, backend/, website/, community/ (text files only). Planning docs in docs/
are exempt so they can record renames. Standard library only.
Usage: python3 scripts/check_banned_terms.py [paths...]
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DEFAULT_DIRS = ["client", "backend", "website", "community"]
TEXT_EXT = {".gd", ".tscn", ".tres", ".go", ".ts", ".js", ".mjs", ".json", ".yaml", ".yml",
            ".md", ".txt", ".html", ".css", ".sql", ".csv", ".po", ".pot", ".cfg", ".toml", ".py"}
SKIP_DIRS = {".git", "node_modules", ".godot", "vendor", "dist"}


def load_terms():
    terms = []
    for line in (ROOT / "scripts" / "banned_terms.txt").read_text(encoding="utf-8").splitlines():
        line = line.strip().lower()
        if line and not line.startswith("#"):
            terms.append(line)
    return terms


def build_pattern(terms):
    parts = []
    for t in terms:
        words = [re.escape(w) for w in re.split(r"[\s\-_]+", t)]
        parts.append(r"[\s\-_]*".join(words))
    return re.compile(r"(?<![a-z0-9])(" + "|".join(parts) + r")(?![a-z0-9])", re.IGNORECASE)


def iter_files(paths):
    for p in paths:
        p = (ROOT / p) if not pathlib.Path(p).is_absolute() else pathlib.Path(p)
        if p.is_file():
            yield p
        elif p.is_dir():
            for f in p.rglob("*"):
                if f.is_file() and f.suffix.lower() in TEXT_EXT and not (SKIP_DIRS & set(f.parts)):
                    yield f


def main(argv):
    pattern = build_pattern(load_terms())
    hits = 0
    for f in iter_files(argv or DEFAULT_DIRS):
        try:
            text = f.read_text(encoding="utf-8")
        except (UnicodeDecodeError, OSError):
            continue
        for n, line in enumerate(text.splitlines(), 1):
            for m in pattern.finditer(line):
                hits += 1
                print(f"{f.relative_to(ROOT)}:{n}: banned term '{m.group(0)}'")
    if hits:
        print(f"\n{hits} banned term(s) found. See docs/gdd/01-world-and-ip.md.")
        return 1
    print("Banned-terms check passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
