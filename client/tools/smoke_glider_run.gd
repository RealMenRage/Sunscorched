extends SceneTree
## Headless smoke: load glider_run scene, assert pools + HUD, quit.
## Run: godot --headless --path client --script res://tools/smoke_glider_run.gd


func _initialize() -> void:
	var failed: int = 0
	var err: Error = change_scene_to_file("res://features/minigames/glider_run/glider_run.tscn")
	if err != OK:
		push_error("smoke_glider: change_scene failed %s" % error_string(err))
		quit(1)
		return

	await process_frame
	await process_frame
	await create_timer(0.35).timeout

	var root: Node = current_scene
	if root == null:
		push_error("smoke_glider: current_scene null")
		failed += 1
	else:
		for path: String in ["Glider", "HazardPool", "WaterPool", "HUD/StatusLabel"]:
			if root.get_node_or_null(path) == null:
				push_error("smoke_glider: missing node %s" % path)
				failed += 1
		if root.has_method("is_running") and not root.call("is_running"):
			push_error("smoke_glider: expected running after boot")
			failed += 1

	if failed > 0:
		push_error("smoke_glider: FAILED (%d)" % failed)
		quit(1)
		return
	print("smoke_glider: OK")
	quit(0)
