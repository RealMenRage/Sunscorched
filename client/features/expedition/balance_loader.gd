class_name ExpeditionBalanceLoader
extends RefCounted
## Loads expedition.json from the repo balance tree for local play.
## Production path: server remote-config / Nakama; never hardcode magnitudes here.

const RELATIVE_BALANCE_PATH: String = "backend/config/balance/expedition.json"


static func load_balance() -> Dictionary:
	var abs_path: String = _resolve_abs_path()
	if abs_path.is_empty() or not FileAccess.file_exists(abs_path):
		push_error("ExpeditionBalanceLoader: missing %s" % RELATIVE_BALANCE_PATH)
		return {}
	var file: FileAccess = FileAccess.open(abs_path, FileAccess.READ)
	if file == null:
		push_error("ExpeditionBalanceLoader: open failed (%s)" % FileAccess.get_open_error())
		return {}
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("ExpeditionBalanceLoader: JSON root must be object")
		return {}
	return parsed as Dictionary


static func get_stage(balance: Dictionary, stage_id: String = "") -> Dictionary:
	if balance.is_empty():
		return {}
	var stages: Array = balance.get("stages", []) as Array
	var want: String = stage_id
	if want.is_empty():
		want = str(balance.get("default_stage_id", ""))
	for entry: Variant in stages:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var stage: Dictionary = entry as Dictionary
		if str(stage.get("id", "")) == want:
			return stage
	if stages.size() > 0 and typeof(stages[0]) == TYPE_DICTIONARY:
		return stages[0] as Dictionary
	return {}


static func _resolve_abs_path() -> String:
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
	return candidate
