extends Node2D
## Oasis Outpost hub: building slots from backend/config/balance/buildings.json (hub_slots + defs).
## Layout + inspect only — no build timers, spend, or client-side grants. Server owns economy.

signal slot_selected(slot_id: String)

const BuildingsBalanceLoader := preload("res://features/outpost/balance_loader.gd")

## Emergency layout if buildings.json cannot be resolved (dev machines / odd cwd). Prefer JSON.
const FALLBACK_HUB_SLOTS: Array = [
	{"id": "slot_citadel", "building": "command_citadel", "x": 0.0, "y": 0.0},
	{"id": "slot_wall", "building": "outpost_wall", "x": 0.0, "y": -2.0},
	{"id": "slot_condenser", "building": "water_condenser", "x": -2.0, "y": 1.0},
	{"id": "slot_barracks_a", "building": "barracks_bruiser", "x": 2.0, "y": 1.0},
	{"id": "slot_barracks_b", "building": "barracks_sharpshooter", "x": 3.0, "y": 0.0},
	{"id": "slot_barracks_c", "building": "barracks_artillery", "x": 2.0, "y": -1.0},
	{"id": "slot_tech", "building": "tech_lab", "x": -3.0, "y": 0.0},
	{"id": "slot_medbay", "building": "oasis_med_bay", "x": -2.0, "y": -1.0},
	{"id": "slot_arcade", "building": "arcade_hall", "x": 0.0, "y": 2.0},
	{"id": "slot_garage", "building": "caravan_garage", "x": 1.0, "y": 2.0},
]

## Placeholder level until outpost persistence / server state ships.
const PLACEHOLDER_LEVEL: int = 1

const SLOT_SCALE: float = 96.0
const SLOT_SIZE: Vector2 = Vector2(76, 76)
const IDLE_BOB_X: float = 2.2
const IDLE_BOB_Y: float = 3.4
const IDLE_SPEED: float = 1.35

const COLOR_SLOT: Color = Color(0.58, 0.42, 0.24, 0.96)
const COLOR_SLOT_HOVER: Color = Color(0.78, 0.58, 0.32, 1.0)
const COLOR_SLOT_SELECTED: Color = Color(0.92, 0.72, 0.38, 1.0)
const COLOR_BORDER: Color = Color(0.95, 0.82, 0.48, 0.0)
const COLOR_BORDER_ON: Color = Color(0.98, 0.88, 0.52, 0.95)

var _slots_root: Node2D
var _status: Label
var _detail_title: Label
var _detail_body: Label
var _oasis_glow: CanvasItem
var _balance: Dictionary = {}
var _building_defs: Dictionary = {}
var _balance_source: String = "fallback"
var _slot_ids: PackedStringArray = PackedStringArray()
var _slot_nodes: Array[Node2D] = []
var _slot_base_pos: PackedVector2Array = PackedVector2Array()
var _slot_bodies: Array[ColorRect] = []
var _slot_borders: Array[ColorRect] = []
var _slot_buildings: PackedStringArray = PackedStringArray()
var _slot_levels: PackedInt32Array = PackedInt32Array()
var _selected_index: int = -1
var _hover_index: int = -1
var _idle_t: float = 0.0
var _select_tween: Tween


func _ready() -> void:
	_slots_root = get_node_or_null("World/Slots") as Node2D
	if _slots_root == null:
		_slots_root = get_node_or_null("Slots") as Node2D
	_status = get_node_or_null("HUD/TopBar/StatusLabel") as Label
	if _status == null:
		_status = get_node_or_null("HUD/StatusLabel") as Label
	_detail_title = get_node_or_null("HUD/DetailPanel/DetailTitle") as Label
	_detail_body = get_node_or_null("HUD/DetailPanel/DetailBody") as Label
	_oasis_glow = get_node_or_null("World/OasisGlow") as CanvasItem
	if _slots_root == null:
		_slots_root = Node2D.new()
		_slots_root.name = "Slots"
		var world: Node = get_node_or_null("World")
		if world != null:
			world.add_child(_slots_root)
		else:
			add_child(_slots_root)
	_boot_from_balance()
	if _oasis_glow != null:
		_start_oasis_idle()
	var hint: CanvasItem = get_node_or_null("HUD/ThumbHint") as CanvasItem
	if hint != null:
		get_tree().create_timer(3.2).timeout.connect(func() -> void:
			if is_instance_valid(hint):
				hint.visible = false
		)


func _process(delta: float) -> void:
	_idle_t += delta
	var count: int = _slot_nodes.size()
	for i: int in count:
		var node: Node2D = _slot_nodes[i]
		if node == null or not is_instance_valid(node):
			continue
		var phase: float = _idle_t * IDLE_SPEED + float(i) * 0.55
		var bob: Vector2 = Vector2(sin(phase) * IDLE_BOB_X, cos(phase * 0.85) * IDLE_BOB_Y)
		node.position = _slot_base_pos[i] + bob


func _boot_from_balance() -> void:
	_balance = BuildingsBalanceLoader.load_balance()
	_building_defs = BuildingsBalanceLoader.get_buildings(_balance)
	var slots: Array = BuildingsBalanceLoader.get_hub_slots(_balance)
	if slots.is_empty():
		_balance_source = "fallback"
		slots = FALLBACK_HUB_SLOTS
		push_warning("OutpostHub: buildings.json hub_slots empty; using FALLBACK_HUB_SLOTS")
	else:
		_balance_source = "buildings.json"
	_build_slots(slots)
	_set_status("Oasis Outpost — %d slots from %s" % [_slot_ids.size(), _balance_source])
	_set_detail(
		"Select a pad",
		"Names + levels from buildings.json. Levels are placeholders until server outpost state. No local grants."
	)


func _build_slots(slots: Array) -> void:
	for child: Node in _slots_root.get_children():
		child.queue_free()
	_slot_ids.clear()
	_slot_nodes.clear()
	_slot_base_pos = PackedVector2Array()
	_slot_bodies.clear()
	_slot_borders.clear()
	_slot_buildings.clear()
	_slot_levels = PackedInt32Array()
	_selected_index = -1
	_hover_index = -1
	var index: int = 0
	for entry: Variant in slots:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var data: Dictionary = entry
		var slot_id: String = str(data.get("id", ""))
		var building: String = str(data.get("building", "unknown"))
		var level: int = PLACEHOLDER_LEVEL
		if data.has("level"):
			level = int(data.get("level", PLACEHOLDER_LEVEL))
		var sx: float = float(data.get("x", 0.0)) * SLOT_SCALE
		var sy: float = float(data.get("y", 0.0)) * SLOT_SCALE
		var marker := Node2D.new()
		marker.name = slot_id
		marker.position = Vector2(sx, sy)
		_slots_root.add_child(marker)

		var border := ColorRect.new()
		border.name = "Border"
		border.size = SLOT_SIZE + Vector2(8, 8)
		border.position = -(SLOT_SIZE + Vector2(8, 8)) * 0.5
		border.color = COLOR_BORDER
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.add_child(border)

		var body := ColorRect.new()
		body.name = "Body"
		body.size = SLOT_SIZE
		body.position = -SLOT_SIZE * 0.5
		body.color = COLOR_SLOT
		body.mouse_filter = Control.MOUSE_FILTER_STOP
		body.gui_input.connect(_on_slot_gui_input.bind(index, slot_id))
		body.mouse_entered.connect(_on_slot_hover.bind(index, true))
		body.mouse_exited.connect(_on_slot_hover.bind(index, false))
		marker.add_child(body)

		var level_badge := Label.new()
		level_badge.name = "LevelBadge"
		level_badge.text = "Lv %d" % level
		level_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		level_badge.position = Vector2(-36, -SLOT_SIZE.y * 0.5 - 22.0)
		level_badge.size = Vector2(72, 20)
		level_badge.add_theme_font_size_override("font_size", 14)
		level_badge.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72, 1.0))
		level_badge.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.04, 0.95))
		level_badge.add_theme_constant_override("outline_size", 4)
		level_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.add_child(level_badge)

		var caption := Label.new()
		caption.name = "Caption"
		caption.text = _title_for(building)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.position = Vector2(-54, SLOT_SIZE.y * 0.5 + 6.0)
		caption.size = Vector2(108, 44)
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.add_theme_font_size_override("font_size", 13)
		caption.add_theme_color_override("font_color", Color(0.98, 0.93, 0.82, 1.0))
		caption.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.04, 0.9))
		caption.add_theme_constant_override("outline_size", 4)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.add_child(caption)

		_slot_ids.append(slot_id)
		_slot_nodes.append(marker)
		_slot_base_pos.append(Vector2(sx, sy))
		_slot_bodies.append(body)
		_slot_borders.append(border)
		_slot_buildings.append(building)
		_slot_levels.append(level)
		index += 1


func _on_slot_hover(index: int, entered: bool) -> void:
	if index < 0 or index >= _slot_bodies.size():
		return
	if entered:
		_hover_index = index
	elif _hover_index == index:
		_hover_index = -1
	_refresh_slot_visual(index)


func _on_slot_gui_input(event: InputEvent, index: int, slot_id: String) -> void:
	var pressed: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		pressed = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		pressed = st.pressed
	if not pressed:
		return
	_select_slot(index, slot_id)


func _select_slot(index: int, slot_id: String) -> void:
	var prev: int = _selected_index
	_selected_index = index
	if prev >= 0:
		_refresh_slot_visual(prev)
	_refresh_slot_visual(index)
	_pulse_slot(index)
	slot_selected.emit(slot_id)
	var building: String = _slot_buildings[index] if index < _slot_buildings.size() else "unknown"
	var level: int = _slot_levels[index] if index < _slot_levels.size() else PLACEHOLDER_LEVEL
	var title: String = _title_for(building)
	_set_status("Inspect %s — no build RPC / no local grants" % slot_id)
	_set_detail(title, _inspect_body(slot_id, building, level))


func _inspect_body(slot_id: String, building_id: String, level: int) -> String:
	var def: Dictionary = BuildingsBalanceLoader.get_building_def(building_id, _balance)
	if def.is_empty() and _building_defs.has(building_id):
		var raw: Variant = _building_defs.get(building_id, {})
		if typeof(raw) == TYPE_DICTIONARY:
			def = raw as Dictionary
	var max_level: int = int(def.get("max_level", 0))
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Pad %s · id %s" % [slot_id, building_id])
	lines.append("Level %d (placeholder) / max %s" % [level, str(max_level) if max_level > 0 else "?"])
	if def.has("t0_seconds"):
		lines.append("Build t0: %ss (server timer; display only)" % str(def.get("t0_seconds")))
	if def.has("min_citadel"):
		lines.append("Requires Command Citadel Lv %s" % str(def.get("min_citadel")))
	if def.has("troop_type"):
		lines.append("Trains: %s" % str(def.get("troop_type")).replace("_", " "))
	lines.append("Upgrade intents are server RPCs. Client never grants currency.")
	return "\n".join(lines)


func _pulse_slot(index: int) -> void:
	if index < 0 or index >= _slot_nodes.size():
		return
	var node: Node2D = _slot_nodes[index]
	if node == null:
		return
	if _select_tween != null and _select_tween.is_valid():
		_select_tween.kill()
	node.scale = Vector2.ONE
	_select_tween = create_tween()
	_select_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_select_tween.tween_property(node, "scale", Vector2(1.12, 1.12), 0.12)
	_select_tween.tween_property(node, "scale", Vector2.ONE, 0.18)


func _refresh_slot_visual(index: int) -> void:
	if index < 0 or index >= _slot_bodies.size():
		return
	var body: ColorRect = _slot_bodies[index]
	var border: ColorRect = _slot_borders[index]
	if body == null or border == null:
		return
	var selected: bool = index == _selected_index
	var hovered: bool = index == _hover_index
	if selected:
		body.color = COLOR_SLOT_SELECTED
		border.color = COLOR_BORDER_ON
	elif hovered:
		body.color = COLOR_SLOT_HOVER
		border.color = Color(COLOR_BORDER_ON.r, COLOR_BORDER_ON.g, COLOR_BORDER_ON.b, 0.45)
	else:
		body.color = COLOR_SLOT
		border.color = COLOR_BORDER


func _start_oasis_idle() -> void:
	if _oasis_glow == null:
		return
	var tween: Tween = create_tween()
	tween.set_loops()
	tween.tween_property(_oasis_glow, "modulate:a", 0.55, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_oasis_glow, "modulate:a", 0.28, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _title_for(building_id: String) -> String:
	var def: Dictionary = BuildingsBalanceLoader.get_building_def(building_id, _balance)
	if not def.is_empty() and def.has("name"):
		return str(def.get("name"))
	if _building_defs.has(building_id):
		var raw: Variant = _building_defs.get(building_id, {})
		if typeof(raw) == TYPE_DICTIONARY and (raw as Dictionary).has("name"):
			return str((raw as Dictionary).get("name"))
	return building_id.replace("_", " ").capitalize()


func _set_status(text: String) -> void:
	if _status != null:
		_status.text = text


func _set_detail(title: String, body: String) -> void:
	if _detail_title != null:
		_detail_title.text = title
	if _detail_body != null:
		_detail_body.text = body


func get_slot_ids() -> PackedStringArray:
	return _slot_ids


func get_selected_slot_id() -> String:
	if _selected_index < 0 or _selected_index >= _slot_ids.size():
		return ""
	return _slot_ids[_selected_index]


func get_balance_source() -> String:
	return _balance_source


func get_building_id_for_slot(slot_id: String) -> String:
	for i: int in _slot_ids.size():
		if _slot_ids[i] == slot_id:
			return _slot_buildings[i]
	return ""


func get_placeholder_level_for_slot(slot_id: String) -> int:
	for i: int in _slot_ids.size():
		if _slot_ids[i] == slot_id:
			return int(_slot_levels[i])
	return PLACEHOLDER_LEVEL


func get_inspect_title() -> String:
	if _detail_title == null:
		return ""
	return _detail_title.text


func get_inspect_body() -> String:
	if _detail_body == null:
		return ""
	return _detail_body.text


## Public select path for smoke / UI wiring (still no economy side effects).
func select_slot_by_id(slot_id: String) -> bool:
	var index: int = -1
	for i: int in _slot_ids.size():
		if _slot_ids[i] == slot_id:
			index = i
			break
	if index < 0:
		return false
	_select_slot(index, slot_id)
	return true


## Replace layout with a payload shaped like buildings.json hub_slots (remote config later).
func apply_hub_slots(slots: Array) -> void:
	_balance_source = "remote"
	_build_slots(slots)
	_set_status("Oasis Outpost — %d slots (remote layout)" % _slot_ids.size())
	_set_detail("Select a pad", "Remote hub_slots applied. Economy still server-authoritative.")
