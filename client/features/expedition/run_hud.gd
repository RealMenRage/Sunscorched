extends CanvasLayer
## Expedition Run HUD: squad count, time/distance, pause, end-of-run summary, boss HP.

@export var director_path: NodePath

@onready var _squad_label: Label = $Root/TopBar/SquadLabel
@onready var _time_label: Label = $Root/TopBar/TimeLabel
@onready var _dist_label: Label = $Root/TopBar/DistLabel
@onready var _pause_btn: Button = $Root/TopBar/PauseButton
@onready var _pause_dim: ColorRect = $Root/PauseDim
@onready var _end_panel: Control = $Root/EndPanel
@onready var _end_label: Label = $Root/EndPanel/EndLabel
@onready var _boss_bar: ProgressBar = $Root/BossBar
@onready var _hint: Label = $Root/ThumbHint

var _director: Node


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
	_pause_btn.pressed.connect(_on_pause_pressed)
	_pause_dim.visible = false
	_end_panel.visible = false
	_boss_bar.visible = false
	_hint.visible = true
	get_tree().create_timer(3.0).timeout.connect(func() -> void: _hint.visible = false)


func _on_hud_tick(squad: int, time_left: float, distance: float, paused: bool) -> void:
	_squad_label.text = "Squad %d" % squad
	_time_label.text = "%ds" % int(ceil(time_left))
	_dist_label.text = "%dm" % int(distance)
	_pause_dim.visible = paused
	_pause_btn.text = "Resume" if paused else "Pause"


func _on_run_ended(stars: int, score: int, distance: float) -> void:
	_end_panel.visible = true
	_end_label.text = "Run complete\nStars %d/3\nScore %d\nDistance %dm" % [stars, score, int(distance)]
	_pause_btn.disabled = true


func _on_boss_hud(active: bool, hp_ratio: float) -> void:
	_boss_bar.visible = active
	_boss_bar.value = hp_ratio * 100.0


func _on_pause_pressed() -> void:
	if _director != null and _director.has_method("toggle_pause"):
		_director.call("toggle_pause")
