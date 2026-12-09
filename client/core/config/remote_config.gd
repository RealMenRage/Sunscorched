extends Node
## Client-side remote config cache. Values come from the server; local defaults only for boot.
## Never store secrets here. Balance numbers stay in backend/config/balance on the server.

signal config_updated()

var _values: Dictionary = {}
var _defaults: Dictionary = {
	"expedition_fixed_hz": 60,
	"telemetry_enabled": true,
	"nakama_host": "127.0.0.1",
	"nakama_port": 7350,
	"nakama_scheme": "http",
}


func _ready() -> void:
	_values = _defaults.duplicate()


func get_value(key: String, fallback: Variant = null) -> Variant:
	if _values.has(key):
		return _values[key]
	if _defaults.has(key):
		return _defaults[key]
	return fallback


func get_int(key: String, fallback: int = 0) -> int:
	var v: Variant = get_value(key, fallback)
	return int(v)


func get_bool(key: String, fallback: bool = false) -> bool:
	var v: Variant = get_value(key, fallback)
	return bool(v)


func get_string(key: String, fallback: String = "") -> String:
	var v: Variant = get_value(key, fallback)
	return str(v)


## Apply a server payload. Call from net layer after auth, not from _process.
func apply_payload(payload: Dictionary) -> void:
	for key: Variant in payload.keys():
		_values[str(key)] = payload[key]
	config_updated.emit()


func reset_to_defaults() -> void:
	_values = _defaults.duplicate()
	config_updated.emit()
