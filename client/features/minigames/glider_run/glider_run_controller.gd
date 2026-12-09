extends Node2D
## Dust-Glider Supply Run stub: hold-to-climb thermal glide placeholder.
## Real arches, nets, and water pickups land with Phase 5 arcade work.

signal session_ended(success: bool)

@export var duration_sec: float = 100.0
@export var thermal_climb_rate: float = 4.5
@export var fall_rate: float = 3.0
@export var scroll_speed: float = 180.0

var _elapsed: float = 0.0
var _altitude: float = 0.0
var _distance: float = 0.0
var _climbing: bool = false
var _running: bool = false
var _label: Label
var _glider: ColorRect
var _cached_y: float = 0.0


func _ready() -> void:
	_label = get_node_or_null("HUD/StatusLabel") as Label
	_glider = get_node_or_null("Glider") as ColorRect
	if _glider != null:
		_cached_y = _glider.position.y
	_running = true
	_elapsed = 0.0
	_altitude = 0.0
	_distance = 0.0
	_refresh_label()


func _process(delta: float) -> void:
	if not _running:
		return
	_elapsed += delta
	_distance += scroll_speed * delta
	if _climbing:
		_altitude += thermal_climb_rate * delta
	else:
		_altitude -= fall_rate * delta
	_altitude = clampf(_altitude, -8.0, 12.0)
	if _glider != null:
		_glider.position.y = _cached_y - _altitude * 12.0
	if int(_elapsed) != int(_elapsed - delta):
		_refresh_label()
	if _elapsed >= duration_sec:
		_running = false
		session_ended.emit(true)
		_refresh_label()


func _unhandled_input(event: InputEvent) -> void:
	if not _running:
		return
	if event is InputEventScreenTouch:
		_climbing = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_climbing = event.pressed


func _refresh_label() -> void:
	if _label == null:
		return
	if not _running:
		_label.text = "Glider Run — distance %dm (stub)" % int(_distance)
		return
	_label.text = "Glider stub — alt %.1f — %dm — hold thermal" % [_altitude, int(_distance)]


func get_distance() -> float:
	return _distance
