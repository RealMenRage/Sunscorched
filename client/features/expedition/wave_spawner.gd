extends Node3D
## Seed-driven enemy wave spawner for Expedition Run.
## Uses PoolManager.acquire/release. Never instantiate in _process / _physics_process.
## Full determinism lands with docs/plans/expedition-run.md (Phase 3).

@export var pool_id: StringName = &"expedition_enemy"
@export var spawn_interval_sec: float = 1.25
@export var max_alive: int = 64

var _seed: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _elapsed: float = 0.0
var _alive: int = 0
var _running: bool = false


func _ready() -> void:
	set_physics_process(false)


func start_run(run_seed: int) -> void:
	_seed = run_seed
	_rng.seed = run_seed
	_elapsed = 0.0
	_alive = 0
	_running = true
	set_physics_process(true)


func stop_run() -> void:
	_running = false
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	# Hot path: no allocate, no node path lookups.
	if not _running:
		return
	_elapsed += delta
	if _elapsed < spawn_interval_sec:
		return
	_elapsed = 0.0
	if _alive >= max_alive:
		return
	_spawn_one()


func _spawn_one() -> void:
	var node: Node = PoolManager.acquire(pool_id)
	if node == null:
		return
	_alive += 1
	if node is Node3D:
		var n3: Node3D = node as Node3D
		var lane: float = _rng.randf_range(-1.0, 1.0)
		n3.global_position = global_position + Vector3(lane * 4.0, 0.0, -20.0)


func notify_despawned() -> void:
	_alive = maxi(0, _alive - 1)


func alive_count() -> int:
	return _alive
