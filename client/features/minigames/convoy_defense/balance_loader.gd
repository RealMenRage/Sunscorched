class_name ConvoyBalanceLoader
extends RefCounted
## Loads minigames.json for Canyon Convoy Defense local stub numbers.
## Production: server remote-config / Nakama; never hardcode magnitudes in gameplay.

const RELATIVE_BALANCE_PATH: String = "backend/config/balance/minigames.json"


static func load_balance() -> Dictionary:
	var abs_path: String = _resolve_abs_path()
	if abs_path.is_empty() or not FileAccess.file_exists(abs_path):
		push_error("ConvoyBalanceLoader: missing %s" % RELATIVE_BALANCE_PATH)
		return {}
	var file: FileAccess = FileAccess.open(abs_path, FileAccess.READ)
	if file == null:
		push_error("ConvoyBalanceLoader: open failed (%s)" % FileAccess.get_open_error())
		return {}
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("ConvoyBalanceLoader: JSON root must be object")
		return {}
	return parsed as Dictionary


static func get_convoy_mode(balance: Dictionary = {}) -> Dictionary:
	var root: Dictionary = balance
	if root.is_empty():
		root = load_balance()
	var modes: Dictionary = root.get("modes", {}) as Dictionary
	return modes.get("convoy_defense", {}) as Dictionary


static func get_local_stub(mode: Dictionary = {}) -> Dictionary:
	var convoy: Dictionary = mode
	if convoy.is_empty():
		convoy = get_convoy_mode()
	return convoy.get("local_stub", {}) as Dictionary


static func _resolve_abs_path() -> String:
	var res_root: String = ProjectSettings.globalize_path("res://").rstrip("/")
	var repo_root: String = res_root.get_base_dir()
	var candidate: String = repo_root.path_join(RELATIVE_BALANCE_PATH)
	if FileAccess.file_exists(candidate):
		return candidate
	var alt: String = res_root.path_join(RELATIVE_BALANCE_PATH)
	if FileAccess.file_exists(alt):
		return alt
	return candidate
