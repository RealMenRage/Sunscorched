#!/usr/bin/env bash
# Smoke Nakama HTTP: device auth → rpc_health + rpc_get_cell_for_state + rpc_bootstrap_guest.
# Requires local compose up and modules/sunscorch.so loaded.
#
# Two HTTP styles work locally:
#   1) Session Bearer + ?unwrap=true with a raw JSON payload body (this script).
#   2) ?http_key=defaulthttpkey with a JSON-encoded *string* body (see backend/README.md).
set -euo pipefail

BASE="${NAKAMA_HTTP:-http://127.0.0.1:7350}"
SERVER_KEY="${NAKAMA_SERVER_KEY:-defaultkey}"
DEVICE_ID="${SMOKE_DEVICE_ID:-sunscorch-smoke-device-1}"

auth_hdr="$(printf '%s:' "$SERVER_KEY" | base64 | tr -d '\n')"

echo "authenticate device at ${BASE} …"
auth_json="$(curl -sS -f -X POST \
  "${BASE}/v2/account/authenticate/device?create=true" \
  -H "Authorization: Basic ${auth_hdr}" \
  -H 'Content-Type: application/json' \
  -d "{\"id\":\"${DEVICE_ID}\"}")"

token="$(printf '%s' "$auth_json" | python3 -c 'import json,sys; print(json.load(sys.stdin)["token"])')"
echo "session ok"

rpc() {
  local id="$1"
  local payload="$2"
  curl -sS -f -X POST \
    "${BASE}/v2/rpc/${id}?unwrap=true" \
    -H "Authorization: Bearer ${token}" \
    -H 'Content-Type: application/json' \
    -d "${payload}"
}

echo "rpc_health …"
health="$(rpc rpc_health '{}')"
printf '%s\n' "$health"
printf '%s' "$health" | python3 -c 'import json,sys; r=json.load(sys.stdin); assert r.get("ok") is True, r; assert r.get("cell_id")=="c01", r; print("rpc_health: OK")'

echo "rpc_get_cell_for_state …"
cell="$(rpc rpc_get_cell_for_state '{"state_id":1}')"
printf '%s\n' "$cell"
printf '%s' "$cell" | python3 -c 'import json,sys; r=json.load(sys.stdin); assert r.get("cell_id")=="c01", r; print("rpc_get_cell_for_state: OK")'

echo "rpc_bootstrap_guest …"
guest="$(rpc rpc_bootstrap_guest '{"device_attest":"smoke-attest-001","age_ok":true}')"
printf '%s\n' "$guest"
printf '%s' "$guest" | python3 -c 'import json,sys; r=json.load(sys.stdin); assert r.get("stub") is True, r; assert r.get("needs_link") is True, r; s=r.get("session") or {}; assert str(s.get("token","")).startswith("stub-access:"), r; assert r.get("account_id") and r.get("public_uid"), r; print("rpc_bootstrap_guest: OK")'

echo "smoke: OK"
