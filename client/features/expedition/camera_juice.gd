class_name ExpeditionCameraJuice
extends Node
## Lightweight camera shake / punch for Expedition Run.
## Cache camera in _ready. No allocations in _process.

@export var camera_path: NodePath
@export var max_shake: float = 0.12
@export var decay: float = 6.5

var _camera: Camera3D
var _trauma: float = 0.0
var _base_pos: Vector3 = Vector3.ZERO
var _time: float = 0.0


func _ready() -> void:
	_camera = get_node_or_null(camera_path) as Camera3D
	if _camera != null:
		_base_pos = _camera.position


func _process(delta: float) -> void:
	if _camera == null or _trauma <= 0.0:
		return
	_time += delta
	_trauma = maxf(0.0, _trauma - decay * delta)
	var shake: float = _trauma * _trauma
	var ox: float = sin(_time * 47.0) * max_shake * shake
	var oy: float = cos(_time * 53.0) * max_shake * shake * 0.7
	_camera.position = _base_pos + Vector3(ox, oy, 0.0)
	if _trauma <= 0.0:
		_camera.position = _base_pos


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func punch_gate() -> void:
	add_trauma(0.35)


func punch_hit() -> void:
	add_trauma(0.55)


func punch_kill() -> void:
	add_trauma(0.22)
