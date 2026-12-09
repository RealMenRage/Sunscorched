extends Node2D
## Up to four convoy turret mounts: tap to place, drag to rotate, auto-fire.
## Projectile slots are preallocated. No heap alloc / get_node in hot loops.

const MOUNT_MAX: int = 4
const PROJECTILE_CAPACITY: int = 64

var _mount_max: int = 4
var _placed: int = 0
var _selected: int = -1
var _dragging: bool = false
var _turret_defs: Dictionary = {}
var _type_order: PackedStringArray = PackedStringArray()
var _swarm: Node # attacker_swarm.gd
var _running: bool = false
var _enemy_alive: PackedByteArray = PackedByteArray()
var _enemy_x: PackedFloat32Array = PackedFloat32Array()
var _enemy_y: PackedFloat32Array = PackedFloat32Array()
var _enemy_capacity: int = 0
var _buffers_bound: bool = false

var _filled: PackedByteArray = PackedByteArray()
var _mount_x: PackedFloat32Array = PackedFloat32Array()
var _mount_y: PackedFloat32Array = PackedFloat32Array()
var _angle: PackedFloat32Array = PackedFloat32Array()
var _range: PackedFloat32Array = PackedFloat32Array()
var _cooldown: PackedFloat32Array = PackedFloat32Array()
var _cd_left: PackedFloat32Array = PackedFloat32Array()
var _damage: PackedInt32Array = PackedInt32Array()
var _proj_speed: PackedFloat32Array = PackedFloat32Array()
var _hit_radius: PackedFloat32Array = PackedFloat32Array()

var _proj_alive: PackedByteArray = PackedByteArray()
var _proj_x: PackedFloat32Array = PackedFloat32Array()
var _proj_y: PackedFloat32Array = PackedFloat32Array()
var _proj_vx: PackedFloat32Array = PackedFloat32Array()
var _proj_vy: PackedFloat32Array = PackedFloat32Array()
var _proj_dmg: PackedInt32Array = PackedInt32Array()
var _proj_hit_r: PackedFloat32Array = PackedFloat32Array()
var _proj_alive_count: int = 0

var _mount_nodes: Array[Node2D] = []
var _barrel_nodes: Array[Polygon2D] = []
var _proj_nodes: Array[Polygon2D] = []


func _ready() -> void:
	_init_storage()
	_build_visuals()
	_clear_turrets()
	_clear_projectiles()
	set_physics_process(false)


func configure(stub: Dictionary, mount_max: int, type_order: Array) -> void:
	_turret_defs = stub.get("turrets", {}) as Dictionary
	_mount_max = clampi(mount_max, 1, MOUNT_MAX)
	_type_order = PackedStringArray()
	for entry: Variant in type_order:
		_type_order.append(str(entry))
	if _type_order.is_empty():
		_type_order = PackedStringArray(["harpoon", "arc_caster", "mortar", "flak"])
	_layout_mounts()


func bind_swarm(swarm: Node) -> void:
	_swarm = swarm
	_buffers_bound = false
	if _swarm != null and _swarm.has_method("get_enemy_buffers"):
		var buffers: Dictionary = _swarm.get_enemy_buffers()
		_enemy_alive = buffers["alive"]
		_enemy_x = buffers["x"]
		_enemy_y = buffers["y"]
		_enemy_capacity = int(buffers["capacity"])
		_buffers_bound = true


func start_session() -> void:
	_clear_turrets()
	_clear_projectiles()
	if not _buffers_bound and _swarm != null:
		bind_swarm(_swarm)
	_running = true
	set_physics_process(true)


func stop_session() -> void:
	_running = false
	set_physics_process(false)


func placed_count() -> int:
	return _placed


func mount_max() -> int:
	return _mount_max


func try_place_at(world: Vector2) -> bool:
	if not _running or _placed >= _mount_max:
		return false
	var nearest: int = _nearest_empty_mount(world, 72.0)
	if nearest < 0:
		return false
	var type_id: String = _type_order[_placed % _type_order.size()]
	var def: Dictionary = _turret_defs.get(type_id, {}) as Dictionary
	_filled[nearest] = 1
	_angle[nearest] = atan2(world.y - _mount_y[nearest], world.x - _mount_x[nearest])
	_range[nearest] = float(def.get("range", 220.0))
	_cooldown[nearest] = float(def.get("cooldown", 0.5))
	_cd_left[nearest] = 0.0
	_damage[nearest] = int(def.get("damage", 2))
	_proj_speed[nearest] = float(def.get("projectile_speed", 320.0))
	_hit_radius[nearest] = float(def.get("hit_radius", 14.0))
	_placed += 1
	_selected = nearest
	_refresh_mount_visual(nearest, type_id)
	return true


func begin_drag(world: Vector2) -> void:
	if not _running:
		return
	_selected = _nearest_filled_mount(world, 96.0)
	_dragging = _selected >= 0
	if _dragging:
		_aim_selected(world)


func update_drag(world: Vector2) -> void:
	if not _dragging or _selected < 0:
		return
	_aim_selected(world)


func end_drag() -> void:
	_dragging = false


func fixed_step(delta: float) -> void:
	if not _running:
		return
	_tick_turrets(delta)
	_tick_projectiles(delta)
	_sync_projectiles()


func _physics_process(delta: float) -> void:
	fixed_step(delta)


func _init_storage() -> void:
	_filled.resize(MOUNT_MAX)
	_mount_x.resize(MOUNT_MAX)
	_mount_y.resize(MOUNT_MAX)
	_angle.resize(MOUNT_MAX)
	_range.resize(MOUNT_MAX)
	_cooldown.resize(MOUNT_MAX)
	_cd_left.resize(MOUNT_MAX)
	_damage.resize(MOUNT_MAX)
	_proj_speed.resize(MOUNT_MAX)
	_hit_radius.resize(MOUNT_MAX)
	_proj_alive.resize(PROJECTILE_CAPACITY)
	_proj_x.resize(PROJECTILE_CAPACITY)
	_proj_y.resize(PROJECTILE_CAPACITY)
	_proj_vx.resize(PROJECTILE_CAPACITY)
	_proj_vy.resize(PROJECTILE_CAPACITY)
	_proj_dmg.resize(PROJECTILE_CAPACITY)
	_proj_hit_r.resize(PROJECTILE_CAPACITY)
	var i: int = 0
	while i < MOUNT_MAX:
		_filled[i] = 0
		_angle[i] = -PI * 0.5
		_cd_left[i] = 0.0
		i += 1
	i = 0
	while i < PROJECTILE_CAPACITY:
		_proj_alive[i] = 0
		i += 1
	_placed = 0
	_proj_alive_count = 0


func _build_visuals() -> void:
	_mount_nodes.clear()
	_barrel_nodes.clear()
	_proj_nodes.clear()
	var i: int = 0
	while i < MOUNT_MAX:
		var mount: Node2D = Node2D.new()
		var pad: Polygon2D = Polygon2D.new()
		pad.name = "Pad"
		pad.polygon = PackedVector2Array([
			Vector2(-14.0, -14.0),
			Vector2(14.0, -14.0),
			Vector2(14.0, 14.0),
			Vector2(-14.0, 14.0),
		])
		pad.color = Color(0.55, 0.45, 0.3, 0.85)
		mount.add_child(pad)
		var barrel: Polygon2D = Polygon2D.new()
		barrel.name = "Barrel"
		barrel.polygon = PackedVector2Array([
			Vector2(0.0, -5.0),
			Vector2(28.0, -3.0),
			Vector2(28.0, 3.0),
			Vector2(0.0, 5.0),
		])
		barrel.color = Color(0.75, 0.7, 0.55, 1.0)
		barrel.visible = false
		mount.add_child(barrel)
		add_child(mount)
		_mount_nodes.append(mount)
		_barrel_nodes.append(barrel)
		i += 1
	i = 0
	while i < PROJECTILE_CAPACITY:
		var shot: Polygon2D = Polygon2D.new()
		shot.polygon = PackedVector2Array([
			Vector2(-4.0, -4.0),
			Vector2(4.0, -4.0),
			Vector2(4.0, 4.0),
			Vector2(-4.0, 4.0),
		])
		shot.color = Color(1.0, 0.85, 0.35, 1.0)
		shot.visible = false
		add_child(shot)
		_proj_nodes.append(shot)
		i += 1


func _layout_mounts() -> void:
	# Relative offsets on the convoy hull (portrait top-down).
	var offsets: Array[Vector2] = [
		Vector2(-36.0, -28.0),
		Vector2(36.0, -28.0),
		Vector2(-36.0, 28.0),
		Vector2(36.0, 28.0),
	]
	var i: int = 0
	while i < MOUNT_MAX:
		_mount_x[i] = offsets[i].x
		_mount_y[i] = offsets[i].y
		_mount_nodes[i].position = offsets[i]
		_mount_nodes[i].visible = i < _mount_max
		i += 1


func _clear_turrets() -> void:
	_placed = 0
	_selected = -1
	_dragging = false
	var i: int = 0
	while i < MOUNT_MAX:
		_filled[i] = 0
		_angle[i] = -PI * 0.5
		_cd_left[i] = 0.0
		if i < _barrel_nodes.size():
			_barrel_nodes[i].visible = false
			_barrel_nodes[i].rotation = _angle[i]
		i += 1


func _clear_projectiles() -> void:
	_proj_alive_count = 0
	var i: int = 0
	while i < PROJECTILE_CAPACITY:
		_proj_alive[i] = 0
		if i < _proj_nodes.size():
			_proj_nodes[i].visible = false
		i += 1


func _aim_selected(world: Vector2) -> void:
	var mx: float = global_position.x + _mount_x[_selected]
	var my: float = global_position.y + _mount_y[_selected]
	_angle[_selected] = atan2(world.y - my, world.x - mx)
	_barrel_nodes[_selected].rotation = _angle[_selected]


func _refresh_mount_visual(slot: int, type_id: String) -> void:
	_barrel_nodes[slot].visible = true
	_barrel_nodes[slot].rotation = _angle[slot]
	match type_id:
		"arc_caster":
			_barrel_nodes[slot].color = Color(0.35, 0.75, 0.95, 1.0)
		"mortar":
			_barrel_nodes[slot].color = Color(0.9, 0.55, 0.25, 1.0)
		"flak":
			_barrel_nodes[slot].color = Color(0.7, 0.85, 0.4, 1.0)
		_:
			_barrel_nodes[slot].color = Color(0.85, 0.75, 0.45, 1.0)


func _tick_turrets(delta: float) -> void:
	if not _buffers_bound:
		return
	var i: int = 0
	while i < _mount_max:
		if _filled[i] == 0:
			i += 1
			continue
		_cd_left[i] = maxf(0.0, _cd_left[i] - delta)
		if _cd_left[i] > 0.0:
			i += 1
			continue
		var mx: float = global_position.x + _mount_x[i]
		var my: float = global_position.y + _mount_y[i]
		var target: int = _acquire_target(mx, my, _angle[i], _range[i])
		if target >= 0:
			# Soft aim assist toward acquired target while not dragging this mount.
			if not (_dragging and _selected == i):
				_angle[i] = atan2(_enemy_y[target] - my, _enemy_x[target] - mx)
				_barrel_nodes[i].rotation = _angle[i]
			_fire(i, mx, my)
			_cd_left[i] = _cooldown[i]
		i += 1


func _acquire_target(mx: float, my: float, facing: float, max_range: float) -> int:
	# Nearest in range. Facing is applied when firing / auto-aim (drag locks aim).
	var best: int = -1
	var best_d2: float = max_range * max_range
	var i: int = 0
	while i < _enemy_capacity:
		if _enemy_alive[i] == 0:
			i += 1
			continue
		var dx: float = _enemy_x[i] - mx
		var dy: float = _enemy_y[i] - my
		var d2: float = dx * dx + dy * dy
		if d2 <= best_d2:
			# Prefer targets roughly in current facing when distances are close.
			var ang: float = atan2(dy, dx)
			var delta_ang: float = absf(angle_difference(facing, ang))
			if best < 0 or d2 < best_d2 * 0.92 or delta_ang < 1.4:
				best_d2 = d2
				best = i
		i += 1
	return best


func _fire(slot: int, mx: float, my: float) -> void:
	var proj: int = _find_free_projectile()
	if proj < 0:
		return
	var c: float = cos(_angle[slot])
	var s: float = sin(_angle[slot])
	_proj_alive[proj] = 1
	_proj_x[proj] = mx + c * 24.0
	_proj_y[proj] = my + s * 24.0
	_proj_vx[proj] = c * _proj_speed[slot]
	_proj_vy[proj] = s * _proj_speed[slot]
	_proj_dmg[proj] = _damage[slot]
	_proj_hit_r[proj] = _hit_radius[slot]
	_proj_alive_count += 1


func _tick_projectiles(delta: float) -> void:
	if _swarm == null:
		return
	var i: int = 0
	while i < PROJECTILE_CAPACITY:
		if _proj_alive[i] == 0:
			i += 1
			continue
		_proj_x[i] += _proj_vx[i] * delta
		_proj_y[i] += _proj_vy[i] * delta
		if absf(_proj_x[i]) > 700.0 or absf(_proj_y[i]) > 1100.0:
			_retire_projectile(i)
			i += 1
			continue
		var hit: bool = _swarm.apply_damage_at(
			Vector2(_proj_x[i], _proj_y[i]),
			_proj_dmg[i],
			_proj_hit_r[i]
		)
		if hit:
			_retire_projectile(i)
		i += 1


func _sync_projectiles() -> void:
	var i: int = 0
	while i < PROJECTILE_CAPACITY:
		var node: Polygon2D = _proj_nodes[i]
		if _proj_alive[i] == 0:
			if node.visible:
				node.visible = false
			i += 1
			continue
		node.visible = true
		node.position = Vector2(_proj_x[i], _proj_y[i])
		i += 1


func _nearest_empty_mount(world: Vector2, max_dist: float) -> int:
	var best: int = -1
	var best_d2: float = max_dist * max_dist
	var i: int = 0
	while i < _mount_max:
		if _filled[i] != 0:
			i += 1
			continue
		var mx: float = global_position.x + _mount_x[i]
		var my: float = global_position.y + _mount_y[i]
		var dx: float = world.x - mx
		var dy: float = world.y - my
		var d2: float = dx * dx + dy * dy
		if d2 < best_d2:
			best_d2 = d2
			best = i
		i += 1
	return best


func _nearest_filled_mount(world: Vector2, max_dist: float) -> int:
	var best: int = -1
	var best_d2: float = max_dist * max_dist
	var i: int = 0
	while i < _mount_max:
		if _filled[i] == 0:
			i += 1
			continue
		var mx: float = global_position.x + _mount_x[i]
		var my: float = global_position.y + _mount_y[i]
		var dx: float = world.x - mx
		var dy: float = world.y - my
		var d2: float = dx * dx + dy * dy
		if d2 < best_d2:
			best_d2 = d2
			best = i
		i += 1
	return best


func _find_free_projectile() -> int:
	var i: int = 0
	while i < PROJECTILE_CAPACITY:
		if _proj_alive[i] == 0:
			return i
		i += 1
	return -1


func _retire_projectile(slot: int) -> void:
	if _proj_alive[slot] == 0:
		return
	_proj_alive[slot] = 0
	_proj_alive_count = maxi(0, _proj_alive_count - 1)
	_proj_nodes[slot].visible = false
