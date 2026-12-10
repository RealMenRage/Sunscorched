extends CanvasLayer

const TouchChrome := preload("res://core/ui/touch_chrome.gd")
## Expedition Run HUD: squad count, time/distance, pause, end-of-run summary, boss HP.
## Touch chrome: large pause in thumb zone, readout labels ignore hits, end summary scrolls.

@export var director_path: NodePath

@onready var _squad_label: Label = $Root/TopBar/SquadLabel
@onready var _time_label: Label = $Root/TopBar/TimeLabel
@onready var _dist_label: Label = $Root/TopBar/DistLabel
@onready var _pause_btn: Button = $Root/PauseButton
@onready var _pause_dim: ColorRect = $Root/PauseDim
@onready var _end_panel: Control = $Root/EndPanel
@onready var _end_scroll: ScrollContainer = $Root/EndPanel/EndScroll
@onready var _end_label: Label = $Root/EndPanel/EndScroll/EndLabel
@onready var _boss_bar: ProgressBar = $Root/BossBar
@onready var _hint: Label = $Root/ThumbHint
@onready var _thumb_zone: ColorRect = $Root/ThumbZoneBand

var _director: Node
var _thumb_fade_started: bool = false


func _ready() -> void:
	_director = get_node_or_null(director_path)
	if _director == null:
		_director = get_parent()
	if _director != null:
		if _director.has_signal("hud_tick"):
			_director.connect("hud_tick", _on_hud_tick)
		if _director.has_signal("run_ended"):
			_director.connect("run_ended", _on_run_ended)
		if _director.has_signal("boss_hud"):
			_director.connect("boss_hud", _on_boss_hud)
	_apply_touch_chrome()
	_pause_btn.pressed.connect(_on_pause_pressed)
	_pause_dim.visible = false
	_end_panel.visible = false
	_boss_bar.visible = false
	_hint.visible = true
	if _thumb_zone != null:
		_thumb_zone.visible = true
		_thumb_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wire_thumb_fade()
	get_tree().create_timer(3.0).timeout.connect(_fade_hint_and_zone)


func _apply_touch_chrome() -> void:
	TouchChrome.apply_button(_pause_btn)
	TouchChrome.apply_readout_label(_squad_label)
	TouchChrome.apply_readout_label(_time_label)
	TouchChrome.apply_readout_label(_dist_label)
	TouchChrome.apply_hint_label(_hint)
	TouchChrome.configure_scroll(_end_scroll)
	if _end_label != null:
		_end_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_end_label.add_theme_font_size_override("font_size", TouchChrome.READOUT_FONT)


func _on_hud_tick(squad: int, time_left: float, distance: float, paused: bool) -> void:
	_squad_label.text = "Squad %d" % squad
	_time_label.text = "%ds" % int(ceil(time_left))
	_dist_label.text = "%dm" % int(distance)
	_pause_dim.visible = paused
	_pause_btn.text = "Resume" if paused else "Pause"


func _on_run_ended(stars: int, score: int, distance: float) -> void:
	_end_panel.visible = true
	_end_label.text = "Run complete\nStars %d/3\nScore %d\nDistance %dm\n\nThumb-zone pause stays reachable one-handed." % [stars, score, int(distance)]
	_pause_btn.disabled = true
	# Reset scroll so a prior run's offset does not stick (editor / re-entry).
	if _end_scroll != null:
		_end_scroll.scroll_vertical = 0


func _on_boss_hud(active: bool, hp_ratio: float) -> void:
	_boss_bar.visible = active
	_boss_bar.value = hp_ratio * 100.0


func _on_pause_pressed() -> void:
	if _director != null and _director.has_method("toggle_pause"):
		_director.call("toggle_pause")


func _wire_thumb_fade() -> void:
	var player: Node = null
	if _director != null:
		player = _director.get_node_or_null("PlayerRig")
	if player == null:
		return
	var drag: Node = player.get_node_or_null("OneHandDrag")
	if drag != null and drag.has_signal("drag_started"):
		drag.connect("drag_started", func(_x: float) -> void: _fade_hint_and_zone())


func _fade_hint_and_zone() -> void:
	if _thumb_fade_started:
		return
	_thumb_fade_started = true
	_hint.visible = false
	if _thumb_zone == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(_thumb_zone, "modulate:a", 0.0, 0.55)
	tw.tween_callback(func() -> void: _thumb_zone.visible = false)
