extends Node
## Thin client facade over nakama-godot (addon not vendored yet).
## Sends intents only; never trusts client-supplied reward or timer amounts.

signal session_changed(connected: bool)

enum ConnectionState {
	DISCONNECTED,
	CONNECTING,
	CONNECTED,
	ERROR,
}

var state: ConnectionState = ConnectionState.DISCONNECTED
var host: String = "127.0.0.1"
var port: int = 7350
var server_key: String = "defaultkey" # local/dev default; production key from env / remote config name only
var _session_token: String = ""


func _ready() -> void:
	pass


## Begin session. Real socket work lands when nakama-godot is pinned in VERSIONS.md.
func connect_session(device_id: String) -> void:
	if device_id.is_empty():
		push_error("NakamaClient: device_id required")
		state = ConnectionState.ERROR
		session_changed.emit(false)
		return
	state = ConnectionState.CONNECTING
	# Stub: mark connected so boot / FTUE can proceed offline in Phase 2.
	_session_token = "stub-%s" % device_id
	state = ConnectionState.CONNECTED
	session_changed.emit(true)


func disconnect_session() -> void:
	_session_token = ""
	state = ConnectionState.DISCONNECTED
	session_changed.emit(false)


func is_connected_session() -> bool:
	return state == ConnectionState.CONNECTED


## RPC wrapper. Payload must be intent-shaped; server computes results.
func rpc_call(rpc_id: String, payload: Dictionary = {}) -> Dictionary:
	if not is_connected_session():
		return {"ok": false, "error": "not_connected"}
	if rpc_id.is_empty():
		return {"ok": false, "error": "missing_rpc_id"}
	# Stub response until the addon + backend modules exist.
	return {"ok": true, "rpc_id": rpc_id, "echo": payload}
