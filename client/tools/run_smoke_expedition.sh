#!/usr/bin/env bash
# Headless Expedition Run smoke for the local vertical slice.
# Usage (from repo root or anywhere):
#   ./client/tools/run_smoke_expedition.sh
#   GODOT_BIN=/path/to/godot ./client/tools/run_smoke_expedition.sh
#   ./client/tools/run_smoke_expedition.sh /tmp/smoke.log
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLIENT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
REPO_ROOT="$(cd "${CLIENT_DIR}/.." && pwd)"
LOG_PATH="${1:-}"

resolve_godot() {
  if [[ -n "${GODOT_BIN:-}" && -x "${GODOT_BIN}" ]]; then
    printf '%s\n' "${GODOT_BIN}"
    return 0
  fi
  if command -v godot4 >/dev/null 2>&1; then
    command -v godot4
    return 0
  fi
  if command -v godot >/dev/null 2>&1; then
    command -v godot
    return 0
  fi
  local cand
  for cand in \
    "${HOME}/.local/bin/godot" \
    /usr/local/bin/godot \
    /opt/godot/godot; do
    if [[ -x "${cand}" ]]; then
      printf '%s\n' "${cand}"
      return 0
    fi
  done
  return 1
}

if ! GODOT="$(resolve_godot)"; then
  echo "error: Godot 4.6 binary not found. Set GODOT_BIN or install godot on PATH." >&2
  echo "  pin: client/.godot-version ($(cat "${CLIENT_DIR}/.godot-version" 2>/dev/null || echo 4.6.stable))" >&2
  exit 127
fi

VERSION_OUT="$("${GODOT}" --version 2>/dev/null || true)"
echo "smoke wrapper: godot=${GODOT} version=${VERSION_OUT}"
echo "smoke wrapper: client=${CLIENT_DIR}"

# First-time import is quiet-ish; keep going even if import prints warnings.
if [[ ! -d "${CLIENT_DIR}/.godot" ]]; then
  echo "smoke wrapper: importing project once…"
  "${GODOT}" --headless --path "${CLIENT_DIR}" --import >/dev/null 2>&1 || true
fi

set +e
if [[ -n "${LOG_PATH}" ]]; then
  mkdir -p "$(dirname "${LOG_PATH}")"
  "${GODOT}" --headless --path "${CLIENT_DIR}" --script res://tools/smoke_expedition.gd 2>&1 | tee "${LOG_PATH}"
  STATUS=${PIPESTATUS[0]}
else
  "${GODOT}" --headless --path "${CLIENT_DIR}" --script res://tools/smoke_expedition.gd
  STATUS=$?
fi
set -e

if [[ "${STATUS}" -eq 0 ]]; then
  echo "smoke wrapper: OK (cwd was ${REPO_ROOT})"
else
  echo "smoke wrapper: FAILED exit=${STATUS}" >&2
fi
exit "${STATUS}"
