class_name BuildingsBalanceLoader
extends RefCounted
## Loads buildings.json from the repo balance tree for the Oasis Outpost hub stub.
## Production path: server remote-config / Nakama; never hardcode costs or grant currency here.

const RELATIVE_BALANCE_PATH: String = "backend/config/balance/buildings.json"


static func load_balance() -> Dictionary:
	var abs_path: String = resolve_abs_path()
	if abs_path.is_empty() or not FileAccess.file_exists(abs_path):
		push_error("BuildingsBalanceLoader: missing %s (resolved=%s)" % [RELATIVE_BALANCE_PATH, abs_path])
		return {}
	var file: FileAccess = FileAccess.open(abs_path, FileAccess.READ)
	if file == null:
		push_error("BuildingsBalanceLoader: open failed (%s)" % FileAccess.get_open_error())
		return {}
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("BuildingsBalanceLoader: JSON root must be object")
		return {}
	return parsed as Dictionary


static func get_hub_slots(balance: Dictionary = {}) -> Array:
	var root: Dictionary = balance
	if root.is_empty():
		root = load_balance()
	var slots: Variant = root.get("hub_slots", [])
	if typeof(slots) != TYPE_ARRAY:
		push_error("BuildingsBalanceLoader: hub_slots must be array")
		return []
	return slots as Array


static func get_buildings(balance: Dictionary = {}) -> Dictionary:
	var root: Dictionary = balance
	if root.is_empty():
		root = load_balance()
	var buildings: Variant = root.get("buildings", {})
	if typeof(buildings) != TYPE_DICTIONARY:
		push_error("BuildingsBalanceLoader: buildings must be object")
		return {}
	return buildings as Dictionary


static func get_building_def(building_id: String, balance: Dictionary = {}) -> Dictionary:
	var buildings: Dictionary = get_buildings(balance)
	var entry: Variant = buildings.get(building_id, {})
	if typeof(entry) != TYPE_DICTIONARY:
		return {}
	return entry as Dictionary


## Public so smoke / diagnostics can print the path that was resolved.
static func resolve_abs_path() -> String:
	var res_root: String = ProjectSettings.globalize_path("res://").rstrip("/")
	# client/ is the project root; balance lives one level up in the monorepo.
	var repo_root: String = res_root.get_base_dir()
	var candidate: String = repo_root.path_join(RELATIVE_BALANCE_PATH)
	if FileAccess.file_exists(candidate):
		return candidate
	# Fallback if project opened from repo root by mistake.
	var alt: String = res_root.path_join(RELATIVE_BALANCE_PATH)
	if FileAccess.file_exists(alt):
		return alt
	# Last resort: walk up from cwd (headless agents sometimes chdir oddly).
	var probe: String = DirAccess.open(".").get_current_dir() if DirAccess.open(".") != null else OS.get_executable_path().get_base_dir()
	for _i: int in 4:
		var p: String = probe.path_join(RELATIVE_BALANCE_PATH)
		if FileAccess.file_exists(p):
			return p
		var parent: String = probe.get_base_dir()
		if parent == probe or parent.is_empty():
			break
		probe = parent
	return candidate
