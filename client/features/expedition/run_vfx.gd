class_name ExpeditionRunVfx
extends RefCounted
## Explosion burst helpers via PoolManager, plus muzzle/dust polish and Trail3D
## rig-wake setup. Call from non-hot setup / kill / fire events — not from alloc-
## free process loops beyond restart()/emitting toggles on cached nodes.
##
## PoolManager is resolved at runtime (not as a bare autoload identifier) so this
## script still compiles under `godot --script` before autoloads are registered.

const TrailUtil := preload("res://features/expedition/trail3d_util.gd")


static func _pool_manager() -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return null
	return (loop as SceneTree).root.get_node_or_null("PoolManager")


static func register_explosion_pool(pool_id: StringName) -> void:
	var pm: Node = _pool_manager()
	if pm == null:
		push_warning("ExpeditionRunVfx: PoolManager missing")
		return
	if int(pm.call("pool_size", pool_id)) > 0:
		return
	var scene: PackedScene = load("res://features/expedition/vfx_burst.tscn") as PackedScene
	if scene == null:
		push_warning("ExpeditionRunVfx: vfx_burst.tscn missing")
		return
	pm.call("register_pool", pool_id, scene, 16)


static func spawn_explosion(tree: SceneTree, pool_id: StringName, pos: Vector3) -> void:
	if tree == null:
		return
	var pm: Node = _pool_manager()
	if pm == null:
		return
	var node: Node = pm.call("acquire", pool_id) as Node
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
			var release_pm: Node = _pool_manager()
			if release_pm != null:
				release_pm.call("release", pool_id, node)
	)


## Attach a Trail3D wake under the rig when Godot 4.8+ is present; otherwise null.
static func attach_rig_wake(rig: Node3D) -> Node3D:
	if rig == null:
		return null
	var existing: Node = rig.get_node_or_null("RigWakeTrail")
	if existing != null:
		return existing as Node3D
	var trail: Node3D = TrailUtil.make_trail(
		0.28,
		0.45,
		Color(0.85, 0.62, 0.38, 0.55),
		0.18
	)
	if trail == null:
		return null
	trail.name = "RigWakeTrail"
	trail.position = Vector3(0.0, 0.05, 0.9)
	rig.add_child(trail)
	return trail


## Ensure muzzle flash has a warm burst material (safe to call once from _ready).
static func ensure_muzzle_flash(flash: GPUParticles3D) -> void:
	if flash == null:
		return
	flash.emitting = false
	flash.one_shot = true
	flash.explosiveness = 1.0
	flash.amount = maxi(flash.amount, 10)
	flash.lifetime = 0.07
	flash.local_coords = true
	flash.visibility_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	if flash.process_material == null:
		var ppm := ParticleProcessMaterial.new()
		ppm.direction = Vector3(0.0, 0.15, -1.0)
		ppm.spread = 28.0
		ppm.initial_velocity_min = 4.0
		ppm.initial_velocity_max = 9.0
		ppm.gravity = Vector3(0.0, -2.0, 0.0)
		ppm.scale_min = 0.08
		ppm.scale_max = 0.22
		ppm.color = Color(1.0, 0.72, 0.28, 1.0)
		flash.process_material = ppm
	if flash.draw_pass_1 == null:
		var mesh := SphereMesh.new()
		mesh.radius = 0.06
		mesh.height = 0.12
		flash.draw_pass_1 = mesh


## Pulse a cached muzzle GPUParticles3D. No alloc when material already set.
static func pulse_muzzle(flash: GPUParticles3D) -> void:
	if flash == null:
		return
	flash.restart()
	flash.emitting = true


## Tune canyon dust for continuous scroll feel. Call once at run boot.
static func polish_dust(dust: GPUParticles3D) -> void:
	if dust == null:
		return
	dust.amount = maxi(dust.amount, 64)
	dust.lifetime = maxf(dust.lifetime, 2.0)
	dust.visibility_aabb = AABB(Vector3(-8, -2, -40), Vector3(16, 8, 80))
	dust.emitting = true
	if dust.process_material is ParticleProcessMaterial:
		var ppm: ParticleProcessMaterial = dust.process_material as ParticleProcessMaterial
		ppm.color = Color(0.84, 0.66, 0.42, 0.5)
		ppm.scale_min = 0.18
		ppm.scale_max = 0.55
		ppm.initial_velocity_min = 0.6
		ppm.initial_velocity_max = 2.4
	if dust.draw_pass_1 == null:
		var mesh := SphereMesh.new()
		mesh.radius = 0.11
		mesh.height = 0.22
		dust.draw_pass_1 = mesh
