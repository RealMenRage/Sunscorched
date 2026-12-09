extends Node
## Cold boot: apply remote-config defaults, open a stub Nakama session, then hand off.
## Keep this scene allocation-heavy work off the expedition hot path.

const EXPEDITION_SCENE: String = "res://scenes/expedition_run.tscn"


func _ready() -> void:
	Telemetry.track(&"boot_start")
	_apply_local_config()
	_connect_backend()
	Telemetry.track(&"boot_ready")
	# Deferred: change_scene during _ready races the tree's enter/exit bookkeeping.
	call_deferred("_go_expedition")


func _apply_local_config() -> void:
	var host: String = RemoteConfig.get_string("nakama_host", "127.0.0.1")
	var port: int = RemoteConfig.get_int("nakama_port", 7350)
	NakamaClient.host = host
	NakamaClient.port = port
	Telemetry.set_enabled(RemoteConfig.get_bool("telemetry_enabled", true))


func _connect_backend() -> void:
	var device_id: String = OS.get_unique_id()
	if device_id.is_empty():
		device_id = "dev-device"
	NakamaClient.connect_session(device_id)


func _go_expedition() -> void:
	# FTUE: cold open lands in first Expedition Run (GDD 02). Stub jump for scaffold.
	var err: Error = get_tree().change_scene_to_file(EXPEDITION_SCENE)
	if err != OK:
		push_error("boot: failed to load %s (%s)" % [EXPEDITION_SCENE, error_string(err)])
		Telemetry.track(&"boot_scene_error", {"err": err})
