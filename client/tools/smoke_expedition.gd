extends SceneTree
## Headless smoke for the Expedition Run local vertical slice.
## Verifies balance load, scene graph, run boot signal, and a short sim tick.
##
## Prefer the wrapper (sets GODOT_BIN, captures exit code):
##   ./client/tools/run_smoke_expedition.sh
## Or directly:
##   godot --headless --path client --script res://tools/smoke_expedition.gd

const BalanceLoader := preload("res://features/expedition/balance_loader.gd")
const EXPEDITION_SCENE: String = "res://scenes/expedition_run.tscn"
const EXPECTED_STAGE_ID: String = "glass_flats_01"
const BOOT_TIMEOUT_SEC: float = 5.0
const TICK_SECONDS: float = 0.35

## Node paths that must exist under the expedition root.
const REQUIRED_NODES: Array[String] = [
	"PlayerRig",
	"PlayerRig/SquadMultiMesh",
	"PlayerRig/Muzzle",
	"PlayerRig/OneHandDrag",
	"WaveSpawner",
	"WaveSpawner/EnemyMultiMesh",
	"BulletPool",
	"CanyonTrack",
	"Gates/BoostGateLeft",
	"Gates/BoostGateRight",
	"DustParticles",
	"Camera3D",
	"HUD",
	"HUD/Root/TopBar/SquadLabel",
]


func _initialize() -> void:
	var failed: int = 0
	print("smoke: start godot=%s" % Engine.get_version_info().get("string", "?"))

	var balance_path: String = BalanceLoader.resolve_abs_path()
	print("smoke: balance_path=%s" % balance_path)
	if balance_path.is_empty() or not FileAccess.file_exists(balance_path):
		push_error("smoke: balance file missing at %s" % balance_path)
		_fail_quit(1)
		return

	var balance: Dictionary = BalanceLoader.load_balance()
	if balance.is_empty():
		push_error("smoke: balance empty")
		_fail_quit(1)
		return
	if int(balance.get("version", 0)) < 1:
		push_error("smoke: balance version missing/invalid")
		failed += 1
	if float(balance.get("fixed_hz", 0.0)) <= 0.0:
		push_error("smoke: balance fixed_hz missing")
		failed += 1

	var stage: Dictionary = BalanceLoader.get_stage(balance, EXPECTED_STAGE_ID)
	if stage.is_empty():
		push_error("smoke: stage empty for %s" % EXPECTED_STAGE_ID)
		_fail_quit(1)
		return
	for key: String in ["id", "duration_sec", "seed", "start_squad", "scroll_speed", "waves", "gates"]:
		if not stage.has(key):
			push_error("smoke: stage missing %s" % key)
			failed += 1
	if str(stage.get("id", "")) != EXPECTED_STAGE_ID:
		push_error("smoke: stage id want=%s got=%s" % [EXPECTED_STAGE_ID, stage.get("id", "")])
		failed += 1

	var packed: PackedScene = load(EXPEDITION_SCENE) as PackedScene
	if packed == null:
		push_error("smoke: failed to load PackedScene %s" % EXPEDITION_SCENE)
		_fail_quit(1)
		return

	# Instantiate under root instead of change_scene_to_file: more reliable under
	# --script SceneTree (no race with project main_scene / deferred free).
	var root_scene: Node = packed.instantiate()
	if root_scene == null:
		push_error("smoke: instantiate returned null")
		_fail_quit(1)
		return
	root.add_child(root_scene)
	# One frame so children's _ready + deferred _boot_run can schedule.
	await process_frame

	failed += _assert_nodes(root_scene)

	var started: bool = await _wait_run_started(root_scene, BOOT_TIMEOUT_SEC)
	if not started:
		push_error("smoke: run_started not received within %.1fs" % BOOT_TIMEOUT_SEC)
		failed += 1
	else:
		failed += _assert_run_live(root_scene, stage)
		failed += await _assert_sim_advances(root_scene)

	if failed > 0:
		push_error("smoke: FAILED (%d)" % failed)
		_fail_quit(1)
		return
	print(
		"smoke: OK stage=%s squad=%d duration=%d"
		% [str(stage.get("id", "")), int(stage.get("start_squad", 0)), int(stage.get("duration_sec", 0))]
	)
	quit(0)


func _assert_nodes(root_scene: Node) -> int:
	var failed: int = 0
	for path: String in REQUIRED_NODES:
		if root_scene.get_node_or_null(path) == null:
			push_error("smoke: missing node %s" % path)
			failed += 1
	# Scripts must be attached (catches empty stub scenes).
	var scripted: Dictionary = {
		".": true,
		"PlayerRig": true,
		"WaveSpawner": true,
		"BulletPool": true,
		"Gates/BoostGateLeft": true,
		"Gates/BoostGateRight": true,
		"HUD": true,
	}
	for path: String in scripted.keys():
		var node: Node = root_scene if path == "." else root_scene.get_node_or_null(path)
		if node == null:
			continue
		if node.get_script() == null:
			push_error("smoke: missing script on %s" % path)
			failed += 1
	return failed


func _wait_run_started(root_scene: Node, timeout_sec: float) -> bool:
	if root_scene.has_method("is_run_active") and bool(root_scene.call("is_run_active")):
		return true
	if not root_scene.has_signal("run_started"):
		push_error("smoke: director missing run_started signal")
		return false
	var got: Array = [false]
	var on_started: Callable = func(_stage_id: String) -> void:
		got[0] = true
	root_scene.connect("run_started", on_started)
	var deadline_msec: int = Time.get_ticks_msec() + int(timeout_sec * 1000.0)
	while not got[0] and Time.get_ticks_msec() < deadline_msec:
		# Prefer signal; also poll in case deferred boot finished before connect.
		if root_scene.has_method("is_run_active") and bool(root_scene.call("is_run_active")):
			got[0] = true
			break
		await process_frame
	if root_scene.is_connected("run_started", on_started):
		root_scene.disconnect("run_started", on_started)
	return bool(got[0])


func _assert_run_live(root_scene: Node, stage: Dictionary) -> int:
	var failed: int = 0
	if root_scene.has_method("is_run_active") and not bool(root_scene.call("is_run_active")):
		push_error("smoke: director not active after boot")
		failed += 1
	if root_scene.has_method("get_active_stage_id"):
		var sid: String = str(root_scene.call("get_active_stage_id"))
		if sid != EXPECTED_STAGE_ID:
			push_error("smoke: active stage want=%s got=%s" % [EXPECTED_STAGE_ID, sid])
			failed += 1
	var player: Node = root_scene.get_node_or_null("PlayerRig")
	if player != null and player.has_method("get_squad_count"):
		var want_squad: int = int(stage.get("start_squad", 8))
		var got_squad: int = int(player.call("get_squad_count"))
		if got_squad != want_squad:
			push_error("smoke: squad want=%d got=%d" % [want_squad, got_squad])
			failed += 1
	var spawner: Node = root_scene.get_node_or_null("WaveSpawner")
	if spawner != null and spawner.has_method("is_running"):
		if not bool(spawner.call("is_running")):
			push_error("smoke: WaveSpawner not running")
			failed += 1
	return failed


func _assert_sim_advances(root_scene: Node) -> int:
	var failed: int = 0
	if not root_scene.has_method("get_run_distance") or not root_scene.has_method("get_run_time"):
		push_error("smoke: director missing get_run_distance/get_run_time")
		return 1
	var dist0: float = float(root_scene.call("get_run_distance"))
	var time0: float = float(root_scene.call("get_run_time"))
	var deadline_msec: int = Time.get_ticks_msec() + int(TICK_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline_msec:
		await process_frame
	var dist1: float = float(root_scene.call("get_run_distance"))
	var time1: float = float(root_scene.call("get_run_time"))
	if dist1 <= dist0:
		push_error("smoke: distance did not advance (%.3f -> %.3f)" % [dist0, dist1])
		failed += 1
	if time1 <= time0:
		push_error("smoke: run_time did not advance (%.3f -> %.3f)" % [time0, time1])
		failed += 1
	print("smoke: sim tick ok dt=%.3f dd=%.3f" % [time1 - time0, dist1 - dist0])
	return failed


func _fail_quit(code: int) -> void:
	quit(code)
