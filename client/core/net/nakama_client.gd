extends Node
## Thin client facade for Nakama session + RPC.
## Default transport talks Nakama REST (device auth + /v2/rpc) so local docker works
## without vendoring nakama-godot. When the addon is pinned (see VERSIONS.md), swap
## transport to "addon". Client sends intents only; never trusts reward/timer amounts.

signal session_changed(connected: bool)
signal rpc_finished(rpc_id: String, result: Dictionary)

enum ConnectionState {
	DISCONNECTED,
	CONNECTING,
	CONNECTED,
	ERROR,
}

## "http_rest" = Godot HTTPRequest against Nakama HTTP API (Phase 2 stub).
## "stub" = offline fake session (boot/FTUE without docker).
## "addon" = reserved for pinned nakama-godot once checksummed in VERSIONS.md.
var transport: String = "http_rest"
## If live HTTP auth fails, fall back to a local stub session so boot can proceed.
var offline_fallback: bool = true

var state: ConnectionState = ConnectionState.DISCONNECTED
var host: String = "127.0.0.1"
var port: int = 7350
var scheme: String = "http"
var server_key: String = "defaultkey" # local/dev default; production key from Secrets Manager name only
var request_timeout_sec: float = 5.0
var _session_token: String = ""
var _user_id: String = ""
var _device_id: String = ""
var _using_offline_stub: bool = false
var _http: HTTPRequest
var _http_busy: bool = false


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.name = "NakamaHttp"
	_http.timeout = request_timeout_sec
	add_child(_http)


func configure(p_host: String, p_port: int, p_scheme: String = "http", p_server_key: String = "") -> void:
	host = p_host
	port = p_port
	scheme = p_scheme
	if not p_server_key.is_empty():
		server_key = p_server_key
	_http.timeout = request_timeout_sec


func base_url() -> String:
	return "%s://%s:%d" % [scheme, host, port]


func session_token() -> String:
	return _session_token


func user_id() -> String:
	return _user_id


func is_offline_stub() -> bool:
	return _using_offline_stub


## Begin session (awaitable). Prefer this from boot / tools.
func connect_session(device_id: String) -> Dictionary:
	if device_id.is_empty():
		push_error("NakamaClient: device_id required")
		state = ConnectionState.ERROR
		_clear_session()
		session_changed.emit(false)
		return {"ok": false, "error": "missing_device_id"}

	_device_id = device_id
	state = ConnectionState.CONNECTING
	_using_offline_stub = false

	match transport:
		"stub":
			return _connect_stub(device_id)
		"addon":
			return await _connect_addon(device_id)
		_:
			var live: Dictionary = await _connect_http(device_id)
			if live.get("ok", false):
				return live
			if offline_fallback:
				push_warning(
					"NakamaClient: live auth failed (%s); offline stub session" % str(live.get("error", "unknown"))
				)
				return _connect_stub(device_id)
			state = ConnectionState.ERROR
			_clear_session()
			session_changed.emit(false)
			return live


func disconnect_session() -> void:
	_clear_session()
	state = ConnectionState.DISCONNECTED
	_using_offline_stub = false
	session_changed.emit(false)


func is_connected_session() -> bool:
	return state == ConnectionState.CONNECTED


## Guest bootstrap intent (docs/plans/auth.md rpc_bootstrap_guest).
## Client sends device attestation placeholder + age gate only; server returns session shape.
## Phase 2 stub: tokens are opaque stubs, never real secrets.
func bootstrap_guest(device_attest: String, age_ok: bool = true) -> Dictionary:
	if device_attest.is_empty():
		var missing: Dictionary = {"ok": false, "error": "missing_device_attest", "rpc_id": "rpc_bootstrap_guest"}
		rpc_finished.emit("rpc_bootstrap_guest", missing)
		return missing
	return await rpc_call("rpc_bootstrap_guest", {
		"device_attest": device_attest,
		"age_ok": age_ok,
	})


## RPC wrapper (awaitable). Payload must be intent-shaped; server computes results.
func rpc_call(rpc_id: String, payload: Dictionary = {}) -> Dictionary:
	if not is_connected_session():
		var err: Dictionary = {"ok": false, "error": "not_connected", "rpc_id": rpc_id}
		rpc_finished.emit(rpc_id, err)
		return err
	if rpc_id.is_empty():
		var missing: Dictionary = {"ok": false, "error": "missing_rpc_id"}
		rpc_finished.emit(rpc_id, missing)
		return missing

	var result: Dictionary
	if _using_offline_stub or transport == "stub":
		result = _rpc_stub(rpc_id, payload)
	elif transport == "addon":
		result = await _rpc_addon(rpc_id, payload)
	else:
		result = await _rpc_http(rpc_id, payload)

	rpc_finished.emit(rpc_id, result)
	return result


func _rpc_stub(rpc_id: String, payload: Dictionary) -> Dictionary:
	# Offline intent echo. Guest bootstrap returns the auth.md session shape with stub tokens.
	if rpc_id == "rpc_bootstrap_guest":
		if not bool(payload.get("age_ok", false)):
			return {"ok": false, "error": "age_ok must be true", "rpc_id": rpc_id, "stub": true}
		var attest: String = str(payload.get("device_attest", ""))
		if attest.is_empty():
			return {"ok": false, "error": "device_attest required", "rpc_id": rpc_id, "stub": true}
		var session: Dictionary = {
			"token": "stub-access:offline",
			"refresh_token": "stub-refresh:offline",
			"expires_at": 0,
			"refresh_expires_at": 0,
		}
		return {
			"ok": true,
			"rpc_id": rpc_id,
			"stub": true,
			"account_id": "00000000-0000-4000-8000-offline0001",
			"public_uid": "guest_offline",
			"needs_link": true,
			"session": session,
			"payload": {
				"session": session,
				"account_id": "00000000-0000-4000-8000-offline0001",
				"public_uid": "guest_offline",
				"needs_link": true,
				"stub": true,
			},
		}
	return {"ok": true, "rpc_id": rpc_id, "echo": payload, "stub": true}


func _connect_stub(device_id: String) -> Dictionary:
	_session_token = "stub-%s" % device_id
	_user_id = "stub-user"
	_using_offline_stub = true
	state = ConnectionState.CONNECTED
	session_changed.emit(true)
	return {
		"ok": true,
		"stub": true,
		"token": _session_token,
		"user_id": _user_id,
	}


func _connect_http(device_id: String) -> Dictionary:
	var url: String = "%s/v2/account/authenticate/device?create=true" % base_url()
	var body: String = JSON.stringify({"id": device_id})
	var headers: PackedStringArray = PackedStringArray([
		"Authorization: Basic %s" % _basic_auth(server_key),
		"Content-Type: application/json",
	])
	var resp: Dictionary = await _request_json(url, headers, HTTPClient.METHOD_POST, body)
	if not resp.get("ok", false):
		return resp

	var data: Variant = resp.get("data")
	if typeof(data) != TYPE_DICTIONARY:
		return {"ok": false, "error": "auth_bad_payload", "status": resp.get("status", 0)}

	var token: String = str(data.get("token", ""))
	if token.is_empty():
		return {"ok": false, "error": "auth_missing_token", "status": resp.get("status", 0)}

	_session_token = token
	_user_id = str(data.get("user_id", ""))
	if _user_id.is_empty():
		_user_id = _user_id_from_jwt(token)
	_using_offline_stub = false
	state = ConnectionState.CONNECTED
	session_changed.emit(true)
	return {
		"ok": true,
		"stub": false,
		"token": _session_token,
		"user_id": _user_id,
	}


func _rpc_http(rpc_id: String, payload: Dictionary) -> Dictionary:
	# Session Bearer + unwrap=true expects a raw JSON body (see docs/LESSONS.md).
	var url: String = "%s/v2/rpc/%s?unwrap=true" % [base_url(), rpc_id.uri_encode()]
	var body: String = JSON.stringify(payload)
	var headers: PackedStringArray = PackedStringArray([
		"Authorization: Bearer %s" % _session_token,
		"Content-Type: application/json",
	])
	var resp: Dictionary = await _request_json(url, headers, HTTPClient.METHOD_POST, body)
	if not resp.get("ok", false):
		resp["rpc_id"] = rpc_id
		return resp

	var data: Variant = resp.get("data")
	var out: Dictionary = {
		"ok": true,
		"rpc_id": rpc_id,
		"status": resp.get("status", 200),
		"payload": data,
	}
	if typeof(data) == TYPE_DICTIONARY:
		if data.has("cell_id"):
			out["cell_id"] = data["cell_id"]
		if data.has("version"):
			out["version"] = data["version"]
		if data.has("account_id"):
			out["account_id"] = data["account_id"]
		if data.has("public_uid"):
			out["public_uid"] = data["public_uid"]
		if data.has("needs_link"):
			out["needs_link"] = data["needs_link"]
		if data.has("session"):
			out["session"] = data["session"]
		if data.has("ok") and not bool(data["ok"]):
			out["ok"] = false
			out["error"] = str(data.get("error", "server_not_ok"))
	return out


func _connect_addon(device_id: String) -> Dictionary:
	# Addon not vendored yet. Refuse rather than silently stubbing when transport is explicit.
	push_error("NakamaClient: transport=addon but nakama-godot is not vendored (see client/VERSIONS.md)")
	state = ConnectionState.ERROR
	_clear_session()
	session_changed.emit(false)
	return {"ok": false, "error": "addon_not_vendored", "device_id": device_id}


func _rpc_addon(rpc_id: String, payload: Dictionary) -> Dictionary:
	return {"ok": false, "error": "addon_not_vendored", "rpc_id": rpc_id, "echo": payload}


func _request_json(
	url: String,
	headers: PackedStringArray,
	method: int,
	body: String = "",
) -> Dictionary:
	while _http_busy:
		await get_tree().process_frame
	_http_busy = true

	_http.timeout = request_timeout_sec
	var err: Error = _http.request(url, headers, method, body)
	if err != OK:
		_http_busy = false
		return {"ok": false, "error": "request_start_failed", "code": err}

	var completed: Array = await _http.request_completed
	_http_busy = false
	var result: int = int(completed[0])
	var status: int = int(completed[1])
	var raw: PackedByteArray = completed[3]

	if result != HTTPRequest.RESULT_SUCCESS:
		return {
			"ok": false,
			"error": "http_result_%d" % result,
			"status": status,
		}
	if status < 200 or status >= 300:
		return {
			"ok": false,
			"error": "http_status",
			"status": status,
			"body": raw.get_string_from_utf8(),
		}

	var text: String = raw.get_string_from_utf8()
	if text.is_empty():
		return {"ok": true, "status": status, "data": {}}

	var parsed: Variant = JSON.parse_string(text)
	if parsed == null:
		return {"ok": false, "error": "json_parse", "status": status, "body": text}
	return {"ok": true, "status": status, "data": parsed}


func _basic_auth(key: String) -> String:
	# Nakama server key as HTTP Basic username with empty password.
	return Marshalls.utf8_to_base64("%s:" % key)


func _user_id_from_jwt(token: String) -> String:
	# Nakama session JWT payload carries "uid". No signature verify here (dev facade only).
	var parts: PackedStringArray = token.split(".")
	if parts.size() < 2:
		return ""
	var payload_b64: String = parts[1]
	# JWT uses URL-safe base64 without padding.
	payload_b64 = payload_b64.replace("-", "+").replace("_", "/")
	while payload_b64.length() % 4 != 0:
		payload_b64 += "="
	var raw: PackedByteArray = Marshalls.base64_to_raw(payload_b64)
	var parsed: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return ""
	return str(parsed.get("uid", ""))


func _clear_session() -> void:
	_session_token = ""
	_user_id = ""
