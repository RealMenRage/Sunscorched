extends Area3D
## Boost / risk gate pair for Expedition Run (Last-Z-style).
## Gate values are seed-derived at run start; shooting may raise value (Phase 3).
## Cache overlaps from signals; do not poll get_overlapping_* every frame.

enum GateOp {
	ADD,
	MUL,
	OVERCHARGE,
	SHIELD,
	SUB,
	DIV,
}

@export var op: GateOp = GateOp.ADD
@export var magnitude: int = 6
@export var lane_index: int = 0

var _consumed: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	monitoring = true


func configure(p_op: GateOp, p_magnitude: int, p_lane: int) -> void:
	op = p_op
	magnitude = p_magnitude
	lane_index = p_lane
	_consumed = false


func is_consumed() -> bool:
	return _consumed


func raise_value(amount: int) -> void:
	if _consumed:
		return
	magnitude += amount


func _on_body_entered(body: Node3D) -> void:
	if _consumed:
		return
	if body == null:
		return
	# Rig / squad root should expose apply_gate; stub until player_rig API hardens.
	if body.has_method("apply_gate"):
		body.call("apply_gate", op, magnitude)
		_consumed = true
		monitoring = false
