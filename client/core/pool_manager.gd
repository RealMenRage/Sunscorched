extends Node
## Pre-allocated object pools for bullets, enemies, VFX, and other hot-path instances.
## Acquire/release only; never instantiate or free inside _process / _physics_process.

const DEFAULT_CAPACITY: int = 64

var _pools: Dictionary = {} # StringName -> Array[Node]


func _ready() -> void:
	pass


## Register a pool. Call during load / scene enter, never from a process loop.
func register_pool(pool_id: StringName, scene: PackedScene, capacity: int = DEFAULT_CAPACITY) -> void:
	if _pools.has(pool_id):
		push_warning("PoolManager: pool already registered: %s" % String(pool_id))
		return
	var bucket: Array[Node] = []
	bucket.resize(capacity)
	for i: int in capacity:
		var instance: Node = scene.instantiate()
		instance.set_process(false)
		instance.set_physics_process(false)
		if instance is CanvasItem:
			(instance as CanvasItem).visible = false
		elif instance is Node3D:
			(instance as Node3D).visible = false
		add_child(instance)
		bucket[i] = instance
	_pools[pool_id] = bucket


## Take an idle instance. Returns null if the pool is empty or missing.
## Safe for hot paths: no allocate, no node lookup by path.
func acquire(pool_id: StringName) -> Node:
	if not _pools.has(pool_id):
		return null
	var bucket: Array = _pools[pool_id]
	for i: int in bucket.size():
		var node: Node = bucket[i]
		if node != null and not node.is_processing():
			node.set_process(true)
			node.set_physics_process(true)
			if node is CanvasItem:
				(node as CanvasItem).visible = true
			elif node is Node3D:
				(node as Node3D).visible = true
			return node
	return null


## Return an instance to its pool. Prefer this over queue_free on pooled nodes.
func release(pool_id: StringName, node: Node) -> void:
	if node == null:
		return
	node.set_process(false)
	node.set_physics_process(false)
	if node is CanvasItem:
		(node as CanvasItem).visible = false
	elif node is Node3D:
		(node as Node3D).visible = false
	# Membership is by registration; callers must pass the correct pool_id.


func pool_size(pool_id: StringName) -> int:
	if not _pools.has(pool_id):
		return 0
	return (_pools[pool_id] as Array).size()
