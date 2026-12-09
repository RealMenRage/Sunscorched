extends SceneTree
## Headless play tick: place turrets, advance a few seconds, assert HP/score path.
## Run: godot --headless --path client --script res://tools/smoke_convoy_play.gd


func _initialize() -> void:
	var failed: int = 0
	var err: Error = change_scene_to_file("res://scenes/convoy_defense.tscn")
	if err != OK:
		push_error("smoke_convoy_play: scene load failed")
		quit(1)
		return

	await process_frame
	await process_frame

	var root: Node = current_scene
	var feature: Node = root.get_node_or_null("ConvoyDefense") if root else null
	if feature == null:
		push_error("smoke_convoy_play: missing feature root")
		quit(1)
		return

	var battery: Node = feature.get_node_or_null("Convoy/TurretBattery")
	var convoy: Node2D = feature.get_node_or_null("Convoy") as Node2D
	if battery == null or convoy == null:
		push_error("smoke_convoy_play: missing battery/convoy")
		quit(1)
		return

	# Place on all four mounts (local offsets match turret_battery layout).
	var offsets: Array[Vector2] = [
		Vector2(-36.0, -28.0),
		Vector2(36.0, -28.0),
		Vector2(-36.0, 28.0),
		Vector2(36.0, 28.0),
	]
	for off: Vector2 in offsets:
		var world: Vector2 = convoy.global_position + off
		if battery.has_method("try_place_at"):
			battery.try_place_at(world)

	if battery.has_method("placed_count") and int(battery.placed_count()) < 4:
		push_error("smoke_convoy_play: expected 4 mounts placed, got %s" % str(battery.placed_count()))
		failed += 1

	# Aim outward and let waves + auto-fire run.
	if battery.has_method("begin_drag") and battery.has_method("update_drag") and battery.has_method("end_drag"):
		battery.begin_drag(convoy.global_position + Vector2(200.0, -40.0))
		battery.update_drag(convoy.global_position + Vector2(220.0, -80.0))
		battery.end_drag()

	await create_timer(5.0).timeout

	if feature.has_method("get_convoy_hp") and int(feature.get_convoy_hp()) < 0:
		push_error("smoke_convoy_play: HP negative")
		failed += 1
	if feature.has_method("get_score") and int(feature.get_score()) < 0:
		push_error("smoke_convoy_play: score negative")
		failed += 1
	if feature.has_method("get_score") and int(feature.get_score()) <= 0:
		push_error("smoke_convoy_play: expected some score from combat")
		failed += 1

	if failed > 0:
		push_error("smoke_convoy_play: FAILED (%d)" % failed)
		quit(1)
		return
	print(
		"smoke_convoy_play: OK hp=%s score=%s running=%s"
		% [
			str(feature.get_convoy_hp()) if feature.has_method("get_convoy_hp") else "?",
			str(feature.get_score()) if feature.has_method("get_score") else "?",
			str(feature.is_running()) if feature.has_method("is_running") else "?",
		]
	)
	quit(0)
