class_name ExpeditionLaneGuide
extends Node3D
## Soft canyon lane rails so hitch/gate lanes read at a glance.
## Cache meshes in _ready. Pulse alpha only; no allocations in _process.

@export var lane_half_width: float = 4.0
@export var rail_length: float = 70.0
@export var pulse_speed: float = 1.8
@export var base_alpha: float = 0.18
@export var pulse_alpha: float = 0.12

var _left: MeshInstance3D
var _right: MeshInstance3D
var _center: MeshInstance3D
var _mat: StandardMaterial3D
var _time: float = 0.0
var _active: bool = true


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(0.95, 0.78, 0.42, base_alpha)
	_mat.emission_enabled = true
	_mat.emission = Color(0.9, 0.65, 0.25)
	_mat.emission_energy_multiplier = 0.35
	_left = _make_rail("LeftRail", -lane_half_width)
	_right = _make_rail("RightRail", lane_half_width)
	_center = _make_rail("CenterDash", 0.0, 0.08, 0.04)
	_center.position.y = 0.03


func configure(half_width: float) -> void:
	lane_half_width = half_width
	if _left != null:
		_left.position.x = -lane_half_width
	if _right != null:
		_right.position.x = lane_half_width


func set_active(on: bool) -> void:
	_active = on
	visible = on


func _process(delta: float) -> void:
	if not _active or _mat == null:
		return
	_time += delta
	var a: float = base_alpha + sin(_time * pulse_speed) * pulse_alpha
	_mat.albedo_color.a = clampf(a, 0.05, 0.45)


func _make_rail(node_name: String, x: float, width: float = 0.12, height: float = 0.05) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var box := BoxMesh.new()
	box.size = Vector3(width, height, rail_length)
	mi.mesh = box
	mi.material_override = _mat
	mi.position = Vector3(x, 0.04, -rail_length * 0.35)
	add_child(mi)
	return mi
