extends Node2D
## Oasis Outpost hub stub: building slots mirror backend/config/balance/buildings.json hub_slots.
## Conceptual layout only — no build timers or spend. Server owns economy.

signal slot_selected(slot_id: String)

## Starter slots mirrored from buildings.json hub_slots (local fallback until remote config ships).
const HUB_SLOTS: Array = [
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

const SLOT_SCALE: float = 96.0

var _slots_root: Node2D
var _status: Label
var _slot_ids: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_slots_root = get_node_or_null("Slots") as Node2D
	_status = get_node_or_null("HUD/StatusLabel") as Label
	if _slots_root == null:
		_slots_root = Node2D.new()
		_slots_root.name = "Slots"
		add_child(_slots_root)
	_build_slots(HUB_SLOTS)
	if _status != null:
		_status.text = "Outpost hub — %d slots (buildings.json)" % _slot_ids.size()


func _build_slots(slots: Array) -> void:
	for child: Node in _slots_root.get_children():
		child.queue_free()
	_slot_ids.clear()
	for entry: Variant in slots:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var data: Dictionary = entry
		var slot_id: String = str(data.get("id", ""))
		var building: String = str(data.get("building", "unknown"))
		var sx: float = float(data.get("x", 0.0)) * SLOT_SCALE
		var sy: float = float(data.get("y", 0.0)) * SLOT_SCALE
		var marker := ColorRect.new()
		marker.name = slot_id
		marker.size = Vector2(72, 72)
		marker.position = Vector2(sx - 36.0, sy - 36.0)
		marker.color = Color(0.62, 0.48, 0.28, 0.95)
		marker.mouse_filter = Control.MOUSE_FILTER_STOP
		marker.gui_input.connect(_on_slot_gui_input.bind(slot_id))
		_slots_root.add_child(marker)
		var caption := Label.new()
		caption.text = building
		caption.position = Vector2(0, 74)
		caption.add_theme_font_size_override("font_size", 14)
		marker.add_child(caption)
		_slot_ids.append(slot_id)


func _on_slot_gui_input(event: InputEvent, slot_id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		slot_selected.emit(slot_id)
		if _status != null:
			_status.text = "Selected %s (stub — no build RPC)" % slot_id
	elif event is InputEventScreenTouch and event.pressed:
		slot_selected.emit(slot_id)
		if _status != null:
			_status.text = "Selected %s (stub — no build RPC)" % slot_id


func get_slot_ids() -> PackedStringArray:
	return _slot_ids


## Replace local fallback with a payload shaped like buildings.json hub_slots.
func apply_hub_slots(slots: Array) -> void:
	_build_slots(slots)
	if _status != null:
		_status.text = "Outpost hub — %d slots (remote)" % _slot_ids.size()
