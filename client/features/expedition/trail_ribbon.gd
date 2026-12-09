class_name ExpeditionTrailRibbon
extends Node3D
## Attaches native Godot 4.8 Trail3D (LineBase3D) behind a Marker3D.
## Degrades to a no-op when Trail3D is missing (older editors).

@export var max_length: float = 2.4
@export var width: float = 0.08
@export var lifetime: float = 0.28
@export var color: Color = Color(1.0, 0.72, 0.28, 0.9)

var _trail: Node3D = null


func _ready() -> void:
	_ensure_trail()
	set_emitting(true)


func _ensure_trail() -> void:
	if _trail != null:
		return
	if not ClassDB.class_exists("Trail3D"):
		return
	var trail: Node = ClassDB.instantiate("Trail3D")
	if trail == null or not (trail is Node3D):
		return
	_trail = trail as Node3D
	_trail.name = "Trail3D"
	_trail.set("max_length", max_length)
	_trail.set("width", width)
	_trail.set("lifetime", lifetime)
	_trail.set("color", color)
	_trail.set("emitting", true)
	add_child(_trail)


func set_emitting(active: bool) -> void:
	_ensure_trail()
	if _trail == null:
		return
	_trail.set("emitting", active)
	_trail.visible = active
