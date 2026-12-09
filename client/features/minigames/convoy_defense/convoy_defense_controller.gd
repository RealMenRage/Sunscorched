extends Node2D
## Canyon Convoy Defense — playable local stub (Phase 2).
## Tap empty mounts to place turrets, drag to rotate, survive waves.
## Cache node refs in _ready. No allocations or get_node in process loops.

const ConvoyBalanceLoader := preload("res://features/minigames/convoy_defense/balance_loader.gd")

signal session_ended(success: bool, score: int)

@export var duration_sec: float = 90.0
@export var turret_mount_max: int = 4

var _elapsed: float = 0.0
var _running: bool = false
var _ended: bool = false
var _score: int = 0
var _convoy_hp: int = 100
var _convoy_hp_max: int = 100
var _crawl_speed: float = 18.0
var _label: Label
var _score_label: Label
var _hint_label: Label
var _hp_bar: ProgressBar
var _convoy: Node2D
var _camera: Camera2D
var _swarm: Node
var _battery: Node
var _last_label_sec: int = -1
var _pointer_down: bool = false
var _did_drag: bool = false
var _press_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	_label = get_node_or_null("HUD/StatusLabel") as Label
	_score_label = get_node_or_null("HUD/ScoreLabel") as Label
	_hint_label = get_node_or_null("HUD/HintLabel") as Label
	_hp_bar = get_node_or_null("HUD/HPBar") as ProgressBar
	_convoy = get_node_or_null("Convoy") as Node2D
	_camera = get_node_or_null("Camera2D") as Camera2D
	_swarm = get_node_or_null("AttackerSwarm")
	_battery = get_node_or_null("Convoy/TurretBattery")
	_boot_from_balance()
	_wire_signals()
	_start_session()


func _process(delta: float) -> void:
	if not _running:
		return
	_elapsed += delta
	if _convoy != null:
		_convoy.position.y -= _crawl_speed * delta
		if _swarm != null and _swarm.has_method("set_convoy_position"):
			_swarm.set_convoy_position(_convoy.global_position)
		if _camera != null:
			_camera.position = _convoy.position
	var sec: int = int(_elapsed)
	if sec != _last_label_sec:
		_last_label_sec = sec
		_refresh_hud()
	if _elapsed >= duration_sec:
		_finish(true)


func _unhandled_input(event: InputEvent) -> void:
	if not _running:
		if event is InputEventKey and event.pressed and event.keycode == KEY_R:
			_restart()
		return

	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_on_press(_screen_to_world(touch.position))
		else:
			_on_release(_screen_to_world(touch.position))
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		_on_drag(_screen_to_world(drag.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse: InputEventMouseButton = event
		if mouse.pressed:
			_on_press(_screen_to_world(mouse.position))
		else:
			_on_release(_screen_to_world(mouse.position))
	elif event is InputEventMouseMotion and _pointer_down:
		var motion: InputEventMouseMotion = event
		_on_drag(_screen_to_world(motion.position))


func is_running() -> bool:
	return _running


func get_score() -> int:
	return _score


func get_convoy_hp() -> int:
	return _convoy_hp


func _boot_from_balance() -> void:
	var mode: Dictionary = ConvoyBalanceLoader.get_convoy_mode()
	if not mode.is_empty():
		duration_sec = float(mode.get("duration_sec", duration_sec))
		turret_mount_max = int(mode.get("turret_mount_max", turret_mount_max))
	var stub: Dictionary = ConvoyBalanceLoader.get_local_stub(mode)
	_convoy_hp_max = int(stub.get("convoy_hp", 100))
	_convoy_hp = _convoy_hp_max
	_crawl_speed = float(stub.get("crawl_speed", 18.0))
	var rim_x: float = float(stub.get("rim_x", 460.0))
	var hit_radius: float = float(stub.get("convoy_hit_radius", 52.0))
	var types: Array = mode.get("turret_types", ["harpoon", "arc_caster", "mortar", "flak"]) as Array
	if _swarm != null and _swarm.has_method("configure"):
		_swarm.configure(stub, rim_x, hit_radius)
	if _battery != null and _battery.has_method("configure"):
		_battery.configure(stub, turret_mount_max, types)
	if _hp_bar != null:
		_hp_bar.max_value = float(_convoy_hp_max)
		_hp_bar.value = float(_convoy_hp)


func _wire_signals() -> void:
	if _swarm != null:
		if _swarm.has_signal("convoy_hit"):
			_swarm.convoy_hit.connect(_on_convoy_hit)
		if _swarm.has_signal("waves_cleared"):
			_swarm.waves_cleared.connect(_on_waves_cleared)
	if _swarm != null and _swarm.has_signal("attacker_killed"):
		_swarm.attacker_killed.connect(_on_score_gained)
	if _battery != null and _swarm != null and _battery.has_method("bind_swarm"):
		_battery.bind_swarm(_swarm)


func _start_session() -> void:
	_elapsed = 0.0
	_score = 0
	_ended = false
	_running = true
	_last_label_sec = -1
	_convoy_hp = _convoy_hp_max
	_pointer_down = false
	_did_drag = false
	if _convoy != null:
		_convoy.position = Vector2(0.0, 120.0)
	if _swarm != null and _swarm.has_method("start_session"):
		if _convoy != null:
			_swarm.set_convoy_position(_convoy.global_position)
		_swarm.start_session(int(Time.get_ticks_msec()))
	if _battery != null and _battery.has_method("start_session"):
		_battery.start_session()
	if _hint_label != null:
		_hint_label.text = "Tap empty mounts to place · drag to rotate · R to restart"
	_refresh_hud()


func _restart() -> void:
	if _swarm != null and _swarm.has_method("stop_session"):
		_swarm.stop_session()
	if _battery != null and _battery.has_method("stop_session"):
		_battery.stop_session()
	_start_session()


func _on_press(world: Vector2) -> void:
	_pointer_down = true
	_did_drag = false
	_press_pos = world
	if _battery != null and _battery.has_method("begin_drag"):
		_battery.begin_drag(world)


func _on_drag(world: Vector2) -> void:
	if not _pointer_down:
		return
	if _press_pos.distance_to(world) > 12.0:
		_did_drag = true
	if _battery != null and _battery.has_method("update_drag"):
		_battery.update_drag(world)


func _on_release(world: Vector2) -> void:
	if not _pointer_down:
		return
	_pointer_down = false
	if _battery != null and _battery.has_method("end_drag"):
		_battery.end_drag()
	if not _did_drag and _battery != null and _battery.has_method("try_place_at"):
		_battery.try_place_at(world)
		_refresh_hud()


func _on_convoy_hit(damage: int) -> void:
	if not _running:
		return
	_convoy_hp = maxi(0, _convoy_hp - damage)
	if _hp_bar != null:
		_hp_bar.value = float(_convoy_hp)
	_refresh_hud()
	if _convoy_hp <= 0:
		_finish(false)


func _on_score_gained(points: int) -> void:
	_score += points
	_refresh_hud()


func _on_waves_cleared() -> void:
	if _running:
		_finish(true)


func _finish(success: bool) -> void:
	if _ended:
		return
	_ended = true
	_running = false
	if _swarm != null and _swarm.has_method("stop_session"):
		_swarm.stop_session()
	if _battery != null and _battery.has_method("stop_session"):
		_battery.stop_session()
	session_ended.emit(success, _score)
	_refresh_hud()
	if _hint_label != null:
		_hint_label.text = ("WIN — score %d — press R to restart" if success else "LOSE — score %d — press R to restart") % _score


func _screen_to_world(screen: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen


func _refresh_hud() -> void:
	if _hp_bar != null:
		_hp_bar.value = float(_convoy_hp)
	if _score_label != null:
		_score_label.text = "Score %d" % _score
	if _label == null:
		return
	var placed: int = 0
	var mounts: int = turret_mount_max
	if _battery != null:
		if _battery.has_method("placed_count"):
			placed = int(_battery.placed_count())
		if _battery.has_method("mount_max"):
			mounts = int(_battery.mount_max())
	if _ended:
		var outcome: String = "WIN" if _convoy_hp > 0 else "LOSE"
		_label.text = "Convoy Defense — %s — score %d" % [outcome, _score]
		return
	var remain: int = maxi(0, int(ceil(duration_sec - _elapsed)))
	_label.text = "Canyon Convoy — mounts %d/%d — HP %d — %ds" % [placed, mounts, _convoy_hp, remain]
