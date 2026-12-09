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
var _drill_btn: Button
var _hint: Label
var _status_scroll: ScrollContainer


func _ready() -> void:
	_label = get_node_or_null("HUD/Root/StatusScroll/StatusLabel") as Label
	_heat_bar = get_node_or_null("HUD/Root/HeatBar") as ProgressBar
	_drill_btn = get_node_or_null("HUD/Root/DrillButton") as Button
	_hint = get_node_or_null("HUD/Root/ThumbHint") as Label
	_status_scroll = get_node_or_null("HUD/Root/StatusScroll") as ScrollContainer
	TouchChrome.apply_button(_drill_btn)
	TouchChrome.apply_readout_label(_label)
	TouchChrome.apply_hint_label(_hint)
	TouchChrome.configure_scroll(_status_scroll)
	if _heat_bar != null:
		_heat_bar.max_value = 1.0
		_heat_bar.value = 0.0
		_heat_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _drill_btn != null:
		_drill_btn.button_down.connect(_on_drill_down)
		_drill_btn.button_up.connect(_on_drill_up)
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
	if TouchChrome.is_primary_press(event):
		_drilling = true
	elif TouchChrome.is_primary_release(event):
		_drilling = false


func _on_drill_down() -> void:
	if _running:
		_drilling = true


func _on_drill_up() -> void:
	_drilling = false


func _refresh_label() -> void:
	if _label == null:
		return
	if not _running:
		if _drill_btn != null:
			_drill_btn.disabled = true
		if _heat >= 1.0:
			_label.text = "Laser Drilling — overheat (stub)"
		else:
			_label.text = "Laser Drilling — cashed depth %d (stub)" % int(_depth)
		return
	_label.text = "Drill stub — depth %.1f — heat %.0f%% — hold to dig" % [_depth, _heat * 100.0]


func get_depth() -> int:
	return int(_depth)
