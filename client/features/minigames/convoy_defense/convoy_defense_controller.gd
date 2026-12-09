extends Node2D
## Canyon Convoy Defense stub: top-down turret placement session.
## Placeholder gameplay only — real waves/turrets land with Phase 5 arcade work.
## Cache refs in _ready. No allocations or get_node in process loops.

signal session_ended(success: bool)

@export var duration_sec: float = 90.0
@export var turret_mount_max: int = 4

var _elapsed: float = 0.0
var _running: bool = false
var _label: Label
var _mount_count: int = 0


func _ready() -> void:
	_label = get_node_or_null("HUD/StatusLabel") as Label
	_running = true
	_elapsed = 0.0
	_mount_count = 0
	_refresh_label()


func _process(delta: float) -> void:
	if not _running:
		return
	_elapsed += delta
	if int(_elapsed) != int(_elapsed - delta):
		_refresh_label()
	if _elapsed >= duration_sec:
		_running = false
		session_ended.emit(true)
		_refresh_label()


func _unhandled_input(event: InputEvent) -> void:
	if not _running:
		return
	if event is InputEventScreenTouch and event.pressed:
		_try_place_mount()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_try_place_mount()


func _try_place_mount() -> void:
	if _mount_count >= turret_mount_max:
		return
	_mount_count += 1
	_refresh_label()


func _refresh_label() -> void:
	if _label == null:
		return
	var remain: int = maxi(0, int(ceil(duration_sec - _elapsed)))
	if not _running:
		_label.text = "Convoy Defense — complete (stub)"
		return
	_label.text = "Convoy Defense stub — mounts %d/%d — %ds" % [_mount_count, turret_mount_max, remain]


func is_running() -> bool:
	return _running
