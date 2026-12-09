extends SceneTree
## Headless smoke: load balance + expedition scene, assert key nodes, quit.
## Run: godot --headless --path client --script res://tools/smoke_expedition.gd

const BalanceLoader := preload("res://features/expedition/balance_loader.gd")


func _initialize() -> void:
	var failed: int = 0
	var balance: Dictionary = BalanceLoader.load_balance()
	if balance.is_empty():
		push_error("smoke: balance empty")
		failed += 1
	var stage: Dictionary = BalanceLoader.get_stage(balance, "")
	if stage.is_empty():
		push_error("smoke: stage empty")
		failed += 1
	elif not stage.has("duration_sec"):
		push_error("smoke: stage missing duration_sec")
		failed += 1

	var err: Error = change_scene_to_file("res://scenes/expedition_run.tscn")
	if err != OK:
		push_error("smoke: change_scene failed %s" % error_string(err))
		failed += 1
		quit(1)
		return

	# Wait a couple frames for _ready / deferred boot.
	await process_frame
	await process_frame
	await create_timer(0.5).timeout

	var root: Node = current_scene
	if root == null:
		push_error("smoke: current_scene null")
		failed += 1
	else:
		for path: String in [
			"PlayerRig",
			"WaveSpawner",
			"BulletPool",
			"CanyonTrack",
			"Gates/BoostGateLeft",
			"HUD",
			"HUD/Root/PauseButton",
			"HUD/Root/EndPanel/EndScroll",
		]:
			if root.get_node_or_null(path) == null:
				push_error("smoke: missing node %s" % path)
				failed += 1

	if failed > 0:
		push_error("smoke: FAILED (%d)" % failed)
		quit(1)
		return
	print("smoke: OK stage=%s" % str(stage.get("id", "")))
	quit(0)
