#!/usr/bin/env python3
"""Validate backend/config/balance/*.json against schemas in schema/.

Non-example files must have a matching <name>.schema.json.
*.example.json files are skipped unless a matching schema exists, then validated.
Requires the jsonschema package (pip install jsonschema).
Usage: python3 scripts/validate_balance.py
"""
from __future__ import annotations

import json
import pathlib
import sys
from importlib.metadata import PackageNotFoundError, version as pkg_version

ROOT = pathlib.Path(__file__).resolve().parent.parent
BALANCE_DIR = ROOT / "backend" / "config" / "balance"
SCHEMA_DIR = BALANCE_DIR / "schema"


def schema_stem_for(path: pathlib.Path) -> str:
    name = path.name
    if name.endswith(".example.json"):
        return name[: -len(".example.json")]
    return path.stem


def load_json(path: pathlib.Path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        raise SystemExit(f"{path.relative_to(ROOT)}: invalid JSON: {exc}") from exc


def main() -> int:
    try:
        import jsonschema
        from jsonschema import Draft202012Validator
    except ImportError:
        print("jsonschema is required. Install with: pip install jsonschema", file=sys.stderr)
        return 2

    if not BALANCE_DIR.is_dir():
        print(f"missing balance dir: {BALANCE_DIR.relative_to(ROOT)}", file=sys.stderr)
        return 1

    files = sorted(BALANCE_DIR.glob("*.json"))
    if not files:
        print("no balance JSON files found.")
        return 1

    errors = 0
    checked = 0
    skipped = 0

    for path in files:
        stem = schema_stem_for(path)
        schema_path = SCHEMA_DIR / f"{stem}.schema.json"
        is_example = path.name.endswith(".example.json")

        if not schema_path.exists():
            if is_example:
                print(f"skip {path.relative_to(ROOT)} (no schema)")
                skipped += 1
                continue
            print(f"{path.relative_to(ROOT)}: missing schema {schema_path.relative_to(ROOT)}")
            errors += 1
            continue

        data = load_json(path)
        schema = load_json(schema_path)
        validator = Draft202012Validator(schema)
        file_errors = sorted(validator.iter_errors(data), key=lambda e: list(e.path))
        if file_errors:
            errors += 1
            print(f"{path.relative_to(ROOT)}: FAIL against {schema_path.relative_to(ROOT)}")
            for err in file_errors:
                loc = ".".join(str(p) for p in err.path) or "(root)"
                print(f"  {loc}: {err.message}")
        else:
            checked += 1
            print(f"ok {path.relative_to(ROOT)}")

    print(
        f"\nBalance schema check: {checked} ok, {skipped} skipped, {errors} failed."
    )
    if errors:
        return 1
    try:
        print(f"jsonschema {pkg_version('jsonschema')}")
    except PackageNotFoundError:
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
