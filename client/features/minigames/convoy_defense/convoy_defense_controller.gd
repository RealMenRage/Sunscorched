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
var _place_btn: Button
var _hint: Label
var _status_scroll: ScrollContainer
var _mount_count: int = 0


func _ready() -> void:
	_label = get_node_or_null("HUD/Root/StatusScroll/StatusLabel") as Label
	_place_btn = get_node_or_null("HUD/Root/PlaceButton") as Button
	_hint = get_node_or_null("HUD/Root/ThumbHint") as Label
	_status_scroll = get_node_or_null("HUD/Root/StatusScroll") as ScrollContainer
	TouchChrome.apply_button(_place_btn)
	TouchChrome.apply_readout_label(_label)
	TouchChrome.apply_hint_label(_hint)
	TouchChrome.configure_scroll(_status_scroll)
	if _place_btn != null:
		_place_btn.pressed.connect(_try_place_mount)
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
	if TouchChrome.is_primary_press(event):
		_try_place_mount()


func _try_place_mount() -> void:
	if not _running:
		return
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
		if _place_btn != null:
			_place_btn.disabled = true
		return
	_label.text = "Convoy Defense stub — mounts %d/%d — %ds" % [_mount_count, turret_mount_max, remain]
	if _place_btn != null:
		_place_btn.disabled = _mount_count >= turret_mount_max


func is_running() -> bool:
	return _running
