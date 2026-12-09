extends Control
## Cold boot: title beat, then Expedition Run (local vertical slice, no Nakama yet).

const TouchChrome := preload("res://core/ui/touch_chrome.gd")
const EXPEDITION_SCENE: String = "res://scenes/expedition_run.tscn"
const TITLE_BEAT_SEC: float = 1.6

@onready var _title: Label = $Title
@onready var _subtitle: Label = $Subtitle
@onready var _start_btn: Button = $StartButton
@onready var _status: Label = $Status


func _ready() -> void:
	Telemetry.track(&"boot_start")
	_apply_local_config()
	_connect_backend()
	_start_btn.visible = false
	TouchChrome.apply_button(_start_btn)
	if _title != null:
		_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _subtitle != null:
		_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TouchChrome.apply_hint_label(_status)
	_start_btn.pressed.connect(_go_expedition)
	_status.text = "Warming amber cells…"
	Telemetry.track(&"boot_ready")
	var tween: Tween = create_tween()
	_title.modulate.a = 0.0
	_subtitle.modulate.a = 0.0
	tween.tween_property(_title, "modulate:a", 1.0, 0.55)
	tween.parallel().tween_property(_subtitle, "modulate:a", 1.0, 0.8)
	tween.tween_interval(TITLE_BEAT_SEC)
	tween.tween_callback(_show_start)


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
	var scheme: String = RemoteConfig.get_string("nakama_scheme", "http")
	NakamaClient.configure(NakamaClient.host, NakamaClient.port, scheme)
	var session: Dictionary = await NakamaClient.connect_session(device_id)
	if session.get("ok", false):
		if session.get("stub", false):
			Telemetry.track(&"nakama_session_stub")
		else:
			Telemetry.track(&"nakama_session_ok", {"user_id": str(session.get("user_id", ""))})
	else:
		Telemetry.track(&"nakama_session_error", {"error": str(session.get("error", ""))})


func _show_start() -> void:
	_status.text = "Local vertical slice — no server rewards yet"
	_start_btn.visible = true
	# Headless: skip the extra delay so --quit-after / CI does not race the title beat.
	# Windowed: short auto-advance so playtesters reach the canyon without a click.
	var delay: float = 0.05 if DisplayServer.get_name() == "headless" else 0.8
	get_tree().create_timer(delay).timeout.connect(_go_expedition)


func _go_expedition() -> void:
	if not is_inside_tree():
		return
	_start_btn.disabled = true
	var err: Error = get_tree().change_scene_to_file(EXPEDITION_SCENE)
	if err != OK:
		push_error("boot: failed to load %s (%s)" % [EXPEDITION_SCENE, error_string(err)])
		Telemetry.track(&"boot_scene_error", {"err": err})
		_status.text = "Failed to load run scene"
		_start_btn.disabled = false
