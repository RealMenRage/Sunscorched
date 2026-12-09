extends Node3D
## Expedition Run player rig: horizontal lane motion from OneHandDrag; squad auto-fires forward.
## Cache child refs in _ready. _process / _physics_process must not allocate or look up nodes.
## Gameplay motion is deterministic fixed-step code; Jolt is for queries only (see GDD 02).

const OneHandDragScript := preload("res://core/input/one_hand_drag.gd")

@export var lane_half_width: float = 4.0
@export var move_lerp: float = 18.0

var _drag: OneHandDragScript
var _target_x: float = 0.0
var _cached_position: Vector3 = Vector3.ZERO


func _ready() -> void:
	_drag = get_node_or_null("OneHandDrag") as OneHandDragScript
	if _drag == null:
		_drag = OneHandDragScript.new() as OneHandDragScript
		_drag.name = "OneHandDrag"
		add_child(_drag)
	_drag.drag_updated.connect(_on_drag_updated)
	_cached_position = global_position


func _physics_process(delta: float) -> void:
	# No allocations, no get_node, no Dictionary/Array construction on this path.
	var goal_x: float = _target_x * lane_half_width
	_cached_position.x = lerpf(_cached_position.x, goal_x, clampf(move_lerp * delta, 0.0, 1.0))
	global_position = _cached_position


func _on_drag_updated(normalized_x: float) -> void:
	_target_x = normalized_x


func get_lane_offset() -> float:
	return _target_x
