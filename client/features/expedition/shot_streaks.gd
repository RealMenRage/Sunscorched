class_name ExpeditionShotStreaks
extends Node
## Preallocated shot-streak heads. Prefer native Trail3D (Godot 4.8+); fall back
## to a short GPUParticles3D burst when Trail3D is missing. Fixed arrays only —
## step() and spawn() never allocate.

const TrailUtil := preload("res://features/expedition/trail3d_util.gd")

const CAPACITY: int = 12
const STREAK_LIFE: float = 0.22
const STREAK_SPEED: float = 42.0

var _active: PackedByteArray = PackedByteArray()
var _life: PackedFloat32Array = PackedFloat32Array()
var _pos_x: PackedFloat32Array = PackedFloat32Array()
var _pos_y: PackedFloat32Array = PackedFloat32Array()
var _pos_z: PackedFloat32Array = PackedFloat32Array()
var _heads: Array[Node3D] = []
var _trails: Array[Node] = []
var _fallback_parts: Array[GPUParticles3D] = []
var _use_trail3d: bool = false
var _ready_ok: bool = false
var _speed: float = STREAK_SPEED


func _ready() -> void:
	_init_storage()
	_build_heads()
	_ready_ok = true
	set_process(false)
	set_physics_process(false)


func configure(bullet_speed: float) -> void:
	_speed = maxf(1.0, bullet_speed)


func spawn(origin: Vector3) -> void:
	if not _ready_ok:
		return
	var slot: int = _find_free()
	if slot < 0:
		return
	_active[slot] = 1
	_life[slot] = STREAK_LIFE
	_pos_x[slot] = origin.x
	_pos_y[slot] = origin.y
	_pos_z[slot] = origin.z
	var head: Node3D = _heads[slot]
	head.visible = true
	head.global_position = origin
	if _use_trail3d:
		var trail: Node = _trails[slot]
		TrailUtil.clear_trail(trail)
		TrailUtil.set_emitting(trail, true)
	else:
		var parts: GPUParticles3D = _fallback_parts[slot]
		if parts != null:
			parts.restart()
			parts.emitting = true


func step(delta: float) -> void:
	if not _ready_ok:
		return
	var i: int = 0
	while i < CAPACITY:
		if _active[i] == 0:
			i += 1
			continue
		_life[i] -= delta
		_pos_z[i] -= _speed * delta
		_heads[i].global_position = Vector3(_pos_x[i], _pos_y[i], _pos_z[i])
		if _life[i] <= 0.0:
			_retire(i)
		i += 1


func stop_all() -> void:
	var i: int = 0
	while i < CAPACITY:
		_retire(i)
		i += 1


func using_trail3d() -> bool:
	return _use_trail3d


func _init_storage() -> void:
	_active.resize(CAPACITY)
	_life.resize(CAPACITY)
	_pos_x.resize(CAPACITY)
	_pos_y.resize(CAPACITY)
	_pos_z.resize(CAPACITY)
	_heads.resize(CAPACITY)
	_trails.resize(CAPACITY)
	_fallback_parts.resize(CAPACITY)
	for i: int in CAPACITY:
		_active[i] = 0
		_life[i] = 0.0
		_pos_x[i] = 0.0
		_pos_y[i] = 0.0
		_pos_z[i] = 0.0
		_heads[i] = null
		_trails[i] = null
		_fallback_parts[i] = null


func _build_heads() -> void:
	_use_trail3d = TrailUtil.is_supported()
	for i: int in CAPACITY:
		var head := Node3D.new()
		head.name = "ShotStreak_%d" % i
		head.visible = false
		add_child(head)
		_heads[i] = head
		if _use_trail3d:
			var trail: Node3D = TrailUtil.make_trail(
				0.14,
				0.18,
				Color(1.0, 0.82, 0.4, 0.85),
				0.08
			)
			if trail != null:
				trail.name = "Trail"
				head.add_child(trail)
				_trails[i] = trail
			else:
				_use_trail3d = false
				_attach_fallback(head, i)
		else:
			_attach_fallback(head, i)


func _attach_fallback(head: Node3D, slot: int) -> void:
	var parts := GPUParticles3D.new()
	parts.emitting = false
	parts.one_shot = true
	parts.amount = 6
	parts.lifetime = 0.12
	parts.explosiveness = 1.0
	parts.local_coords = false
	var ppm := ParticleProcessMaterial.new()
	ppm.direction = Vector3(0.0, 0.0, -1.0)
	ppm.spread = 4.0
	ppm.initial_velocity_min = 18.0
	ppm.initial_velocity_max = 28.0
	ppm.gravity = Vector3.ZERO
	ppm.scale_min = 0.08
	ppm.scale_max = 0.16
	ppm.color = Color(1.0, 0.75, 0.35, 0.8)
	parts.process_material = ppm
	var mesh := SphereMesh.new()
	mesh.radius = 0.05
	mesh.height = 0.1
	parts.draw_pass_1 = mesh
	head.add_child(parts)
	_fallback_parts[slot] = parts
	_trails[slot] = null


func _find_free() -> int:
	for i: int in CAPACITY:
		if _active[i] == 0:
			return i
	return -1


func _retire(slot: int) -> void:
	if _active[slot] == 0 and (_heads[slot] == null or not _heads[slot].visible):
		return
	_active[slot] = 0
	_life[slot] = 0.0
	if _heads[slot] != null:
		_heads[slot].visible = false
		_heads[slot].position = Vector3(0.0, -100.0, 0.0)
	if _use_trail3d:
		TrailUtil.set_emitting(_trails[slot], false)
		TrailUtil.clear_trail(_trails[slot])
	elif _fallback_parts[slot] != null:
		_fallback_parts[slot].emitting = false
