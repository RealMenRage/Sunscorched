extends Node3D
## Seed-driven enemy wave spawner for Expedition Run.
## Spawns into preallocated MultiMesh enemy slots from balance wave templates.
##
## Godot 4.6–4.8: one MultiMeshInstance3D per archetype; Packed*Array SoA buffers.
## Never instantiate, Array.resize, or Dictionary.insert in fixed_step / physics.

const ENEMY_CAPACITY: int = 128
const PARK_Y: float = -100.0

signal enemy_killed(world_pos: Vector3, score: int)
signal boss_spawned()
signal boss_defeated()

@export var enemy_multimesh_path: NodePath

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _running: bool = false
var _seed: int = 0
var _scroll_speed: float = 14.0
var _templates: Dictionary = {}
var _enemy_defs: Dictionary = {}
var _wave_queue: Array = []
var _wave_index: int = 0
var _run_time: float = 0.0
var _boss_at: float = 9999.0
var _boss_id: String = ""
var _boss_spawned: bool = false
var _boss_slot: int = -1

var _alive: PackedByteArray = PackedByteArray()
var _pos_x: PackedFloat32Array = PackedFloat32Array()
var _pos_y: PackedFloat32Array = PackedFloat32Array()
var _pos_z: PackedFloat32Array = PackedFloat32Array()
var _hp: PackedInt32Array = PackedInt32Array()
var _radius: PackedFloat32Array = PackedFloat32Array()
var _speed: PackedFloat32Array = PackedFloat32Array()
var _score: PackedInt32Array = PackedInt32Array()
var _strafe: PackedFloat32Array = PackedFloat32Array()
var _phase: PackedFloat32Array = PackedFloat32Array()
var _is_boss: PackedByteArray = PackedByteArray()
var _alive_count: int = 0

var _mmi: MultiMeshInstance3D
var _mm: MultiMesh
## Reused for set_instance_transform — mutate origin/basis, do not .new() per enemy.
var _scratch_xf: Transform3D = Transform3D.IDENTITY
var _scratch_basis_unit: Basis = Basis.IDENTITY
var _scratch_basis_boss: Basis = Basis.from_scale(Vector3(2.8, 2.2, 3.2))


func _ready() -> void:
	_init_storage()
	_mmi = get_node_or_null(enemy_multimesh_path) as MultiMeshInstance3D
	if _mmi == null:
		_mmi = get_node_or_null("EnemyMultiMesh") as MultiMeshInstance3D
	_ensure_enemy_mesh()
	set_physics_process(false)


func configure_from_balance(balance: Dictionary, stage: Dictionary) -> void:
	_templates = balance.get("wave_templates", {}) as Dictionary
	_enemy_defs = balance.get("enemy_templates", {}) as Dictionary
	_scroll_speed = float(stage.get("scroll_speed", 14.0))
	_boss_at = float(stage.get("boss_at_sec", 9999.0))
	_boss_id = str(stage.get("boss", ""))
	_wave_queue = stage.get("waves", []) as Array


func start_run(run_seed: int) -> void:
	_seed = run_seed
	_rng.seed = run_seed
	_run_time = 0.0
	_wave_index = 0
	_boss_spawned = false
	_boss_slot = -1
	_clear_enemies()
	_running = true
	set_physics_process(true)


func stop_run() -> void:
	_running = false
	set_physics_process(false)


func is_running() -> bool:
	return _running


func get_enemy_buffers() -> Dictionary:
	# Returned once; director caches refs. Not called from hot path repeatedly.
	return {
		"alive": _alive,
		"x": _pos_x,
		"y": _pos_y,
		"z": _pos_z,
		"hp": _hp,
		"radius": _radius,
		"capacity": ENEMY_CAPACITY,
	}


func alive_count() -> int:
	return _alive_count


func boss_hp_ratio() -> float:
	if _boss_slot < 0 or _alive[_boss_slot] == 0:
		return 0.0
	var def: Dictionary = _enemy_defs.get(_boss_id, {}) as Dictionary
	var max_hp: float = float(def.get("hp", 1))
	if max_hp <= 0.0:
		return 0.0
	return clampf(float(_hp[_boss_slot]) / max_hp, 0.0, 1.0)


func is_boss_alive() -> bool:
	return _boss_slot >= 0 and _alive[_boss_slot] == 1 and _hp[_boss_slot] > 0


func fixed_step(delta: float) -> int:
	## Advance waves/enemies one fixed tick. Returns score from kills this tick.
	if not _running:
		return 0
	_run_time += delta
	_try_spawn_waves()
	_try_spawn_boss()
	return _integrate_enemies(delta)


func notify_despawned() -> void:
	# Kept for API compat with earlier scaffold; MultiMesh path tracks itself.
	pass


func _init_storage() -> void:
	_alive.resize(ENEMY_CAPACITY)
	_pos_x.resize(ENEMY_CAPACITY)
	_pos_y.resize(ENEMY_CAPACITY)
	_pos_z.resize(ENEMY_CAPACITY)
	_hp.resize(ENEMY_CAPACITY)
	_radius.resize(ENEMY_CAPACITY)
	_speed.resize(ENEMY_CAPACITY)
	_score.resize(ENEMY_CAPACITY)
	_strafe.resize(ENEMY_CAPACITY)
	_phase.resize(ENEMY_CAPACITY)
	_is_boss.resize(ENEMY_CAPACITY)
	_clear_enemies()


func _ensure_enemy_mesh() -> void:
	if _mmi == null:
		return
	if _mmi.multimesh != null:
		_mm = _mmi.multimesh
		# Cap may already be set in the scene; keep whatever instance_count is present.
		return
	# Setup-time only.
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.instance_count = ENEMY_CAPACITY
	_mm.visible_instance_count = 0
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.7, 0.5, 0.9)
	_mm.mesh = box
	_mmi.multimesh = _mm
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.28, 0.18)
	mat.roughness = 0.9
	_mmi.material_override = mat


func _clear_enemies() -> void:
	for i: int in ENEMY_CAPACITY:
		_alive[i] = 0
		_hp[i] = 0
		_is_boss[i] = 0
		_pos_x[i] = 0.0
		_pos_y[i] = PARK_Y
		_pos_z[i] = 0.0
		_park_slot(i)
	_alive_count = 0
	if _mm != null:
		_mm.visible_instance_count = ENEMY_CAPACITY


func _try_spawn_waves() -> void:
	while _wave_index < _wave_queue.size():
		var entry: Variant = _wave_queue[_wave_index]
		if typeof(entry) != TYPE_DICTIONARY:
			_wave_index += 1
			continue
		var wave: Dictionary = entry as Dictionary
		var at_sec: float = float(wave.get("at_sec", 0.0))
		if _run_time < at_sec:
			return
		_spawn_template(str(wave.get("template", "")), false)
		_wave_index += 1


func _try_spawn_boss() -> void:
	if _boss_spawned or _boss_id.is_empty():
		return
	if _run_time < _boss_at:
		return
	_boss_spawned = true
	_boss_slot = _spawn_one(_boss_id, 0.0, -36.0, true)
	if _boss_slot >= 0:
		boss_spawned.emit()


func _spawn_template(template_id: String, as_boss: bool) -> void:
	var tmpl: Dictionary = _templates.get(template_id, {}) as Dictionary
	if tmpl.is_empty():
		return
	var enemy_id: String = str(tmpl.get("enemy", "burrow_stalker"))
	var alt_id: String = str(tmpl.get("alt_enemy", ""))
	var alt_every: int = int(tmpl.get("alt_every", 0))
	var count: int = int(tmpl.get("count", 4))
	var spacing_z: float = float(tmpl.get("spacing_z", 2.0))
	var lane_spread: float = float(tmpl.get("lane_spread", 3.5))
	var base_z: float = -28.0 - _rng.randf_range(0.0, 4.0)
	for i: int in count:
		var id: String = enemy_id
		if alt_every > 0 and not alt_id.is_empty() and (i % alt_every) == 0:
			id = alt_id
		var lane: float = _rng.randf_range(-lane_spread, lane_spread)
		var z: float = base_z - float(i) * spacing_z
		_spawn_one(id, lane, z, as_boss)


func _spawn_one(enemy_id: String, lane_x: float, z: float, as_boss: bool) -> int:
	var def: Dictionary = _enemy_defs.get(enemy_id, {}) as Dictionary
	if def.is_empty():
		return -1
	var slot: int = _find_free_slot()
	if slot < 0:
		return -1
	_alive[slot] = 1
	_pos_x[slot] = lane_x
	_pos_y[slot] = 0.4 if not as_boss else 1.2
	_pos_z[slot] = z
	_hp[slot] = int(def.get("hp", 1))
	_radius[slot] = float(def.get("radius", 0.5))
	_speed[slot] = float(def.get("speed", 6.0))
	_score[slot] = int(def.get("score", 10))
	_strafe[slot] = float(def.get("strafe_amp", 0.0))
	_phase[slot] = _rng.randf() * TAU
	_is_boss[slot] = 1 if as_boss else 0
	_alive_count += 1
	_write_enemy_xform(slot, as_boss)
	return slot


func _find_free_slot() -> int:
	for i: int in ENEMY_CAPACITY:
		if _alive[i] == 0:
			return i
	return -1


func _integrate_enemies(delta: float) -> int:
	var score_gain: int = 0
	for i: int in ENEMY_CAPACITY:
		if _alive[i] == 0:
			continue
		if _hp[i] <= 0:
			score_gain += _kill_slot(i)
			continue
		# Approach player (positive Z) plus template speed.
		var approach: float = _scroll_speed + _speed[i]
		_pos_z[i] += approach * delta * 0.35
		if _strafe[i] > 0.0:
			_phase[i] += delta * 2.4
			_pos_x[i] += sin(_phase[i]) * _strafe[i] * delta
		if _pos_z[i] > 6.0:
			# Passed the rig: despawn (damage handled by director proximity check).
			_despawn_slot(i)
			continue
		_write_enemy_xform(i, _is_boss[i] == 1)
	return score_gain


func collect_contact_damage(player_x: float, hit_radius: float) -> int:
	## Returns number of hit events this tick (1 per enemy body).
	var hits: int = 0
	for i: int in ENEMY_CAPACITY:
		if _alive[i] == 0:
			continue
		if _pos_z[i] < -1.5 or _pos_z[i] > 2.5:
			continue
		var dx: float = _pos_x[i] - player_x
		var r: float = _radius[i] + hit_radius
		if dx * dx > r * r:
			continue
		hits += 1
		if _is_boss[i] == 0:
			_despawn_slot(i)
	return hits


func _kill_slot(slot: int) -> int:
	var pts: int = _score[slot]
	var pos: Vector3 = Vector3(_pos_x[slot], _pos_y[slot], _pos_z[slot])
	var was_boss: bool = _is_boss[slot] == 1
	_despawn_slot(slot)
	enemy_killed.emit(pos, pts)
	if was_boss:
		boss_defeated.emit()
	return pts


func _despawn_slot(slot: int) -> void:
	if _alive[slot] == 0:
		return
	_alive[slot] = 0
	_hp[slot] = 0
	_alive_count = maxi(0, _alive_count - 1)
	if slot == _boss_slot:
		_boss_slot = -1
	_park_slot(slot)


func _park_slot(slot: int) -> void:
	if _mm == null:
		return
	_scratch_xf.basis = _scratch_basis_unit
	_scratch_xf.origin.x = 0.0
	_scratch_xf.origin.y = PARK_Y
	_scratch_xf.origin.z = 0.0
	_mm.set_instance_transform(slot, _scratch_xf)


func _write_enemy_xform(slot: int, as_boss: bool) -> void:
	if _mm == null:
		return
	_scratch_xf.basis = _scratch_basis_boss if as_boss else _scratch_basis_unit
	_scratch_xf.origin.x = _pos_x[slot]
	_scratch_xf.origin.y = _pos_y[slot]
	_scratch_xf.origin.z = _pos_z[slot]
	_mm.set_instance_transform(slot, _scratch_xf)
