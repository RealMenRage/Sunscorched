extends SceneTree
## Headless smoke: load convoy balance + scene, assert key nodes, quit.
## Run: godot --headless --path client --script res://tools/smoke_convoy.gd

const ConvoyBalanceLoader := preload("res://features/minigames/convoy_defense/balance_loader.gd")


func _initialize() -> void:
	var failed: int = 0
	var balance: Dictionary = ConvoyBalanceLoader.load_balance()
	if balance.is_empty():
		push_error("smoke_convoy: balance empty")
		failed += 1
	var mode: Dictionary = ConvoyBalanceLoader.get_convoy_mode(balance)
	if mode.is_empty():
		push_error("smoke_convoy: convoy mode empty")
		failed += 1
	var stub: Dictionary = ConvoyBalanceLoader.get_local_stub(mode)
	if stub.is_empty() or not stub.has("waves"):
		push_error("smoke_convoy: local_stub.waves missing")
		failed += 1
	elif (stub.get("waves") as Array).is_empty():
		push_error("smoke_convoy: waves empty")
		failed += 1

	var err: Error = change_scene_to_file("res://scenes/convoy_defense.tscn")
	if err != OK:
		push_error("smoke_convoy: change_scene failed %s" % error_string(err))
		failed += 1
		quit(1)
		return

	await process_frame
	await process_frame
	await create_timer(0.5).timeout

	var root: Node = current_scene
	if root == null:
		push_error("smoke_convoy: current_scene null")
		failed += 1
	else:
		var feature: Node = root.get_node_or_null("ConvoyDefense")
		if feature == null:
			push_error("smoke_convoy: missing ConvoyDefense instance")
			failed += 1
		else:
			for path: String in [
				"Camera2D",
				"AttackerSwarm",
				"Convoy",
				"Convoy/TurretBattery",
				"HUD/StatusLabel",
				"HUD/HPBar",
			]:
				if feature.get_node_or_null(path) == null:
					push_error("smoke_convoy: missing node %s" % path)
					failed += 1
			if feature.has_method("is_running") and not bool(feature.is_running()):
				push_error("smoke_convoy: session not running")
				failed += 1

	if failed > 0:
		push_error("smoke_convoy: FAILED (%d)" % failed)
		quit(1)
		return
	print("smoke_convoy: OK waves=%d" % (stub.get("waves") as Array).size())
	quit(0)
