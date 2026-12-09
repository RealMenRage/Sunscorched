extends MultiMeshInstance3D
## Syncs MultiMesh instance transforms to current squad size.
## Formation is a staggered wedge behind the rig. Hot path: no allocate, no get_node.

@export var max_instances: int = 128
@export var row_spacing: float = 0.55
@export var col_spacing: float = 0.65
@export var back_offset: float = 1.1

var _squad_count: int = 0
var _mesh_ready: bool = false


func _ready() -> void:
	_ensure_multimesh()


func _ensure_multimesh() -> void:
	if multimesh != null and _mesh_ready:
		return
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = max_instances
	mm.visible_instance_count = 0
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.35, 0.55, 0.35)
	mm.mesh = box
	multimesh = mm
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.48, 0.28)
	mat.roughness = 0.85
	material_override = mat
	_mesh_ready = true


func set_squad_count(count: int) -> void:
	_ensure_multimesh()
	_squad_count = clampi(count, 0, max_instances)
	multimesh.visible_instance_count = _squad_count
	_layout_all()


func get_squad_count() -> int:
	return _squad_count


func _layout_all() -> void:
	# Pre-layout relative to this node (rig-local). No per-frame rebuild needed
	# unless count changes; call again only from set_squad_count.
	var placed: int = 0
	var row: int = 0
	while placed < _squad_count:
		var cols: int = mini(row + 1, 8)
		var row_width: float = float(cols - 1) * col_spacing
		var start_x: float = -0.5 * row_width
		for c: int in cols:
			if placed >= _squad_count:
				break
			var x: float = start_x + float(c) * col_spacing
			var z: float = back_offset + float(row) * row_spacing
			var xf: Transform3D = Transform3D(Basis.IDENTITY, Vector3(x, 0.3, z))
			multimesh.set_instance_transform(placed, xf)
			placed += 1
		row += 1
