extends MultiMeshInstance3D
## Pooled MultiMesh bullets with analytic hit tests against enemy slots.
##
## Godot 4.6–4.8 notes:
## - One MultiMeshInstance3D + fixed instance_count; mutate transforms, never rebuild.
## - Positions live in PackedFloat32Array / PackedByteArray — no per-bullet Node.
## - Hot path (fire / step) must not Array.resize, Dictionary insert, or .new().
## - Scratch Transform3D is reused; only .origin is overwritten per write.

const CAPACITY: int = 256
const PARK_Y: float = -100.0

var _active: PackedByteArray = PackedByteArray()
var _pos_x: PackedFloat32Array = PackedFloat32Array()
var _pos_y: PackedFloat32Array = PackedFloat32Array()
var _pos_z: PackedFloat32Array = PackedFloat32Array()
## Free-slot stack for O(1) fire(); indices [0, _free_top).
var _free: PackedInt32Array = PackedInt32Array()
var _free_top: int = 0
var _alive: int = 0
var _speed: float = 42.0
var _damage: int = 1
var _forward: Vector3 = Vector3(0.0, 0.0, -1.0)
var _mesh_ready: bool = false
## Reused for set_instance_transform — avoid constructing Transform3D each write.
var _scratch_xf: Transform3D = Transform3D.IDENTITY


func _ready() -> void:
	_init_storage()
	_ensure_multimesh()
	set_physics_process(false)


func configure(speed: float, damage: int) -> void:
	_speed = speed
	_damage = damage


func start_pool() -> void:
	_ensure_multimesh()
	_clear_all()
	set_physics_process(true)


func stop_pool() -> void:
	set_physics_process(false)
	_clear_all()


## Spawn one bullet at origin. No-ops when capacity exhausted.
func fire(origin: Vector3) -> void:
	if _free_top <= 0:
		return
	_free_top -= 1
	var slot: int = _free[_free_top]
	_active[slot] = 1
	_pos_x[slot] = origin.x
	_pos_y[slot] = origin.y
	_pos_z[slot] = origin.z
	_alive += 1
	_write_transform(slot)


## Advance all active bullets one tick; apply analytic hits into enemy buffers.
## enemy_* arrays are parallel Packed* buffers owned by WaveSpawner.
## Returns kill count (hp crossed <= 0 this tick). No heap alloc.
func step(
	delta: float,
	enemy_alive: PackedByteArray,
	enemy_x: PackedFloat32Array,
	enemy_y: PackedFloat32Array,
	enemy_z: PackedFloat32Array,
	enemy_hp: PackedInt32Array,
	enemy_radius: PackedFloat32Array,
	enemy_capacity: int
) -> int:
	var kills: int = 0
	var i: int = 0
	while i < CAPACITY:
		if _active[i] == 0:
			i += 1
			continue
		_pos_x[i] += _forward.x * _speed * delta
		_pos_y[i] += _forward.y * _speed * delta
		_pos_z[i] += _forward.z * _speed * delta
		if _pos_z[i] < -80.0:
			_retire(i)
			i += 1
			continue
		var hit: int = _analytic_hit(
			_pos_x[i], _pos_y[i], _pos_z[i],
			enemy_alive, enemy_x, enemy_y, enemy_z, enemy_hp, enemy_radius, enemy_capacity
		)
		if hit >= 0:
			enemy_hp[hit] = enemy_hp[hit] - _damage
			_retire(i)
			# Spawner owns despawn + score when hp hits 0 on its next integrate.
			if enemy_hp[hit] <= 0:
				kills += 1
		else:
			_write_transform(i)
		i += 1
	# Keep full instance_count visible; idle slots parked at PARK_Y.
	if multimesh != null:
		multimesh.visible_instance_count = CAPACITY
	return kills


func alive_count() -> int:
	return _alive


func capacity() -> int:
	return CAPACITY


func _physics_process(_delta: float) -> void:
	# Motion + hits are driven by RunDirector at fixed Hz; keep this idle.
	pass


func _init_storage() -> void:
	_active.resize(CAPACITY)
	_pos_x.resize(CAPACITY)
	_pos_y.resize(CAPACITY)
	_pos_z.resize(CAPACITY)
	_free.resize(CAPACITY)
	_free_top = 0
	for i: int in CAPACITY:
		_active[i] = 0
		_pos_x[i] = 0.0
		_pos_y[i] = PARK_Y
		_pos_z[i] = 0.0
		_free[i] = CAPACITY - 1 - i
		_free_top += 1
	_alive = 0


func _ensure_multimesh() -> void:
	if _mesh_ready and multimesh != null:
		return
	# Setup-time only: MultiMesh / mesh / material allocate once.
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = CAPACITY
	mm.visible_instance_count = 0
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	mm.mesh = sphere
	multimesh = mm
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.35)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.7, 0.2)
	mat.emission_energy_multiplier = 1.4
	material_override = mat
	_mesh_ready = true
	_park_all_transforms()


func _retire(slot: int) -> void:
	if _active[slot] == 0:
		return
	_active[slot] = 0
	_alive = maxi(0, _alive - 1)
	_free[_free_top] = slot
	_free_top += 1
	_park_slot(slot)


func _clear_all() -> void:
	_free_top = 0
	_alive = 0
	for i: int in CAPACITY:
		_active[i] = 0
		_pos_y[i] = PARK_Y
		_free[i] = CAPACITY - 1 - i
		_free_top += 1
		_park_slot(i)
	if multimesh != null:
		multimesh.visible_instance_count = 0


func _write_transform(slot: int) -> void:
	_scratch_xf.origin.x = _pos_x[slot]
	_scratch_xf.origin.y = _pos_y[slot]
	_scratch_xf.origin.z = _pos_z[slot]
	multimesh.set_instance_transform(slot, _scratch_xf)


func _park_slot(slot: int) -> void:
	if multimesh == null:
		return
	_scratch_xf.origin.x = 0.0
	_scratch_xf.origin.y = PARK_Y
	_scratch_xf.origin.z = 0.0
	multimesh.set_instance_transform(slot, _scratch_xf)


func _park_all_transforms() -> void:
	if multimesh == null:
		return
	for i: int in CAPACITY:
		_park_slot(i)


func _analytic_hit(
	bx: float,
	by: float,
	bz: float,
	enemy_alive: PackedByteArray,
	enemy_x: PackedFloat32Array,
	enemy_y: PackedFloat32Array,
	enemy_z: PackedFloat32Array,
	enemy_hp: PackedInt32Array,
	enemy_radius: PackedFloat32Array,
	enemy_capacity: int
) -> int:
	var best: int = -1
	var best_z: float = -INF
	for e: int in enemy_capacity:
		if enemy_alive[e] == 0:
			continue
		if enemy_hp[e] <= 0:
			continue
		var dx: float = bx - enemy_x[e]
		var dy: float = by - enemy_y[e]
		var dz: float = bz - enemy_z[e]
		var r: float = enemy_radius[e]
		if dx * dx + dy * dy + dz * dz > r * r:
			continue
		# Prefer enemy with largest z (closest along approach axis).
		if best < 0 or enemy_z[e] > best_z:
			best = e
			best_z = enemy_z[e]
	return best
