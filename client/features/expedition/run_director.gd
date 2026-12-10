extends Node
## Expedition Run director: fixed 60 Hz feel, timer, gates, scoring stub.
## Owns the hot loop; child systems expose fixed_step / buffers — no alloc here.

const BalanceLoader := preload("res://features/expedition/balance_loader.gd")
const BoostGateScript := preload("res://features/expedition/boost_gate.gd")
const RunScoring := preload("res://features/expedition/run_scoring.gd")
const RunVfx := preload("res://features/expedition/run_vfx.gd")
const ShotStreaksScript := preload("res://features/expedition/shot_streaks.gd")

signal run_started(stage_id: String)
signal run_ended(stars: int, score: int, distance: float)
signal hud_tick(squad: int, time_left: float, distance: float, paused: bool)
signal boss_hud(active: bool, hp_ratio: float)

enum RunState {
	BOOT,
	RUNNING,
	BOSS,
	ENDED,
}

@export var player_path: NodePath
@export var spawner_path: NodePath
@export var bullet_pool_path: NodePath
@export var track_path: NodePath
@export var gate_left_path: NodePath
@export var gate_right_path: NodePath
@export var dust_path: NodePath
@export var shot_streaks_path: NodePath
@export var camera_juice_path: NodePath
@export var stage_id: String = ""

var _state: RunState = RunState.BOOT
var _balance: Dictionary = {}
var _stage: Dictionary = {}
var _fixed_dt: float = 1.0 / 60.0
var _accum: float = 0.0
var _run_time: float = 0.0
var _duration: float = 100.0
var _distance: float = 0.0
var _scroll_speed: float = 14.0
var _score: int = 0
var _paused: bool = false
var _stars: int = 0
var _shield_broke: bool = false
var _peak_squad: int = 8

var _player: Node
var _spawner: Node
var _bullets: Node
var _track: Node3D
var _gate_left: Node
var _gate_right: Node
var _dust: GPUParticles3D
var _shot_streaks: Node
var _juice: Node
var _gate_pairs: Array = []
var _gate_pair_index: int = 0
var _next_gate_z: float = 0.0
var _enemy_alive: PackedByteArray
var _enemy_x: PackedFloat32Array
var _enemy_y: PackedFloat32Array
var _enemy_z: PackedFloat32Array
var _enemy_hp: PackedInt32Array
var _enemy_radius: PackedFloat32Array
var _enemy_cap: int = 0
var _buffers_bound: bool = false
var _track_scroll: float = 0.0
var _explosion_pool_id: StringName = &"expedition_explosion"


func _ready() -> void:
	_player = get_node_or_null(player_path)
	_spawner = get_node_or_null(spawner_path)
	_bullets = get_node_or_null(bullet_pool_path)
	_track = get_node_or_null(track_path) as Node3D
	_gate_left = get_node_or_null(gate_left_path)
	_gate_right = get_node_or_null(gate_right_path)
	_dust = get_node_or_null(dust_path) as GPUParticles3D
	_juice = get_node_or_null(camera_juice_path)
	_shot_streaks = get_node_or_null(shot_streaks_path)
	if _shot_streaks == null:
		_shot_streaks = get_node_or_null("ShotStreaks")
	if _shot_streaks == null:
		_shot_streaks = ShotStreaksScript.new()
		_shot_streaks.name = "ShotStreaks"
		add_child(_shot_streaks)
	_balance = BalanceLoader.load_balance()
	_stage = BalanceLoader.get_stage(_balance, stage_id)
	_fixed_dt = 1.0 / maxf(1.0, float(_balance.get("fixed_hz", 60)))
	call_deferred("_boot_run")


func toggle_pause() -> void:
	if _state == RunState.ENDED:
		return
	_paused = not _paused
	if _player != null and _player.has_method("set_paused"):
		_player.call("set_paused", _paused)
	_emit_hud()


func is_paused() -> bool:
	return _paused


func get_stars() -> int:
	return _stars


func get_score() -> int:
	return _score


func is_run_active() -> bool:
	return _state == RunState.RUNNING or _state == RunState.BOSS


func get_active_stage_id() -> String:
	return str(_stage.get("id", ""))


func get_run_distance() -> float:
	return _distance


func get_run_time() -> float:
	return _run_time


func _boot_run() -> void:
	if _stage.is_empty():
		push_error("RunDirector: no stage data; check expedition.json")
		return
	_duration = float(_stage.get("duration_sec", 100))
	_scroll_speed = float(_stage.get("scroll_speed", 14.0))
	_peak_squad = int(_stage.get("start_squad", 8))
	var lane_half: float = float(_stage.get("lane_half_width", 4.0))
	var fire_iv: float = float(_stage.get("fire_interval_sec", 0.18))
	var max_squad: int = int(_stage.get("max_squad", 120))
	var seed_i: int = int(_stage.get("seed", 1))

	if _player != null and _player.has_method("configure_stage"):
		_player.call("configure_stage", _peak_squad, max_squad, lane_half, fire_iv)
	if _player != null and _player.has_method("bind_bullet_pool"):
		_player.call("bind_bullet_pool", _bullets)
	if _player != null and _player.has_method("bind_shot_streaks"):
		_player.call("bind_shot_streaks", _shot_streaks)
	if _player != null and _player.has_signal("squad_changed"):
		_player.connect("squad_changed", _on_squad_changed)

	var bullet_speed: float = float(_stage.get("bullet_speed", 42.0))
	if _bullets != null and _bullets.has_method("configure"):
		_bullets.call(
			"configure",
			bullet_speed,
			int(_stage.get("bullet_damage", 1))
		)
	if _bullets != null and _bullets.has_method("start_pool"):
		_bullets.call("start_pool")
	if _shot_streaks != null and _shot_streaks.has_method("configure"):
		_shot_streaks.call("configure", bullet_speed)

	if _spawner != null and _spawner.has_method("configure_from_balance"):
		_spawner.call("configure_from_balance", _balance, _stage)
	if _spawner != null and _spawner.has_method("start_run"):
		_spawner.call("start_run", seed_i)
	if _spawner != null and _spawner.has_signal("enemy_killed"):
		_spawner.connect("enemy_killed", _on_enemy_killed)
	if _spawner != null and _spawner.has_signal("boss_spawned"):
		_spawner.connect("boss_spawned", _on_boss_spawned)
	if _spawner != null and _spawner.has_signal("boss_defeated"):
		_spawner.connect("boss_defeated", _on_boss_defeated)

	_setup_gates()
	_bind_enemy_buffers()
	RunVfx.register_explosion_pool(_explosion_pool_id)
	RunVfx.polish_dust(_dust)

	_state = RunState.RUNNING
	_run_time = 0.0
	_distance = 0.0
	_score = 0
	_accum = 0.0
	run_started.emit(str(_stage.get("id", "")))
	Telemetry.track(&"expedition_run_start", {"stage": str(_stage.get("id", ""))})
	_emit_hud()
	set_process(true)


func _process(delta: float) -> void:
	if _state == RunState.ENDED or _state == RunState.BOOT:
		return
	if _paused:
		_emit_hud()
		return
	_accum += delta
	# Catch-up capped to avoid spiral on hitch.
	var steps: int = 0
	while _accum >= _fixed_dt and steps < 4:
		_accum -= _fixed_dt
		_fixed_tick(_fixed_dt)
		steps += 1


func _fixed_tick(dt: float) -> void:
	_run_time += dt
	_distance += _scroll_speed * dt
	_track_scroll += _scroll_speed * dt
	if _track != null:
		# Scroll canyon UVs / offset under the player (loop every 40 units).
		_track.position.z = fmod(_track_scroll, 40.0)

	if _player != null and _player.has_method("fixed_step"):
		_player.call("fixed_step", dt)

	if _shot_streaks != null and _shot_streaks.has_method("step"):
		_shot_streaks.call("step", dt)

	_update_gates()

	var kill_score: int = 0
	if _spawner != null and _spawner.has_method("fixed_step"):
		kill_score = int(_spawner.call("fixed_step", dt))
	_score += kill_score

	if _buffers_bound and _bullets != null and _bullets.has_method("step"):
		var bullet_kills: int = int(
			_bullets.call(
				"step",
				dt,
				_enemy_alive,
				_enemy_x,
				_enemy_y,
				_enemy_z,
				_enemy_hp,
				_enemy_radius,
				_enemy_cap
			)
		)
		# Score for bullet kills is emitted via spawner when hp hits 0 next integrate;
		# give a small immediate stub credit so HUD moves.
		_score += bullet_kills * 10

	_resolve_contacts()
	_check_end_conditions()
	_emit_hud()
	if _state == RunState.BOSS or _state == RunState.RUNNING:
		if _spawner != null and _spawner.has_method("boss_hp_ratio"):
			var ratio: float = float(_spawner.call("boss_hp_ratio"))
			var active: bool = _spawner.has_method("is_boss_alive") and bool(_spawner.call("is_boss_alive"))
			boss_hud.emit(active, ratio)


func _setup_gates() -> void:
	_gate_pairs = _stage.get("gates", []) as Array
	_gate_pair_index = 0
	_place_gate_pair(0)


func _place_gate_pair(index: int) -> void:
	if index >= _gate_pairs.size():
		_hide_gates()
		return
	var entry: Variant = _gate_pairs[index]
	if typeof(entry) != TYPE_DICTIONARY:
		return
	var pair: Dictionary = entry as Dictionary
	_next_gate_z = -float(pair.get("z", 20.0))
	_configure_side(_gate_left, pair.get("left", {}), 0, -2.5)
	_configure_side(_gate_right, pair.get("right", {}), 1, 2.5)


func _configure_side(gate: Node, conf_v: Variant, lane: int, x: float) -> void:
	if gate == null or typeof(conf_v) != TYPE_DICTIONARY:
		return
	var conf: Dictionary = conf_v as Dictionary
	var op_name: String = str(conf.get("op", "add"))
	var mag: int = int(conf.get("magnitude", 1))
	var op_enum: int = BoostGateScript.op_from_string(op_name)
	if gate is Node3D:
		(gate as Node3D).global_position = Vector3(x, 0.8, _next_gate_z)
	if gate.has_method("configure"):
		gate.call("configure", op_enum, mag, lane)


func _hide_gates() -> void:
	if _gate_left is Node3D:
		(_gate_left as Node3D).visible = false
	if _gate_right is Node3D:
		(_gate_right as Node3D).visible = false


func _update_gates() -> void:
	if _gate_pair_index >= _gate_pairs.size():
		return
	if _gate_left == null:
		return
	# Gates approach with scroll (move +Z toward player at z≈0).
	var gz: float = 0.0
	if _gate_left is Node3D:
		var gl: Node3D = _gate_left as Node3D
		gl.position.z += _scroll_speed * _fixed_dt * 0.35
		gz = gl.position.z
	if _gate_right is Node3D:
		(_gate_right as Node3D).position.z = gz
	if gz < -1.0:
		return
	# Crossing plane: pick lane by player x.
	var px: float = 0.0
	if _player is Node3D:
		px = (_player as Node3D).global_position.x
	var lane_half: float = float(_stage.get("lane_half_width", 4.0))
	var chosen: Node = _gate_left if px <= 0.0 else _gate_right
	if chosen != null and chosen.has_method("try_consume_at"):
		if bool(chosen.call("try_consume_at", px, lane_half)):
			_apply_gate_node(chosen)
	# Advance to next pair after crossing.
	_gate_pair_index += 1
	_place_gate_pair(_gate_pair_index)


func _apply_gate_node(gate: Node) -> void:
	if _player == null or not _player.has_method("apply_gate"):
		return
	var op_v: int = int(gate.get("op"))
	var mag_v: int = int(gate.get("magnitude"))
	_player.call("apply_gate", op_v, mag_v)
	if _juice != null and _juice.has_method("punch_gate"):
		_juice.call("punch_gate")


func _resolve_contacts() -> void:
	if _spawner == null or _player == null:
		return
	if not _spawner.has_method("collect_contact_damage"):
		return
	var px: float = 0.0
	if _player is Node3D:
		px = (_player as Node3D).global_position.x
	var hits: int = int(_spawner.call("collect_contact_damage", px, 0.9))
	if hits <= 0:
		return
	if _player.has_method("take_hit"):
		for _i: int in hits:
			var shielded: bool = bool(_player.call("take_hit", 2))
			if not shielded:
				_shield_broke = true
	if _juice != null and _juice.has_method("punch_hit"):
		_juice.call("punch_hit")


func _check_end_conditions() -> void:
	if _state == RunState.ENDED:
		return
	var squad: int = 0
	if _player != null and _player.has_method("get_squad_count"):
		squad = int(_player.call("get_squad_count"))
	if squad <= 0:
		_finish_run(false)
		return
	var boss_alive: bool = false
	if _spawner != null and _spawner.has_method("is_boss_alive"):
		boss_alive = bool(_spawner.call("is_boss_alive"))
	if _run_time >= _duration and not boss_alive:
		_finish_run(true)
		return
	# If still in boss fight past duration, keep going until boss dies or squad dies.
	if _run_time >= float(_stage.get("boss_at_sec", _duration)) and boss_alive:
		_state = RunState.BOSS


func _finish_run(survived: bool) -> void:
	_state = RunState.ENDED
	set_process(false)
	if _spawner != null and _spawner.has_method("stop_run"):
		_spawner.call("stop_run")
	if _bullets != null and _bullets.has_method("stop_pool"):
		_bullets.call("stop_pool")
	if _shot_streaks != null and _shot_streaks.has_method("stop_all"):
		_shot_streaks.call("stop_all")
	if _dust != null:
		_dust.emitting = false
	var squad: int = 0
	if _player != null and _player.has_method("get_squad_count"):
		squad = int(_player.call("get_squad_count"))
	_stars = RunScoring.compute_stars(
		survived, squad, _peak_squad, _shield_broke, _stage.get("stars", {}) as Dictionary
	)
	# Reward keys stay in JSON; client only reports stub summary (server authority later).
	var rewards: Dictionary = _stage.get("rewards", {}) as Dictionary
	Telemetry.track(&"expedition_run_end", {
		"stars": _stars,
		"score": _score,
		"distance": int(_distance),
		"reward_keys": rewards.keys(),
	})
	run_ended.emit(_stars, _score, _distance)
	_emit_hud()


func _on_squad_changed(count: int) -> void:
	_peak_squad = maxi(_peak_squad, count)


func _on_enemy_killed(world_pos: Vector3, score: int) -> void:
	_score += score
	RunVfx.spawn_explosion(get_tree(), _explosion_pool_id, world_pos)
	if _juice != null and _juice.has_method("punch_kill"):
		_juice.call("punch_kill")


func _on_boss_spawned() -> void:
	_state = RunState.BOSS
	boss_hud.emit(true, 1.0)
	if _juice != null and _juice.has_method("add_trauma"):
		_juice.call("add_trauma", 0.45)


func _on_boss_defeated() -> void:
	boss_hud.emit(false, 0.0)
	_finish_run(true)


func _emit_hud() -> void:
	var squad: int = 0
	if _player != null and _player.has_method("get_squad_count"):
		squad = int(_player.call("get_squad_count"))
	var time_left: float = maxf(0.0, _duration - _run_time)
	hud_tick.emit(squad, time_left, _distance, _paused)


func _bind_enemy_buffers() -> void:
	if _spawner == null or not _spawner.has_method("get_enemy_buffers"):
		return
	var buf: Dictionary = _spawner.call("get_enemy_buffers") as Dictionary
	_enemy_alive = buf["alive"] as PackedByteArray
	_enemy_x = buf["x"] as PackedFloat32Array
	_enemy_y = buf["y"] as PackedFloat32Array
	_enemy_z = buf["z"] as PackedFloat32Array
	_enemy_hp = buf["hp"] as PackedInt32Array
	_enemy_radius = buf["radius"] as PackedFloat32Array
	_enemy_cap = int(buf["capacity"])
	_buffers_bound = true

