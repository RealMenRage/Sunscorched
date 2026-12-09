extends Node
## Lightweight event / breadcrumb sink. Flushes to Sentry or a studio endpoint later.
## Hot paths may call track() with pre-built StringNames; do not allocate string templates in _process.

signal event_tracked(event_name: StringName, props: Dictionary)

var _enabled: bool = true
var _buffer: Array[Dictionary] = []
var _buffer_cap: int = 128


func _ready() -> void:
	pass


func set_enabled(enabled: bool) -> void:
	_enabled = enabled


## Record a named event. Prefer StringName literals from call sites.
## Avoid building Dictionary literals every frame; reuse or call from non-process code.
func track(event_name: StringName, props: Dictionary = {}) -> void:
	if not _enabled:
		return
	if _buffer.size() >= _buffer_cap:
		_buffer.pop_front()
	var entry: Dictionary = {
		"name": event_name,
		"props": props,
		"t_ms": Time.get_ticks_msec(),
	}
	_buffer.append(entry)
	event_tracked.emit(event_name, props)


func breadcrumb(message: String) -> void:
	track(&"breadcrumb", {"msg": message})


func flush() -> void:
	# Stub: drop buffer. Real transport arrives with crash / analytics wiring.
	_buffer.clear()


func pending_count() -> int:
	return _buffer.size()
