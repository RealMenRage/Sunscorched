extends Node
## Autoload pooled one-shot SFX players (Godot 4.6–4.8).
## Contract (perf-budgets audio voices ≤ 32):
##   register(id, stream, bus) → play(id) → finished returns voice to free stack
##
## Hot-path rules:
## - play() is O(1): no Array resize, no Dictionary insert, no .new().
## - Prewarm voices and register clips in _ready / load — never from _process.
## - Exhausted pool or missing id: no-op (callers must stay non-blocking).
## - Placeholders are silent AudioStreamWAV under res://assets/sfx/ (beep-free).

const BUS_MASTER: StringName = &"Master"
const BUS_SFX: StringName = &"SFX"
const BUS_UI: StringName = &"UI"

const ID_MUZZLE: StringName = &"muzzle"
const ID_UI_CLICK: StringName = &"ui_click"

const DEFAULT_VOICES: int = 16
## ~0.1 s of silence @ 22.05 kHz — long enough for Dummy/headless finished callbacks.
const SILENT_FRAMES: int = 2205
const SILENT_MIX_RATE: int = 22050

const PATH_MUZZLE: String = "res://assets/sfx/muzzle_silent.tres"
const PATH_UI_CLICK: String = "res://assets/sfx/ui_click_silent.tres"

## Fixed voice table. Index i ↔ _players[i] / _in_use[i] / free-stack slots.
var _players: Array[AudioStreamPlayer] = []
var _free: PackedInt32Array = PackedInt32Array()
var _free_top: int = 0
var _in_use: PackedByteArray = PackedByteArray()
var _in_use_count: int = 0
var _peak: int = 0
var _capacity: int = 0

## StringName → AudioStream (setup-time inserts only).
var _streams: Dictionary = {}
## StringName → bus name (StringName).
var _buses: Dictionary = {}

var _enabled: bool = true


func _ready() -> void:
	_prewarm_voices(DEFAULT_VOICES)
	_ensure_default_clips()


## Setup-time only. Replacing an existing id is allowed (art swap).
func register(id: StringName, stream: AudioStream, bus: StringName = BUS_SFX) -> void:
	if id == StringName():
		push_warning("SfxPool.register: empty id")
		return
	if stream == null:
		push_warning("SfxPool.register: null stream for %s" % String(id))
		return
	_streams[id] = stream
	_buses[id] = bus if bus != StringName() else BUS_SFX


## One-shot play. Non-blocking; misses and exhaustion are silent no-ops.
func play(id: StringName, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if not _enabled:
		return
	if not _streams.has(id):
		return
	if _free_top <= 0:
		return
	_free_top -= 1
	var slot: int = _free[_free_top]
	_in_use[slot] = 1
	_in_use_count += 1
	if _in_use_count > _peak:
		_peak = _in_use_count

	var player: AudioStreamPlayer = _players[slot]
	player.stream = _streams[id] as AudioStream
	var bus: StringName = _buses.get(id, BUS_SFX) as StringName
	player.bus = String(bus)
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale if pitch_scale > 0.0 else 1.0
	player.play()


func play_muzzle(volume_db: float = 0.0) -> void:
	play(ID_MUZZLE, volume_db)


func play_ui_click(volume_db: float = 0.0) -> void:
	play(ID_UI_CLICK, volume_db)


func set_enabled(on: bool) -> void:
	_enabled = on


func is_enabled() -> bool:
	return _enabled


func has_clip(id: StringName) -> bool:
	return _streams.has(id)


func voice_capacity() -> int:
	return _capacity


func voices_available() -> int:
	return _free_top


func voices_in_use() -> int:
	return _in_use_count


## Debug / HUD. Allocates; call off hot path.
func stats() -> Dictionary:
	return {
		"capacity": _capacity,
		"in_use": _in_use_count,
		"free": _free_top,
		"peak": _peak,
		"clips": _streams.size(),
		"enabled": _enabled,
	}


## Test helper: stop all voices and return them to the free stack. Not for gameplay.
func force_reclaim_all() -> void:
	for i: int in _capacity:
		if _in_use[i] == 0:
			continue
		var player: AudioStreamPlayer = _players[i]
		if player.playing:
			player.stop()
		_on_voice_finished(i)


## Optional SceneTree helper so call sites need no hard autoload type.
static func try_play(tree: SceneTree, id: StringName, volume_db: float = 0.0) -> void:
	if tree == null:
		return
	var node: Node = tree.root.get_node_or_null("SfxPool")
	if node != null and node.has_method("play"):
		node.call("play", id, volume_db)


func _prewarm_voices(count: int) -> void:
	if count <= 0:
		push_warning("SfxPool._prewarm_voices: count must be > 0")
		return
	_capacity = count
	_players.resize(count)
	_free.resize(count)
	_in_use.resize(count)
	_free_top = count
	_in_use_count = 0
	_peak = 0
	for i: int in count:
		var player := AudioStreamPlayer.new()
		player.name = "SfxVoice_%d" % i
		player.bus = String(BUS_SFX)
		# finished connected once at setup — no per-play Callable alloc.
		player.finished.connect(_on_voice_finished.bind(i))
		add_child(player)
		_players[i] = player
		_free[i] = count - 1 - i
		_in_use[i] = 0


func _on_voice_finished(slot: int) -> void:
	if slot < 0 or slot >= _capacity:
		return
	if _in_use[slot] == 0:
		return
	_in_use[slot] = 0
	_in_use_count = maxi(0, _in_use_count - 1)
	_free[_free_top] = slot
	_free_top += 1
	var player: AudioStreamPlayer = _players[slot]
	player.stream = null


func _ensure_default_clips() -> void:
	register(ID_MUZZLE, _load_or_silent(PATH_MUZZLE), BUS_SFX)
	register(ID_UI_CLICK, _load_or_silent(PATH_UI_CLICK), BUS_UI)


func _load_or_silent(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		var loaded: Resource = load(path)
		if loaded is AudioStream:
			return loaded as AudioStream
	# Beep-free fallback: short silent WAV. Alternate path: AudioStreamGenerator
	# (see _make_silent_generator) if a live fill buffer is preferred later.
	return _make_silent_wav()


## Documented alternate: AudioStreamGenerator produces live silence when mixed.
## Prefer AudioStreamWAV placeholders for one-shots (no playback fill required).
func _make_silent_generator() -> AudioStreamGenerator:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = float(SILENT_MIX_RATE)
	gen.buffer_length = 0.05
	return gen


func _make_silent_wav() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = SILENT_MIX_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	var data := PackedByteArray()
	data.resize(SILENT_FRAMES)
	# Zeros = digital silence (8-bit unsigned center is 128; Godot 8-bit WAV is
	# signed in practice for FORMAT_8_BITS — zeros remain inaudible at this length).
	stream.data = data
	return stream
