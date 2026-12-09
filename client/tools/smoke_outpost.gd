extends SceneTree
## Headless smoke: load outpost hub, assert slots + HUD, select one pad, quit.
## Run: godot --headless --path client --script res://tools/smoke_outpost.gd

const HUB_SCENE: String = "res://scenes/outpost_hub.tscn"


func _initialize() -> void:
	var failed: int = 0
	var err: Error = change_scene_to_file(HUB_SCENE)
	if err != OK:
		push_error("smoke_outpost: change_scene failed %s" % error_string(err))
		quit(1)
		return

	await process_frame
	await process_frame
	await create_timer(0.35).timeout

	var root: Node = current_scene
	if root == null:
		push_error("smoke_outpost: current_scene null")
		quit(1)
		return

	var hub: Node = root.get_node_or_null("OutpostHub")
	if hub == null:
		push_error("smoke_outpost: missing OutpostHub")
		quit(1)
		return

	for path: String in [
		"World/Slots",
		"World/OasisGlow",
		"HeatHazeLayer/HeatHaze",
		"HUD/TopBar/StatusLabel",
		"HUD/DetailPanel/DetailTitle",
		"HUD/DetailPanel/DetailBody",
	]:
		if hub.get_node_or_null(path) == null:
			push_error("smoke_outpost: missing node %s" % path)
			failed += 1

	if not hub.has_method("get_slot_ids"):
		push_error("smoke_outpost: get_slot_ids missing")
		failed += 1
	else:
		var ids: PackedStringArray = hub.call("get_slot_ids")
		if ids.size() < 10:
			push_error("smoke_outpost: expected >=10 slots, got %d" % ids.size())
			failed += 1
		elif not ids.has("slot_citadel"):
			push_error("smoke_outpost: slot_citadel missing")
			failed += 1

	if hub.has_method("select_slot_by_id") and hub.has_method("get_slot_ids"):
		var ids2: PackedStringArray = hub.call("get_slot_ids")
		if ids2.size() > 0:
			var ok: bool = bool(hub.call("select_slot_by_id", ids2[0]))
			if not ok:
				push_error("smoke_outpost: select_slot_by_id failed")
				failed += 1
			await process_frame
			if hub.has_method("get_selected_slot_id"):
				var selected: String = str(hub.call("get_selected_slot_id"))
				if selected != ids2[0]:
					push_error("smoke_outpost: selection mismatch got=%s" % selected)
					failed += 1

	# Authority guard: hub script must not expose fake grant helpers.
	for banned: String in ["grant_resources", "add_scrap", "add_water", "spend_local"]:
		if hub.has_method(banned):
			push_error("smoke_outpost: forbidden economy helper %s" % banned)
			failed += 1

	if failed > 0:
		push_error("smoke_outpost: FAILED (%d)" % failed)
		quit(1)
		return
	print("smoke_outpost: OK slots=%d" % int(hub.call("get_slot_ids").size()))
	quit(0)
