class_name ExpeditionTrail3DUtil
extends RefCounted
## Godot 4.8+ Trail3D factory. Never reference the Trail3D type by name — CI may
## still run Godot 4.6, and a typed reference would fail to parse. Always go through
## ClassDB / Engine.get_version_info() and degrade to null when unavailable.


const TRAIL_CLASS: StringName = &"Trail3D"
## Trail3D.LIMIT_MODE_LIFETIME — numeric so we never need the enum type.
const LIMIT_MODE_LIFETIME: int = 0


static func is_supported() -> bool:
	if ClassDB.class_exists(TRAIL_CLASS):
		return true
	var info: Dictionary = Engine.get_version_info()
	var major: int = int(info.get("major", 0))
	var minor: int = int(info.get("minor", 0))
	return major > 4 or (major == 4 and minor >= 8)


static func make_trail(
	width: float = 0.22,
	lifetime: float = 0.28,
	color: Color = Color(1.0, 0.78, 0.35, 0.9),
	min_section_length: float = 0.12
) -> Node3D:
	if not is_supported():
		return null
	if not ClassDB.can_instantiate(TRAIL_CLASS):
		return null
	var node: Object = ClassDB.instantiate(TRAIL_CLASS)
	if node == null or not (node is Node3D):
		return null
	var trail: Node3D = node as Node3D
	trail.set("limit_mode", LIMIT_MODE_LIFETIME)
	trail.set("lifetime", lifetime)
	trail.set("width", width)
	trail.set("min_section_length", min_section_length)
	trail.set("color", color)
	trail.set("emitting", true)
	return trail


static func set_emitting(trail: Node, emitting: bool) -> void:
	if trail == null:
		return
	trail.set("emitting", emitting)


static func clear_trail(trail: Node) -> void:
	if trail == null:
		return
	if trail.has_method("clear"):
		trail.call("clear")
