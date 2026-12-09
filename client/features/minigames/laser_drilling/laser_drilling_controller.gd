extends Node2D
## Deep-Core Laser Drilling stub: hold-to-drill heat / depth placeholder.
## Real strata windows and cave-ins land later. Numbers from minigames.json on server.

signal session_ended(success: bool)
signal cashed_out(depth: int)

@export var duration_sec: float = 75.0
@export var heat_rise_per_sec: float = 0.12
@export var vent_cool_per_sec: float = 0.35

var _elapsed: float = 0.0
var _heat: float = 0.0
var _depth: float = 0.0
var _drilling: bool = false
var _running: bool = false
var _label: Label
var _heat_bar: ProgressBar


func _ready() -> void:
	_label = get_node_or_null("HUD/StatusLabel") as Label
	_heat_bar = get_node_or_null("HUD/HeatBar") as ProgressBar
	if _heat_bar != null:
		_heat_bar.max_value = 1.0
		_heat_bar.value = 0.0
	_running = true
	_elapsed = 0.0
	_heat = 0.0
	_depth = 0.0
	_refresh_label()


func _process(delta: float) -> void:
	if not _running:
		return
	_elapsed += delta
	if _drilling:
		_heat = clampf(_heat + heat_rise_per_sec * delta, 0.0, 1.0)
		_depth += delta * 0.4
	else:
		_heat = clampf(_heat - vent_cool_per_sec * delta, 0.0, 1.0)
	if _heat_bar != null:
		_heat_bar.value = _heat
	if int(_elapsed * 4.0) != int((_elapsed - delta) * 4.0):
		_refresh_label()
	if _heat >= 1.0:
		_running = false
		session_ended.emit(false)
		_refresh_label()
		return
	if _elapsed >= duration_sec:
		_running = false
		cashed_out.emit(int(_depth))
		session_ended.emit(true)
		_refresh_label()


func _unhandled_input(event: InputEvent) -> void:
	if not _running:
		return
	if event is InputEventScreenTouch:
		_drilling = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drilling = event.pressed


func _refresh_label() -> void:
	if _label == null:
		return
	if not _running:
		if _heat >= 1.0:
			_label.text = "Laser Drilling — overheat (stub)"
		else:
			_label.text = "Laser Drilling — cashed depth %d (stub)" % int(_depth)
		return
	_label.text = "Drill stub — depth %.1f — heat %.0f%% — hold to dig" % [_depth, _heat * 100.0]


func get_depth() -> int:
	return int(_depth)
