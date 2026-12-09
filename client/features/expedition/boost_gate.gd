extends Area3D
## Boost / risk gate for Expedition Run.
## Ops from balance: +N, xN, -N, /N. Shooting may raise value (stub).
## Consume is driven by RunDirector Z-crossing (deterministic); body signal is backup.

enum GateOp {
	ADD,
	MUL,
	OVERCHARGE,
	SHIELD,
	SUB,
	DIV,
}

signal gate_consumed(gate: Node, op: int, magnitude: int)

@export var op: GateOp = GateOp.ADD
@export var magnitude: int = 6
@export var lane_index: int = 0
@export var label_path: NodePath

var _consumed: bool = false
var _label: Label3D
var _mesh: MeshInstance3D


func _ready() -> void:
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	_label = get_node_or_null(label_path) as Label3D
	if _label == null:
		_label = get_node_or_null("Label3D") as Label3D
	_mesh = get_node_or_null("MeshInstance3D") as MeshInstance3D
	_refresh_visual()


func configure(p_op: GateOp, p_magnitude: int, p_lane: int) -> void:
	op = p_op
	magnitude = p_magnitude
	lane_index = p_lane
	_consumed = false
	monitoring = true
	visible = true
	_refresh_visual()


static func op_from_string(op_name: String) -> GateOp:
	match op_name:
		"add":
			return GateOp.ADD
		"mul":
			return GateOp.MUL
		"sub":
			return GateOp.SUB
		"div":
			return GateOp.DIV
		"overcharge":
			return GateOp.OVERCHARGE
		"shield":
			return GateOp.SHIELD
		_:
			return GateOp.ADD


func is_consumed() -> bool:
	return _consumed


func get_gate_z() -> float:
	return global_position.z


func get_gate_x() -> float:
	return global_position.x


func raise_value(amount: int) -> void:
	## Optional shootable value bump (Last-Z-style). Stub for vertical slice.
	if _consumed:
		return
	if amount == 0:
		return
	match op:
		GateOp.ADD, GateOp.SUB, GateOp.MUL, GateOp.DIV:
			magnitude = maxi(1, magnitude + amount)
		GateOp.OVERCHARGE, GateOp.SHIELD:
			pass
	_refresh_visual()


func try_consume_at(player_x: float, lane_half: float) -> bool:
	if _consumed:
		return false
	# Lane ownership: left gate if player on left half, right if on right.
	var on_left: bool = player_x < 0.0
	var is_left_lane: bool = lane_index == 0
	if on_left != is_left_lane:
		# Allow center float to take nearest gate within half width.
		if absf(player_x) > lane_half * 0.15:
			return false
	_consume()
	return true


func force_consume() -> void:
	if _consumed:
		return
	_consume()


func _consume() -> void:
	_consumed = true
	monitoring = false
	visible = false
	gate_consumed.emit(self, int(op), magnitude)


func _on_body_entered(body: Node3D) -> void:
	if _consumed:
		return
	if body == null:
		return
	if body.has_method("apply_gate"):
		body.call("apply_gate", op, magnitude)
		_consume()


func _refresh_visual() -> void:
	var text: String = _format_label()
	if _label != null:
		_label.text = text
	if _mesh != null and _mesh.material_override is StandardMaterial3D:
		var mat: StandardMaterial3D = _mesh.material_override as StandardMaterial3D
		mat.albedo_color = _color_for_op()


func _format_label() -> String:
	match op:
		GateOp.ADD:
			return "+%d" % magnitude
		GateOp.MUL:
			return "x%d" % magnitude
		GateOp.SUB:
			return "-%d" % magnitude
		GateOp.DIV:
			return "/%d" % maxi(1, magnitude)
		GateOp.OVERCHARGE:
			return "OC"
		GateOp.SHIELD:
			return "SH"
		_:
			return "?"


func _color_for_op() -> Color:
	match op:
		GateOp.ADD, GateOp.MUL, GateOp.OVERCHARGE, GateOp.SHIELD:
			return Color(0.25, 0.55, 0.4)
		GateOp.SUB, GateOp.DIV:
			return Color(0.65, 0.28, 0.22)
		_:
			return Color(0.5, 0.5, 0.5)
