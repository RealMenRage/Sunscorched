extends SceneTree
## Headless smoke: touch HUD chrome on expedition + mini-game scenes.
## Run: godot --headless --path client --script res://tools/smoke_touch_hud.gd

const MIN_HIT := Vector2(168, 72)


func _initialize() -> void:
	var failed: int = 0
	failed += await _check_expedition()
	failed += await _check_scene(
		"res://features/minigames/convoy_defense/convoy_defense.tscn",
		[
			"HUD/Root/StatusScroll",
			"HUD/Root/StatusScroll/StatusLabel",
			"HUD/Root/PlaceButton",
			"HUD/Root/ThumbHint",
		],
		"HUD/Root/PlaceButton",
	)
	failed += await _check_scene(
		"res://features/minigames/laser_drilling/laser_drilling.tscn",
		[
			"HUD/Root/StatusScroll",
			"HUD/Root/StatusScroll/StatusLabel",
			"HUD/Root/DrillButton",
			"HUD/Root/HeatBar",
		],
		"HUD/Root/DrillButton",
	)
	failed += await _check_scene(
		"res://features/minigames/glider_run/glider_run.tscn",
		[
			"HUD/Root/StatusScroll",
			"HUD/Root/StatusScroll/StatusLabel",
			"HUD/Root/ClimbButton",
		],
		"HUD/Root/ClimbButton",
	)

	if not Input.is_emulating_touch_from_mouse():
		push_error("smoke_touch_hud: emulate_touch_from_mouse expected true in project.godot")
		failed += 1

	if failed > 0:
		push_error("smoke_touch_hud: FAILED (%d)" % failed)
		quit(1)
		return
	print("smoke_touch_hud: OK")
	quit(0)


func _check_expedition() -> int:
	var failed: int = 0
	var err: Error = change_scene_to_file("res://scenes/expedition_run.tscn")
	if err != OK:
		push_error("smoke_touch_hud: expedition scene load failed %s" % error_string(err))
		return 1
	await process_frame
	await process_frame
	await create_timer(0.25).timeout
	var root: Node = current_scene
	if root == null:
		push_error("smoke_touch_hud: expedition current_scene null")
		return 1
	for path: String in [
		"HUD/Root/PauseButton",
		"HUD/Root/EndPanel/EndScroll",
		"HUD/Root/EndPanel/EndScroll/EndLabel",
		"HUD/Root/ThumbHint",
		"HUD/Root/TopBar/SquadLabel",
	]:
		if root.get_node_or_null(path) == null:
			push_error("smoke_touch_hud: missing %s" % path)
			failed += 1
	var pause: Button = root.get_node_or_null("HUD/Root/PauseButton") as Button
	failed += _assert_min_hit(pause, "expedition PauseButton")
	var scroll: ScrollContainer = root.get_node_or_null("HUD/Root/EndPanel/EndScroll") as ScrollContainer
	if scroll == null:
		push_error("smoke_touch_hud: EndScroll missing")
		failed += 1
	elif scroll.scroll_deadzone < 8:
		push_error("smoke_touch_hud: EndScroll deadzone too small")
		failed += 1
	var squad: Label = root.get_node_or_null("HUD/Root/TopBar/SquadLabel") as Label
	if squad != null and squad.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		push_error("smoke_touch_hud: SquadLabel should IGNORE mouse/touch")
		failed += 1
	return failed


func _check_scene(scene_path: String, required: Array, button_path: String) -> int:
	var failed: int = 0
	var err: Error = change_scene_to_file(scene_path)
	if err != OK:
		push_error("smoke_touch_hud: load failed %s (%s)" % [scene_path, error_string(err)])
		return 1
	await process_frame
	await process_frame
	await create_timer(0.2).timeout
	var root: Node = current_scene
	if root == null:
		push_error("smoke_touch_hud: null scene after %s" % scene_path)
		return 1
	for path: String in required:
		if root.get_node_or_null(path) == null:
			push_error("smoke_touch_hud: missing %s in %s" % [path, scene_path])
			failed += 1
	var btn: Button = root.get_node_or_null(button_path) as Button
	failed += _assert_min_hit(btn, "%s %s" % [scene_path, button_path])
	return failed


func _assert_min_hit(btn: Button, label: String) -> int:
	if btn == null:
		push_error("smoke_touch_hud: button null (%s)" % label)
		return 1
	var mins: Vector2 = btn.custom_minimum_size
	if mins.x + 0.5 < MIN_HIT.x or mins.y + 0.5 < MIN_HIT.y:
		# Compact buttons allowed if still >= 120×72 after TouchChrome.apply_button(compact).
		if mins.x + 0.5 < 120.0 or mins.y + 0.5 < MIN_HIT.y:
			push_error("smoke_touch_hud: hit target too small on %s size=%s" % [label, mins])
			return 1
	return 0
