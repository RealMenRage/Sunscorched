extends Node2D
## Preallocated attacker slots for Canyon Convoy Defense.
## Spawns from canyon rims into packed arrays. No allocate / get_node in hot loops.

const CAPACITY: int = 48

signal convoy_hit(damage: int)
signal attacker_killed(score: int)
signal waves_cleared()

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _running: bool = false
var _run_time: float = 0.0
var _wave_queue: Array = []
var _wave_index: int = 0
var _enemy_defs: Dictionary = {}
var _convoy_pos: Vector2 = Vector2.ZERO
var _rim_x: float = 480.0
var _hit_radius: float = 48.0
var _alive_count: int = 0
var _waves_done: bool = false
var _cleared_emitted: bool = false

var _alive: PackedByteArray = PackedByteArray()
var _pos_x: PackedFloat32Array = PackedFloat32Array()
var _pos_y: PackedFloat32Array = PackedFloat32Array()
var _hp: PackedInt32Array = PackedInt32Array()
var _speed: PackedFloat32Array = PackedFloat32Array()
var _radius: PackedFloat32Array = PackedFloat32Array()
var _damage: PackedInt32Array = PackedInt32Array()
var _score: PackedInt32Array = PackedInt32Array()
var _contact: PackedByteArray = PackedByteArray()

var _markers: Array[Polygon2D] = []
var _colors: Array[Color] = []


func _ready() -> void:
	_init_storage()
	_build_markers()
	set_physics_process(false)


func configure(stub: Dictionary, rim_x: float, hit_radius: float) -> void:
	_wave_queue = stub.get("waves", []) as Array
	_enemy_defs = stub.get("enemies", {}) as Dictionary
	_rim_x = rim_x
	_hit_radius = hit_radius


func start_session(seed_value: int) -> void:
	_rng.seed = seed_value
	_run_time = 0.0
	_wave_index = 0
	_alive_count = 0
	_waves_done = false
	_cleared_emitted = false
	_clear_all()
	_running = true
	set_physics_process(true)


func stop_session() -> void:
	_running = false
	set_physics_process(false)


func set_convoy_position(pos: Vector2) -> void:
	_convoy_pos = pos


func alive_count() -> int:
	return _alive_count


func waves_finished() -> bool:
	return _waves_done and _alive_count == 0


func get_enemy_buffers() -> Dictionary:
	return {
		"alive": _alive,
		"x": _pos_x,
		"y": _pos_y,
		"hp": _hp,
		"radius": _radius,
		"capacity": CAPACITY,
	}


func fixed_step(delta: float) -> void:
	if not _running:
		return
	_run_time += delta
	_try_spawn_waves()
	_integrate(delta)
	_sync_markers()


func apply_damage_at(world: Vector2, damage: int, blast_radius: float) -> bool:
	## Analytic hit used by turrets. True = projectile should despawn. Score via attacker_killed.
	var i: int = 0
	while i < CAPACITY:
		if _alive[i] == 0:
			i += 1
			continue
		var dx: float = _pos_x[i] - world.x
		var dy: float = _pos_y[i] - world.y
		var rr: float = _radius[i] + blast_radius
		if dx * dx + dy * dy <= rr * rr:
			_hp[i] -= damage
			if _hp[i] <= 0:
				var pts: int = _score[i]
				_retire(i)
				attacker_killed.emit(pts)
			return true
		i += 1
	return false


func _physics_process(delta: float) -> void:
	fixed_step(delta)


func _init_storage() -> void:
	_alive.resize(CAPACITY)
	_pos_x.resize(CAPACITY)
	_pos_y.resize(CAPACITY)
	_hp.resize(CAPACITY)
	_speed.resize(CAPACITY)
	_radius.resize(CAPACITY)
	_damage.resize(CAPACITY)
	_score.resize(CAPACITY)
	_contact.resize(CAPACITY)
	_colors.resize(CAPACITY)
	_clear_all()


func _build_markers() -> void:
	_markers.clear()
	var i: int = 0
	while i < CAPACITY:
		var poly: Polygon2D = Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2(-10.0, -10.0),
			Vector2(10.0, -10.0),
			Vector2(10.0, 10.0),
			Vector2(-10.0, 10.0),
		])
		poly.color = Color(0.85, 0.25, 0.2, 1.0)
		poly.visible = false
		add_child(poly)
		_markers.append(poly)
		i += 1


func _clear_all() -> void:
	var i: int = 0
	while i < CAPACITY:
		_alive[i] = 0
		_contact[i] = 0
		_pos_x[i] = 0.0
		_pos_y[i] = 0.0
		_hp[i] = 0
		if i < _markers.size():
			_markers[i].visible = false
		i += 1
	_alive_count = 0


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
		_spawn_wave(wave)
		_wave_index += 1
	if _wave_index >= _wave_queue.size() and not _waves_done:
		_waves_done = true
		_maybe_emit_cleared()


func _spawn_wave(wave: Dictionary) -> void:
	var kind: String = str(wave.get("kind", "raider"))
	var count: int = int(wave.get("count", 1))
	var def: Dictionary = _enemy_defs.get(kind, {}) as Dictionary
	if def.is_empty():
		def = {"hp": 3, "speed": 55.0, "radius": 12.0, "damage": 8, "score": 10, "color": [0.85, 0.25, 0.2]}
	var tint: Color = _color_from_def(def)
	var n: int = 0
	while n < count:
		var slot: int = _find_free()
		if slot < 0:
			return
		var side: float = -1.0 if (_rng.randf() < 0.5) else 1.0
		_alive[slot] = 1
		_contact[slot] = 0
		_pos_x[slot] = side * _rim_x
		_pos_y[slot] = _convoy_pos.y + _rng.randf_range(-220.0, 220.0)
		_hp[slot] = int(def.get("hp", 3))
		_speed[slot] = float(def.get("speed", 55.0))
		_radius[slot] = float(def.get("radius", 12.0))
		_damage[slot] = int(def.get("damage", 8))
		_score[slot] = int(def.get("score", 10))
		_colors[slot] = tint
		_alive_count += 1
		n += 1


func _integrate(delta: float) -> void:
	var i: int = 0
	while i < CAPACITY:
		if _alive[i] == 0:
			i += 1
			continue
		var dx: float = _convoy_pos.x - _pos_x[i]
		var dy: float = _convoy_pos.y - _pos_y[i]
		var dist: float = sqrt(dx * dx + dy * dy)
		if dist > 0.001:
			_pos_x[i] += (dx / dist) * _speed[i] * delta
			_pos_y[i] += (dy / dist) * _speed[i] * delta
		if dist <= _hit_radius + _radius[i]:
			if _contact[i] == 0:
				_contact[i] = 1
				convoy_hit.emit(_damage[i])
				_retire(i)
		i += 1
	_maybe_emit_cleared()


func _maybe_emit_cleared() -> void:
	if _waves_done and _alive_count == 0 and not _cleared_emitted:
		_cleared_emitted = true
		waves_cleared.emit()


func _sync_markers() -> void:
	var i: int = 0
	while i < CAPACITY:
		var poly: Polygon2D = _markers[i]
		if _alive[i] == 0:
			if poly.visible:
				poly.visible = false
			i += 1
			continue
		poly.visible = true
		poly.position = Vector2(_pos_x[i], _pos_y[i])
		poly.color = _colors[i]
		i += 1


func _find_free() -> int:
	var i: int = 0
	while i < CAPACITY:
		if _alive[i] == 0:
			return i
		i += 1
	return -1


func _retire(slot: int) -> void:
	if _alive[slot] == 0:
		return
	_alive[slot] = 0
	_contact[slot] = 0
	_alive_count = maxi(0, _alive_count - 1)
	_markers[slot].visible = false


func _color_from_def(def: Dictionary) -> Color:
	var arr: Variant = def.get("color", [0.85, 0.25, 0.2])
	if typeof(arr) == TYPE_ARRAY:
		var a: Array = arr as Array
		if a.size() >= 3:
			return Color(float(a[0]), float(a[1]), float(a[2]), 1.0)
	return Color(0.85, 0.25, 0.2, 1.0)
