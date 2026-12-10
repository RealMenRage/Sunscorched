extends CharacterBody3D
## Expedition Run player rig: horizontal lane motion from OneHandDrag; squad auto-fires.
## Cache child refs in _ready. _process / _physics_process must not allocate or look up nodes.

const OneHandDragScript := preload("res://core/input/one_hand_drag.gd")
const RunVfx := preload("res://features/expedition/run_vfx.gd")

signal squad_changed(count: int)
signal gate_applied(op: int, magnitude: int)

@export var lane_half_width: float = 4.0
@export var move_lerp: float = 18.0
@export var squad_visual_path: NodePath
@export var muzzle_path: NodePath
@export var muzzle_flash_path: NodePath

var _drag: OneHandDragScript
var _target_x: float = 0.0
var _cached_position: Vector3 = Vector3.ZERO
var _squad_count: int = 8
var _max_squad: int = 120
var _fire_interval: float = 0.18
var _fire_cd: float = 0.0
var _fire_rate_mul: float = 1.0
var _overcharge_left: float = 0.0
var _shield_charges: int = 0
var _squad_visual: Node
var _muzzle: Node3D
var _muzzle_flash: GPUParticles3D
var _bullet_pool: Node
var _shot_streaks: Node
var _rig_wake: Node3D
var _sfx: Node
var _paused: bool = false


func _ready() -> void:
	_drag = get_node_or_null("OneHandDrag") as OneHandDragScript
	if _drag == null:
		_drag = OneHandDragScript.new() as OneHandDragScript
		_drag.name = "OneHandDrag"
		add_child(_drag)
	_drag.drag_updated.connect(_on_drag_updated)
	_cached_position = global_position
	_squad_visual = get_node_or_null(squad_visual_path)
	if _squad_visual == null:
		_squad_visual = get_node_or_null("SquadMultiMesh")
	_muzzle = get_node_or_null(muzzle_path) as Node3D
	if _muzzle == null:
		_muzzle = get_node_or_null("Muzzle") as Node3D
	_muzzle_flash = get_node_or_null(muzzle_flash_path) as GPUParticles3D
	if _muzzle_flash == null and _muzzle != null:
		_muzzle_flash = _muzzle.get_node_or_null("MuzzleFlash") as GPUParticles3D
	RunVfx.ensure_muzzle_flash(_muzzle_flash)
	_rig_wake = RunVfx.attach_rig_wake(self)
	# Optional SfxPool autoload — tolerate missing (tests / stripped builds).
	_sfx = get_node_or_null("/root/SfxPool")
	# CharacterBody needs a shape for optional Area gate backup.
	if get_node_or_null("CollisionShape3D") == null:
		var shape_node := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.2, 1.0, 1.6)
		shape_node.shape = box
		add_child(shape_node)


func configure_stage(start_squad: int, max_squad: int, lane_half: float, fire_interval: float) -> void:
	_max_squad = maxi(1, max_squad)
	lane_half_width = lane_half
	_fire_interval = fire_interval
	set_squad_count(start_squad)


func bind_bullet_pool(pool: Node) -> void:
	_bullet_pool = pool


func bind_shot_streaks(streaks: Node) -> void:
	_shot_streaks = streaks


func set_paused(p: bool) -> void:
	_paused = p
	if _rig_wake != null:
		_rig_wake.set("emitting", not p)


func fixed_step(delta: float) -> void:
	if _paused:
		return
	var goal_x: float = _target_x * lane_half_width
	_cached_position.x = lerpf(_cached_position.x, goal_x, clampf(move_lerp * delta, 0.0, 1.0))
	_cached_position.y = global_position.y
	_cached_position.z = global_position.z
	global_position = _cached_position
	if _overcharge_left > 0.0:
		_overcharge_left = maxf(0.0, _overcharge_left - delta)
		if _overcharge_left <= 0.0:
			_fire_rate_mul = 1.0
	_fire_cd -= delta
	if _fire_cd <= 0.0 and _squad_count > 0 and _bullet_pool != null:
		_fire_cd = _fire_interval / maxf(0.25, _fire_rate_mul)
		_fire_burst()


func _physics_process(_delta: float) -> void:
	# Motion/fire driven by RunDirector fixed step.
	pass


func apply_gate(op: int, magnitude: int) -> void:
	match op:
		0: # ADD
			set_squad_count(_squad_count + magnitude)
		1: # MUL
			set_squad_count(_squad_count * maxi(1, magnitude))
		2: # OVERCHARGE
			_fire_rate_mul = 1.5
			_overcharge_left = 10.0
		3: # SHIELD
			_shield_charges += maxi(1, magnitude)
		4: # SUB
			set_squad_count(_squad_count - magnitude)
		5: # DIV
			set_squad_count(int(floor(float(_squad_count) / float(maxi(1, magnitude)))))
		_:
			pass
	gate_applied.emit(op, magnitude)


func take_hit(amount: int = 1) -> bool:
	## Returns true if shield absorbed the hit.
	if _shield_charges > 0:
		_shield_charges = maxi(0, _shield_charges - 1)
		return true
	set_squad_count(_squad_count - maxi(1, amount))
	return false


func set_squad_count(count: int) -> void:
	_squad_count = clampi(count, 0, _max_squad)
	if _squad_visual != null and _squad_visual.has_method("set_squad_count"):
		_squad_visual.call("set_squad_count", _squad_count)
	squad_changed.emit(_squad_count)


func get_squad_count() -> int:
	return _squad_count


func get_lane_offset() -> float:
	return _target_x


func get_shield_charges() -> int:
	return _shield_charges


func _on_drag_updated(normalized_x: float) -> void:
	_target_x = normalized_x


func _fire_burst() -> void:
	if _bullet_pool == null or not _bullet_pool.has_method("fire"):
		return
	var origin: Vector3 = global_position + Vector3(0.0, 0.6, -1.2)
	if _muzzle != null:
		origin = _muzzle.global_position
	RunVfx.pulse_muzzle(_muzzle_flash)
	# Optional SFX: one pooled one-shot per burst (not per pellet); never blocks.
	if _sfx != null and _sfx.has_method("play_muzzle"):
		_sfx.call("play_muzzle")
	# Firepower scales softly with squad size without per-frame alloc.
	var shots: int = clampi(1 + _squad_count / 20, 1, 5)
	var i: int = 0
	while i < shots:
		var spread: float = float(i) - float(shots - 1) * 0.5
		var o: Vector3 = origin + Vector3(spread * 0.25, 0.0, 0.0)
		_bullet_pool.call("fire", o)
		if _shot_streaks != null and _shot_streaks.has_method("spawn"):
			_shot_streaks.call("spawn", o)
		i += 1
