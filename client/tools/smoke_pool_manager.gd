extends SceneTree
## Headless smoke: PoolManager prewarm/acquire/release/stats + MultiMesh scratch path.
## Run: godot --headless --path client --script res://tools/smoke_pool_manager.gd
## Pin: Godot 4.6.stable (MultiMesh + Packed*Array APIs stable through 4.8).
## Note: --script entrypoints cannot see autoload globals at compile time; resolve via /root.

const POOL_KEY: StringName = &"smoke_vfx"
const CAP: int = 8


func _initialize() -> void:
	var failed: int = 0
	var pm: Node = root.get_node_or_null("PoolManager")
	if pm == null:
		push_error("smoke_pool: PoolManager autoload missing at /root/PoolManager")
		quit(1)
		return

	var scene: PackedScene = load("res://features/expedition/vfx_burst.tscn") as PackedScene
	if scene == null:
		push_error("smoke_pool: vfx_burst.tscn missing")
		quit(1)
		return

	pm.call("prewarm", POOL_KEY, scene, CAP)
	if not bool(pm.call("has_pool", POOL_KEY)):
		push_error("smoke_pool: has_pool false after prewarm")
		failed += 1
	if int(pm.call("pool_size", POOL_KEY)) != CAP:
		push_error("smoke_pool: pool_size want %d got %d" % [CAP, int(pm.call("pool_size", POOL_KEY))])
		failed += 1
	if int(pm.call("available_count", POOL_KEY)) != CAP:
		push_error(
			"smoke_pool: available want %d got %d" % [CAP, int(pm.call("available_count", POOL_KEY))]
		)
		failed += 1

	var held: Array[Node] = []
	held.resize(CAP)
	for i: int in CAP:
		var n: Node = pm.call("acquire", POOL_KEY) as Node
		if n == null:
			push_error("smoke_pool: acquire returned null at %d" % i)
			failed += 1
			break
		held[i] = n

	if pm.call("acquire", POOL_KEY) != null:
		push_error("smoke_pool: acquire should be null when exhausted")
		failed += 1

	var mid_stats: Dictionary = pm.call("stats") as Dictionary
	if not mid_stats.has(POOL_KEY):
		push_error("smoke_pool: stats missing key")
		failed += 1
	else:
		var row: Dictionary = mid_stats[POOL_KEY]
		if int(row.get("in_use", -1)) != CAP:
			push_error("smoke_pool: in_use want %d got %s" % [CAP, str(row.get("in_use"))])
			failed += 1
		if int(row.get("free", -1)) != 0:
			push_error("smoke_pool: free want 0 got %s" % str(row.get("free")))
			failed += 1
		if int(row.get("peak", -1)) != CAP:
			push_error("smoke_pool: peak want %d got %s" % [CAP, str(row.get("peak"))])
			failed += 1

	for i: int in CAP:
		if held[i] != null:
			pm.call("release", POOL_KEY, held[i])

	if int(pm.call("available_count", POOL_KEY)) != CAP:
		push_error(
			"smoke_pool: after release available want %d got %d"
			% [CAP, int(pm.call("available_count", POOL_KEY))]
		)
		failed += 1

	# Double-release must not inflate free_top.
	if held[0] != null:
		pm.call("release", POOL_KEY, held[0])
	if int(pm.call("available_count", POOL_KEY)) != CAP:
		push_error("smoke_pool: double-release corrupted free count")
		failed += 1

	# MultiMesh swarm path: bullet pool + squad without full expedition scene.
	var bullets: Node = _make_scripted_mmi("res://features/expedition/bullet_pool.gd", "SmokeBulletPool")
	root.add_child(bullets)
	await process_frame
	bullets.call("start_pool")
	bullets.call("fire", Vector3(0.0, 0.5, -2.0))
	var alive: int = int(bullets.call("alive_count"))
	if alive != 1:
		push_error("smoke_pool: bullet alive want 1 got %d" % alive)
		failed += 1

	var enemy_alive: PackedByteArray = PackedByteArray()
	enemy_alive.resize(1)
	enemy_alive[0] = 0
	var enemy_x: PackedFloat32Array = PackedFloat32Array()
	enemy_x.resize(1)
	var enemy_y: PackedFloat32Array = PackedFloat32Array()
	enemy_y.resize(1)
	var enemy_z: PackedFloat32Array = PackedFloat32Array()
	enemy_z.resize(1)
	var enemy_hp: PackedInt32Array = PackedInt32Array()
	enemy_hp.resize(1)
	var enemy_radius: PackedFloat32Array = PackedFloat32Array()
	enemy_radius.resize(1)
	bullets.call(
		"step",
		0.016,
		enemy_alive, enemy_x, enemy_y, enemy_z, enemy_hp, enemy_radius, 1
	)

	var squad: Node = _make_scripted_mmi("res://features/expedition/squad_multimesh.gd", "SmokeSquad")
	root.add_child(squad)
	await process_frame
	squad.call("set_squad_count", 5)
	var squad_n: int = int(squad.call("get_squad_count"))
	if squad_n != 5:
		push_error("smoke_pool: squad count want 5 got %d" % squad_n)
		failed += 1
	var mm: MultiMesh = (squad as MultiMeshInstance3D).multimesh
	if mm == null or mm.visible_instance_count != 5:
		push_error("smoke_pool: squad visible_instance_count want 5")
		failed += 1

	if failed > 0:
		push_error("smoke_pool: FAILED (%d)" % failed)
		quit(1)
		return
	print("smoke_pool: OK capacity=%d peak=%d squad=%d bullet_alive=%d" % [CAP, CAP, squad_n, alive])
	quit(0)


func _make_scripted_mmi(script_path: String, node_name: String) -> Node:
	var script: Script = load(script_path) as Script
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.set_script(script)
	node.name = node_name
	return node
