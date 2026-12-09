extends Node2D
## Dust-Glider Supply Run local playable stub.
## Hold to climb thermals; dodge arch hazards; scoop water canisters.
## Cache refs in _ready. No get_node / heap alloc in process hot path.
## Balance keys from backend/config/balance/minigames.json (glider_run).

signal session_ended(success: bool)

const BALANCE_REL_PATH: String = "backend/config/balance/minigames.json"
const HAZARD_POOL: int = 8
const WATER_POOL: int = 6
const HAZARD_INTERVAL_SEC: float = 1.65
const WATER_INTERVAL_SEC: float = 2.1
const CRASH_ALTITUDE: float = -6.5
const HIT_RADIUS_GLIDER: float = 28.0
const HIT_RADIUS_HAZARD: float = 40.0
const HIT_RADIUS_WATER: float = 26.0
const SCROLL_BASE: float = 180.0

@export var duration_sec: float = 100.0
@export var thermal_climb_rate: float = 4.5
@export var fall_rate: float = 3.0
@export var scroll_speed: float = SCROLL_BASE

var _elapsed: float = 0.0
var _altitude: float = 0.0
var _distance: float = 0.0
var _water: int = 0
var _climbing: bool = false
var _running: bool = false
var _won: bool = false
var _hazard_timer: float = 0.0
var _water_timer: float = 0.0
var _last_hud_sec: int = -1
var _hud_dirty: bool = true

var _label: Label
var _glider: ColorRect
var _cached_y: float = 0.0
var _glider_x: float = -160.0

var _hazard_root: Node2D
var _water_root: Node2D
var _hazard_nodes: Array[ColorRect] = []
var _hazard_live: PackedByteArray = PackedByteArray()
var _hazard_x: PackedFloat32Array = PackedFloat32Array()
var _hazard_y: PackedFloat32Array = PackedFloat32Array()
var _water_nodes: Array[ColorRect] = []
var _water_live: PackedByteArray = PackedByteArray()
var _water_x: PackedFloat32Array = PackedFloat32Array()
var _water_y: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	_label = get_node_or_null("HUD/StatusLabel") as Label
	_glider = get_node_or_null("Glider") as ColorRect
	_hazard_root = get_node_or_null("HazardPool") as Node2D
	_water_root = get_node_or_null("WaterPool") as Node2D
	if _glider != null:
		_cached_y = _glider.position.y
		_glider_x = _glider.position.x + (_glider.size.x * 0.5)
	_apply_balance_file()
	_init_pools()
	_reset_session()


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

	_hazard_timer += delta
	_water_timer += delta
	_tick_spawns()
	_scroll_and_collide(delta)
	_maybe_refresh_hud()
	_check_end()


func _unhandled_input(event: InputEvent) -> void:
	if not _running:
		if event.is_action_pressed("ui_accept") or (
			event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		):
			_reset_session()
		return
	if event is InputEventScreenTouch:
		_climbing = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_climbing = event.pressed


func _apply_balance_file() -> void:
	var abs_path: String = _resolve_balance_path()
	if abs_path.is_empty():
		return
	var file: FileAccess = FileAccess.open(abs_path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var modes: Variant = (parsed as Dictionary).get("modes", {})
	if typeof(modes) != TYPE_DICTIONARY:
		return
	var mode: Variant = (modes as Dictionary).get("glider_run", {})
	if typeof(mode) != TYPE_DICTIONARY:
		return
	var cfg: Dictionary = mode as Dictionary
	if cfg.has("duration_sec"):
		duration_sec = float(cfg["duration_sec"])
	if cfg.has("thermal_climb_rate"):
		thermal_climb_rate = float(cfg["thermal_climb_rate"])


func _resolve_balance_path() -> String:
	var here: String = ProjectSettings.globalize_path("res://")
	var candidate: String = here.path_join("..").path_join(BALANCE_REL_PATH).simplify_path()
	if FileAccess.file_exists(candidate):
		return candidate
	var alt: String = here.path_join("../..").path_join(BALANCE_REL_PATH).simplify_path()
	if FileAccess.file_exists(alt):
		return alt
	return ""


func _init_pools() -> void:
	_hazard_nodes.clear()
	_hazard_live.resize(HAZARD_POOL)
	_hazard_x.resize(HAZARD_POOL)
	_hazard_y.resize(HAZARD_POOL)
	_water_nodes.clear()
	_water_live.resize(WATER_POOL)
	_water_x.resize(WATER_POOL)
	_water_y.resize(WATER_POOL)

	if _hazard_root == null or _water_root == null:
		return

	for i in HAZARD_POOL:
		var rect := ColorRect.new()
		rect.size = Vector2(56.0, 120.0)
		rect.color = Color(0.45, 0.22, 0.14, 1.0)
		rect.visible = false
		_hazard_root.add_child(rect)
		_hazard_nodes.append(rect)
		_hazard_live[i] = 0
		_hazard_x[i] = 0.0
		_hazard_y[i] = 0.0

	for i in WATER_POOL:
		var drop := ColorRect.new()
		drop.size = Vector2(28.0, 28.0)
		drop.color = Color(0.35, 0.65, 0.85, 1.0)
		drop.visible = false
		_water_root.add_child(drop)
		_water_nodes.append(drop)
		_water_live[i] = 0
		_water_x[i] = 0.0
		_water_y[i] = 0.0


func _reset_session() -> void:
	_elapsed = 0.0
	_altitude = 0.0
	_distance = 0.0
	_water = 0
	_climbing = false
	_won = false
	_running = true
	_hazard_timer = 0.4
	_water_timer = 0.9
	_last_hud_sec = -1
	_hud_dirty = true
	for i in HAZARD_POOL:
		_hazard_live[i] = 0
		if i < _hazard_nodes.size():
			_hazard_nodes[i].visible = false
	for i in WATER_POOL:
		_water_live[i] = 0
		if i < _water_nodes.size():
			_water_nodes[i].visible = false
	_refresh_label()


func _tick_spawns() -> void:
	if _hazard_timer >= HAZARD_INTERVAL_SEC:
		_hazard_timer = 0.0
		_spawn_hazard()
	if _water_timer >= WATER_INTERVAL_SEC:
		_water_timer = 0.0
		_spawn_water()


func _spawn_hazard() -> void:
	for i in HAZARD_POOL:
		if _hazard_live[i] == 0:
			_hazard_live[i] = 1
			_hazard_x[i] = 520.0
			# Map altitude band (-8..12) into screen y around glider base.
			_hazard_y[i] = _cached_y - (randf_range(-6.0, 8.0) * 12.0)
			var node: ColorRect = _hazard_nodes[i]
			node.position = Vector2(_hazard_x[i] - 28.0, _hazard_y[i] - 60.0)
			node.visible = true
			return


func _spawn_water() -> void:
	for i in WATER_POOL:
		if _water_live[i] == 0:
			_water_live[i] = 1
			_water_x[i] = 520.0
			_water_y[i] = _cached_y - (randf_range(-4.0, 9.0) * 12.0)
			var node: ColorRect = _water_nodes[i]
			node.position = Vector2(_water_x[i] - 14.0, _water_y[i] - 14.0)
			node.visible = true
			return


func _scroll_and_collide(delta: float) -> void:
	var step: float = scroll_speed * delta
	var gy: float = _cached_y - _altitude * 12.0

	for i in HAZARD_POOL:
		if _hazard_live[i] == 0:
			continue
		_hazard_x[i] -= step
		var node: ColorRect = _hazard_nodes[i]
		node.position.x = _hazard_x[i] - 28.0
		if _hazard_x[i] < -600.0:
			_hazard_live[i] = 0
			node.visible = false
			continue
		if absf(_hazard_x[i] - _glider_x) < HIT_RADIUS_HAZARD + HIT_RADIUS_GLIDER:
			if absf(_hazard_y[i] - gy) < 70.0:
				_end_session(false)
				return

	for i in WATER_POOL:
		if _water_live[i] == 0:
			continue
		_water_x[i] -= step
		var drop: ColorRect = _water_nodes[i]
		drop.position.x = _water_x[i] - 14.0
		if _water_x[i] < -600.0:
			_water_live[i] = 0
			drop.visible = false
			continue
		if absf(_water_x[i] - _glider_x) < HIT_RADIUS_WATER + HIT_RADIUS_GLIDER:
			if absf(_water_y[i] - gy) < 36.0:
				_water_live[i] = 0
				drop.visible = false
				_water += 1
				_hud_dirty = true


func _check_end() -> void:
	if _altitude <= CRASH_ALTITUDE:
		_end_session(false)
		return
	if _elapsed >= duration_sec:
		_end_session(_water > 0)


func _end_session(success: bool) -> void:
	if not _running:
		return
	_running = false
	_climbing = false
	_won = success
	_hud_dirty = true
	_refresh_label()
	session_ended.emit(success)


func _maybe_refresh_hud() -> void:
	var sec: int = int(_elapsed)
	if _hud_dirty or sec != _last_hud_sec:
		_last_hud_sec = sec
		_hud_dirty = false
		_refresh_label()


func _refresh_label() -> void:
	if _label == null:
		return
	var remain: int = maxi(0, int(ceil(duration_sec - _elapsed)))
	if not _running:
		if _won:
			_label.text = "Glider Run — clear! water %d · %dm — tap retry" % [_water, int(_distance)]
		else:
			_label.text = "Glider Run — downed · water %d · %dm — tap retry" % [_water, int(_distance)]
		return
	_label.text = "Hold thermal — alt %.1f — water %d — %dm — %ds" % [
		_altitude,
		_water,
		int(_distance),
		remain,
	]


func get_distance() -> float:
	return _distance


func get_water() -> int:
	return _water


func is_running() -> bool:
	return _running
