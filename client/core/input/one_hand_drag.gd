class_name OneHandDrag
extends Node
## Portrait one-thumb horizontal drag. Emits lane offset in [-1, 1].
## Cache this node from the owner in _ready; never get_node inside _process.
## _process / input handlers must not allocate or look up nodes.

signal drag_started(normalized_x: float)
signal drag_updated(normalized_x: float)
signal drag_ended(normalized_x: float)

@export var dead_zone: float = 0.02
@export var sensitivity: float = 1.0

var _active: bool = false
var _pointer_id: int = -1
var _origin_x: float = 0.0
var _current: float = 0.0
var _viewport_width: float = 1080.0


func _ready() -> void:
	var vp: Viewport = get_viewport()
	if vp != null:
		_viewport_width = maxf(1.0, float(vp.get_visible_rect().size.x))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_SIZE_CHANGED:
		var vp: Viewport = get_viewport()
		if vp != null:
			_viewport_width = maxf(1.0, float(vp.get_visible_rect().size.x))


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_drag(event as InputEventScreenDrag)
	elif event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion and _active:
		_handle_mouse_motion(event as InputEventMouseMotion)


func get_offset() -> float:
	return _current


func is_dragging() -> bool:
	return _active


func _handle_touch(ev: InputEventScreenTouch) -> void:
	if ev.pressed and not _active:
		_begin(ev.index, ev.position.x)
	elif not ev.pressed and _active and ev.index == _pointer_id:
		_end()


func _handle_drag(ev: InputEventScreenDrag) -> void:
	if not _active or ev.index != _pointer_id:
		return
	_update(ev.position.x)


func _handle_mouse_button(ev: InputEventMouseButton) -> void:
	if ev.button_index != MOUSE_BUTTON_LEFT:
		return
	if ev.pressed and not _active:
		_begin(0, ev.position.x)
	elif not ev.pressed and _active:
		_end()


func _handle_mouse_motion(ev: InputEventMouseMotion) -> void:
	_update(ev.position.x)


func _begin(pointer_id: int, x: float) -> void:
	_active = true
	_pointer_id = pointer_id
	_origin_x = x
	_current = 0.0
	drag_started.emit(_current)


func _update(x: float) -> void:
	var delta: float = (x - _origin_x) / _viewport_width * sensitivity
	if absf(delta) < dead_zone:
		delta = 0.0
	_current = clampf(delta, -1.0, 1.0)
	drag_updated.emit(_current)


func _end() -> void:
	_active = false
	_pointer_id = -1
	drag_ended.emit(_current)
	_current = 0.0
