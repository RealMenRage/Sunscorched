extends SceneTree
## Headless smoke: load outpost hub from buildings.json, assert slots + inspect, quit.
## Run: godot --headless --path client --script res://tools/smoke_outpost.gd

const HUB_SCENE: String = "res://scenes/outpost_hub.tscn"
const BuildingsBalanceLoader := preload("res://features/outpost/balance_loader.gd")


func _initialize() -> void:
	var failed: int = 0
	var balance_path: String = BuildingsBalanceLoader.resolve_abs_path()
	if balance_path.is_empty() or not FileAccess.file_exists(balance_path):
		push_error("smoke_outpost: buildings.json not found at %s" % balance_path)
		quit(1)
		return
	var balance: Dictionary = BuildingsBalanceLoader.load_balance()
	if balance.is_empty():
		push_error("smoke_outpost: buildings.json parse empty")
		quit(1)
		return
	var expected_slots: Array = BuildingsBalanceLoader.get_hub_slots(balance)
	if expected_slots.size() < 10:
		push_error("smoke_outpost: hub_slots size %d < 10" % expected_slots.size())
		quit(1)
		return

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

	if hub.has_method("get_balance_source"):
		var source: String = str(hub.call("get_balance_source"))
		if source != "buildings.json":
			push_error("smoke_outpost: balance_source=%s want buildings.json" % source)
			failed += 1
	else:
		push_error("smoke_outpost: get_balance_source missing")
		failed += 1

	if not hub.has_method("get_slot_ids"):
		push_error("smoke_outpost: get_slot_ids missing")
		failed += 1
	else:
		var ids: PackedStringArray = hub.call("get_slot_ids")
		if ids.size() != expected_slots.size():
			push_error("smoke_outpost: slot count %d != hub_slots %d" % [ids.size(), expected_slots.size()])
			failed += 1
		elif not ids.has("slot_citadel"):
			push_error("smoke_outpost: slot_citadel missing")
			failed += 1
		else:
			# Captions should use building def names from JSON.
			var citadel: Node = hub.get_node_or_null("World/Slots/slot_citadel/Caption")
			if citadel is Label:
				var caption: String = (citadel as Label).text
				if caption.find("Command Citadel") < 0:
					push_error("smoke_outpost: citadel caption missing name, got=%s" % caption)
					failed += 1
			else:
				push_error("smoke_outpost: slot_citadel Caption missing")
				failed += 1
			var level_badge: Node = hub.get_node_or_null("World/Slots/slot_citadel/LevelBadge")
			if level_badge is Label:
				var badge: String = (level_badge as Label).text
				if badge.find("Lv ") < 0:
					push_error("smoke_outpost: level badge missing Lv, got=%s" % badge)
					failed += 1
			else:
				push_error("smoke_outpost: LevelBadge missing")
				failed += 1

	if hub.has_method("select_slot_by_id") and hub.has_method("get_slot_ids"):
		var ids2: PackedStringArray = hub.call("get_slot_ids")
		if ids2.size() > 0:
			var ok: bool = bool(hub.call("select_slot_by_id", "slot_citadel"))
			if not ok:
				push_error("smoke_outpost: select_slot_by_id failed")
				failed += 1
			await process_frame
			if hub.has_method("get_selected_slot_id"):
				var selected: String = str(hub.call("get_selected_slot_id"))
				if selected != "slot_citadel":
					push_error("smoke_outpost: selection mismatch got=%s" % selected)
					failed += 1
			if hub.has_method("get_inspect_title"):
				var title: String = str(hub.call("get_inspect_title"))
				if title.find("Command Citadel") < 0:
					push_error("smoke_outpost: inspect title missing name, got=%s" % title)
					failed += 1
			if hub.has_method("get_inspect_body"):
				var body: String = str(hub.call("get_inspect_body"))
				if body.find("placeholder") < 0 and body.find("Level") < 0:
					push_error("smoke_outpost: inspect body missing level placeholder, got=%s" % body)
					failed += 1
				if body.to_lower().find("grant") < 0:
					# Body should remind that client never grants — soft check via wording.
					push_error("smoke_outpost: inspect body should mention grants policy")
					failed += 1

	# Authority guard: hub script must not expose fake grant helpers.
	for banned: String in ["grant_resources", "add_scrap", "add_water", "spend_local", "add_alloy", "grant_currency"]:
		if hub.has_method(banned):
			push_error("smoke_outpost: forbidden economy helper %s" % banned)
			failed += 1

	if failed > 0:
		push_error("smoke_outpost: FAILED (%d)" % failed)
		quit(1)
		return
	print("smoke_outpost: OK slots=%d source=buildings.json path=%s" % [
		int(hub.call("get_slot_ids").size()),
		balance_path,
	])
	quit(0)
