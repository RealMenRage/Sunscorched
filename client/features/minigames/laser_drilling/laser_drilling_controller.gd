extends Node2D
## Deep-Core Laser Drilling local playable stub.
## Hold to dig (heat rises), release to vent. Green strata windows bank bonus depth.
## Overheat forfeits unbanked haul. Numbers from minigames.json when present.
## Cache refs in _ready. No get_node in process.

signal session_ended(success: bool)
signal cashed_out(depth: int)

const BALANCE_REL_PATH: String = "backend/config/balance/minigames.json"
const WINDOW_POOL: int = 4
const WINDOW_INTERVAL_SEC: float = 3.2
const WINDOW_LIFE_SEC: float = 1.35
const WINDOW_HIT_SLACK: float = 0.12
const DIG_DEPTH_PER_SEC: float = 0.55
const BANK_BONUS: float = 1.25

@export var duration_sec: float = 75.0
@export var heat_rise_per_sec: float = 0.12
@export var vent_cool_per_sec: float = 0.35

var _elapsed: float = 0.0
var _heat: float = 0.0
var _depth_unbanked: float = 0.0
var _depth_banked: float = 0.0
var _gems_stub: int = 0
var _drilling: bool = false
var _running: bool = false
var _overheated: bool = false
var _window_timer: float = 0.0
var _last_hud_tick: int = -1
var _hud_dirty: bool = true

var _label: Label
var _heat_bar: ProgressBar
var _core: ColorRect
var _window_root: Node2D
var _window_nodes: Array[ColorRect] = []
var _window_live: PackedByteArray = PackedByteArray()
var _window_age: PackedFloat32Array = PackedFloat32Array()
var _window_y: PackedFloat32Array = PackedFloat32Array()
var _gem_tiers: Array = []


func _ready() -> void:
	_label = get_node_or_null("HUD/StatusLabel") as Label
	_heat_bar = get_node_or_null("HUD/HeatBar") as ProgressBar
	_core = get_node_or_null("CoreGlow") as ColorRect
	_window_root = get_node_or_null("WindowPool") as Node2D
	if _heat_bar != null:
		_heat_bar.max_value = 1.0
		_heat_bar.value = 0.0
	_apply_balance_file()
	_init_windows()
	_reset_session()


func _process(delta: float) -> void:
	if not _running:
		return
	_elapsed += delta
	if _drilling:
		_heat = clampf(_heat + heat_rise_per_sec * delta, 0.0, 1.0)
		_depth_unbanked += DIG_DEPTH_PER_SEC * delta
	else:
		_heat = clampf(_heat - vent_cool_per_sec * delta, 0.0, 1.0)
	if _heat_bar != null:
		_heat_bar.value = _heat
	if _core != null:
		var pulse: float = 1.0 + _heat * 0.35
		_core.scale = Vector2(pulse, pulse)

	_window_timer += delta
	_tick_windows(delta)
	_maybe_refresh_hud()

	if _heat >= 1.0:
		_overheated = true
		_depth_unbanked = 0.0
		_end_session(false)
		return
	if _elapsed >= duration_sec:
		_bank_unbanked()
		_end_session(true)


func _unhandled_input(event: InputEvent) -> void:
	if not _running:
		if event.is_action_pressed("ui_accept") or (
			event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		):
			_reset_session()
		return
	if event is InputEventScreenTouch:
		_set_drilling(event.pressed)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_set_drilling(event.pressed)


func _set_drilling(pressed: bool) -> void:
	if pressed and not _drilling:
		_try_hit_window()
	elif not pressed and _drilling:
		_bank_unbanked()
	_drilling = pressed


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
	var mode: Variant = (modes as Dictionary).get("laser_drilling", {})
	if typeof(mode) != TYPE_DICTIONARY:
		return
	var cfg: Dictionary = mode as Dictionary
	if cfg.has("duration_sec"):
		duration_sec = float(cfg["duration_sec"])
	if cfg.has("heat_rise_per_sec"):
		heat_rise_per_sec = float(cfg["heat_rise_per_sec"])
	if cfg.has("vent_cool_per_sec"):
		vent_cool_per_sec = float(cfg["vent_cool_per_sec"])
	if cfg.has("gem_payout_by_depth") and typeof(cfg["gem_payout_by_depth"]) == TYPE_ARRAY:
		_gem_tiers = cfg["gem_payout_by_depth"] as Array


func _resolve_balance_path() -> String:
	var res_root: String = ProjectSettings.globalize_path("res://").rstrip("/")
	var repo_root: String = res_root.get_base_dir()
	var candidate: String = repo_root.path_join(BALANCE_REL_PATH)
	if FileAccess.file_exists(candidate):
		return candidate
	var alt: String = res_root.path_join(BALANCE_REL_PATH)
	if FileAccess.file_exists(alt):
		return alt
	return ""


func _init_windows() -> void:
	_window_nodes.clear()
	_window_live.resize(WINDOW_POOL)
	_window_age.resize(WINDOW_POOL)
	_window_y.resize(WINDOW_POOL)
	if _window_root == null:
		return
	for i in WINDOW_POOL:
		var rect := ColorRect.new()
		rect.size = Vector2(160.0, 28.0)
		rect.color = Color(0.35, 0.85, 0.45, 0.85)
		rect.visible = false
		_window_root.add_child(rect)
		_window_nodes.append(rect)
		_window_live[i] = 0
		_window_age[i] = 0.0
		_window_y[i] = 0.0


func _reset_session() -> void:
	_elapsed = 0.0
	_heat = 0.0
	_depth_unbanked = 0.0
	_depth_banked = 0.0
	_gems_stub = 0
	_drilling = false
	_overheated = false
	_running = true
	_window_timer = 1.0
	_last_hud_tick = -1
	_hud_dirty = true
	for i in WINDOW_POOL:
		_window_live[i] = 0
		if i < _window_nodes.size():
			_window_nodes[i].visible = false
	if _heat_bar != null:
		_heat_bar.value = 0.0
	_refresh_label()


func _tick_windows(delta: float) -> void:
	if _window_timer >= WINDOW_INTERVAL_SEC:
		_window_timer = 0.0
		_spawn_window()
	for i in WINDOW_POOL:
		if _window_live[i] == 0:
			continue
		_window_age[i] += delta
		if _window_age[i] >= WINDOW_LIFE_SEC:
			_window_live[i] = 0
			_window_nodes[i].visible = false


func _spawn_window() -> void:
	for i in WINDOW_POOL:
		if _window_live[i] == 0:
			_window_live[i] = 1
			_window_age[i] = 0.0
			_window_y[i] = randf_range(-220.0, 260.0)
			var node: ColorRect = _window_nodes[i]
			node.position = Vector2(-80.0, _window_y[i])
			node.visible = true
			return


func _try_hit_window() -> void:
	for i in WINDOW_POOL:
		if _window_live[i] == 0:
			continue
		# "Hit" if window is in its mid life band while starting a dig burst.
		var mid: float = WINDOW_LIFE_SEC * 0.5
		if absf(_window_age[i] - mid) <= WINDOW_HIT_SLACK + 0.25:
			_depth_unbanked += BANK_BONUS
			_window_live[i] = 0
			_window_nodes[i].visible = false
			_hud_dirty = true
			return


func _bank_unbanked() -> void:
	if _depth_unbanked <= 0.0:
		return
	_depth_banked += _depth_unbanked
	_depth_unbanked = 0.0
	_gems_stub = _gems_for_depth(int(_depth_banked))
	_hud_dirty = true


func _gems_for_depth(depth: int) -> int:
	var best: int = 0
	for entry: Variant in _gem_tiers:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = entry as Dictionary
		var need: int = int(row.get("depth", 0))
		var gems: int = int(row.get("gems", 0))
		if depth >= need and gems >= best:
			best = gems
	return best


func _end_session(success: bool) -> void:
	if not _running:
		return
	_running = false
	_drilling = false
	_hud_dirty = true
	_refresh_label()
	if success:
		cashed_out.emit(int(_depth_banked))
	session_ended.emit(success)


func _maybe_refresh_hud() -> void:
	var tick: int = int(_elapsed * 4.0)
	if _hud_dirty or tick != _last_hud_tick:
		_last_hud_tick = tick
		_hud_dirty = false
		_refresh_label()


func _refresh_label() -> void:
	if _label == null:
		return
	var remain: int = maxi(0, int(ceil(duration_sec - _elapsed)))
	if not _running:
		if _overheated:
			_label.text = "Overheat — banked depth %d · gems stub %d — tap retry" % [
				int(_depth_banked),
				_gems_stub,
			]
		else:
			_label.text = "Cashed depth %d · gems stub %d — tap retry" % [
				int(_depth_banked),
				_gems_stub,
			]
		return
	_label.text = "Hold dig / release bank — depth %.1f (+%.1f) — heat %.0f%% — %ds" % [
		_depth_banked,
		_depth_unbanked,
		_heat * 100.0,
		remain,
	]


func get_depth() -> int:
	return int(_depth_banked)


func is_running() -> bool:
	return _running
