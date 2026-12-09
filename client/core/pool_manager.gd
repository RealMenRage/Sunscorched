extends Node
## Autoload object pools for Node-based FX (bursts, one-shots).
## Contract matches docs/plans/perf-budgets.md:
##   prewarm(key, scene, count) → acquire(key) → release(key, node) → stats()
##
## Hot-path rules (Godot 4.6–4.8, same contract through 4.8):
## - acquire / release are O(1), no Array resize, no Dictionary insert, no instantiate/free.
## - Call prewarm only during load / scene enter — never from _process / _physics_process.
## - Swarm entities (enemies, bullets, squad) use MultiMesh + Packed*Array, not this pool.
##
## Free-list layout per pool key:
##   nodes[i]     — preallocated child Node
##   free[0..top) — stack of free indices (PackedInt32Array, fixed capacity)
##   in_use[i]    — 0 idle / 1 checked out (PackedByteArray)

const DEFAULT_CAPACITY: int = 64
const META_POOL_KEY: StringName = &"_pool_key"
const META_POOL_SLOT: StringName = &"_pool_slot"

## StringName → Dictionary{ nodes, free, free_top, in_use, in_use_count, peak, capacity }
var _pools: Dictionary = {}


## Preferred API. Pre-instantiate `count` nodes under this autoload. Setup-time only.
func prewarm(key: StringName, scene: PackedScene, count: int = DEFAULT_CAPACITY) -> void:
	if key == StringName():
		push_warning("PoolManager.prewarm: empty key")
		return
	if scene == null:
		push_warning("PoolManager.prewarm: null scene for %s" % String(key))
		return
	if count <= 0:
		push_warning("PoolManager.prewarm: count must be > 0 for %s" % String(key))
		return
	if _pools.has(key):
		push_warning("PoolManager.prewarm: pool already registered: %s" % String(key))
		return

	var nodes: Array[Node] = []
	nodes.resize(count)
	var free_stack: PackedInt32Array = PackedInt32Array()
	free_stack.resize(count)
	var in_use: PackedByteArray = PackedByteArray()
	in_use.resize(count)

	for i: int in count:
		var instance: Node = scene.instantiate()
		instance.set_meta(META_POOL_KEY, key)
		instance.set_meta(META_POOL_SLOT, i)
		_deactivate(instance)
		add_child(instance)
		nodes[i] = instance
		free_stack[i] = count - 1 - i # push high indices first so slot 0 is acquired first
		in_use[i] = 0

	_pools[key] = {
		"nodes": nodes,
		"free": free_stack,
		"free_top": count,
		"in_use": in_use,
		"in_use_count": 0,
		"peak": 0,
		"capacity": count,
	}


## Back-compat alias for prewarm. Prefer prewarm in new call sites.
func register_pool(pool_id: StringName, scene: PackedScene, capacity: int = DEFAULT_CAPACITY) -> void:
	prewarm(pool_id, scene, capacity)


## Take one idle instance. Safe for hot paths: O(1), no allocate.
## Returns null if the pool is missing or exhausted (caller must tolerate miss).
func acquire(key: StringName) -> Node:
	if not _pools.has(key):
		return null
	var pool: Dictionary = _pools[key]
	var top: int = int(pool["free_top"])
	if top <= 0:
		return null
	top -= 1
	pool["free_top"] = top
	var free_stack: PackedInt32Array = pool["free"]
	var slot: int = free_stack[top]
	var in_use: PackedByteArray = pool["in_use"]
	in_use[slot] = 1
	var in_use_count: int = int(pool["in_use_count"]) + 1
	pool["in_use_count"] = in_use_count
	if in_use_count > int(pool["peak"]):
		pool["peak"] = in_use_count
	var nodes: Array = pool["nodes"]
	var node: Node = nodes[slot]
	_activate(node)
	return node


## Return an instance to its pool. Prefer this over queue_free on pooled nodes.
## O(1). Double-release and foreign nodes are ignored with a warning.
func release(key: StringName, node: Node) -> void:
	if node == null:
		return
	if not _pools.has(key):
		push_warning("PoolManager.release: unknown pool %s" % String(key))
		return
	if not node.has_meta(META_POOL_KEY) or not node.has_meta(META_POOL_SLOT):
		push_warning("PoolManager.release: node missing pool meta")
		return
	if node.get_meta(META_POOL_KEY) != key:
		push_warning("PoolManager.release: key mismatch for %s" % String(key))
		return

	var slot: int = int(node.get_meta(META_POOL_SLOT))
	var pool: Dictionary = _pools[key]
	var in_use: PackedByteArray = pool["in_use"]
	if slot < 0 or slot >= int(pool["capacity"]):
		push_warning("PoolManager.release: bad slot %d" % slot)
		return
	if in_use[slot] == 0:
		push_warning("PoolManager.release: double-release slot %d in %s" % [slot, String(key)])
		return

	in_use[slot] = 0
	pool["in_use_count"] = int(pool["in_use_count"]) - 1
	var top: int = int(pool["free_top"])
	var free_stack: PackedInt32Array = pool["free"]
	free_stack[top] = slot
	pool["free_top"] = top + 1
	_deactivate(node)


func has_pool(key: StringName) -> bool:
	return _pools.has(key)


## Registered capacity (0 if missing).
func pool_size(key: StringName) -> int:
	if not _pools.has(key):
		return 0
	return int((_pools[key] as Dictionary)["capacity"])


## Idle instances remaining (0 if missing).
func available_count(key: StringName) -> int:
	if not _pools.has(key):
		return 0
	return int((_pools[key] as Dictionary)["free_top"])


## Debug / HUD: per-key { capacity, in_use, free, peak }. Allocates; call off hot path.
func stats() -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in _pools.keys():
		var pool: Dictionary = _pools[key]
		out[key] = {
			"capacity": int(pool["capacity"]),
			"in_use": int(pool["in_use_count"]),
			"free": int(pool["free_top"]),
			"peak": int(pool["peak"]),
		}
	return out


func _activate(node: Node) -> void:
	node.set_process(true)
	node.set_physics_process(true)
	if node is CanvasItem:
		(node as CanvasItem).visible = true
	elif node is Node3D:
		(node as Node3D).visible = true


func _deactivate(node: Node) -> void:
	node.set_process(false)
	node.set_physics_process(false)
	if node is CanvasItem:
		(node as CanvasItem).visible = false
	elif node is Node3D:
		(node as Node3D).visible = false
