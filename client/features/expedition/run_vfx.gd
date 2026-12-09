class_name ExpeditionRunVfx
extends RefCounted
## Explosion burst helpers via PoolManager. Call from non-hot setup / kill events.


static func register_explosion_pool(pool_id: StringName) -> void:
	if PoolManager.pool_size(pool_id) > 0:
		return
	var scene: PackedScene = load("res://features/expedition/vfx_burst.tscn") as PackedScene
	if scene == null:
		push_warning("ExpeditionRunVfx: vfx_burst.tscn missing")
		return
	PoolManager.register_pool(pool_id, scene, 16)


static func spawn_explosion(tree: SceneTree, pool_id: StringName, pos: Vector3) -> void:
	if tree == null:
		return
	var node: Node = PoolManager.acquire(pool_id)
	if node == null:
		return
	if node is Node3D:
		(node as Node3D).global_position = pos
	if node.get_child_count() > 0:
		var parts: GPUParticles3D = node.get_child(0) as GPUParticles3D
		if parts != null:
			parts.restart()
			parts.emitting = true
	tree.create_timer(0.4).timeout.connect(
		func() -> void:
			PoolManager.release(pool_id, node)
	)
