extends SceneTree
## Headless smoke: SfxPool bus + silent clips + pooled play/release.
## Run: godot --headless --path client --script res://tools/smoke_sfx_pool.gd
## Pin: Godot 4.8-rc3 (AudioStreamPlayer + AudioBusLayout stable through 4.8).
## Note: --script entrypoints resolve autoloads via /root (no compile-time globals).

const VOICES: int = 16


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed: int = 0
	# Autoload _ready may still be settling on first frame under --script.
	await process_frame

	var sfx: Node = root.get_node_or_null("SfxPool")
	if sfx == null:
		push_error("smoke_sfx: SfxPool autoload missing at /root/SfxPool")
		quit(1)
		return

	# Bus layout: Master + SFX + UI (default_bus_layout.tres).
	var bus_count: int = AudioServer.bus_count
	if bus_count < 3:
		push_error("smoke_sfx: bus_count want >= 3 got %d" % bus_count)
		failed += 1
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	var ui_idx: int = AudioServer.get_bus_index("UI")
	if sfx_idx < 0:
		push_error("smoke_sfx: bus SFX missing")
		failed += 1
	if ui_idx < 0:
		push_error("smoke_sfx: bus UI missing")
		failed += 1

	if not bool(sfx.call("has_clip", &"muzzle")):
		push_error("smoke_sfx: missing clip muzzle")
		failed += 1
	if not bool(sfx.call("has_clip", &"ui_click")):
		push_error("smoke_sfx: missing clip ui_click")
		failed += 1

	var cap: int = int(sfx.call("voice_capacity"))
	if cap != VOICES:
		push_error("smoke_sfx: voice_capacity want %d got %d" % [VOICES, cap])
		failed += 1
	if int(sfx.call("voices_available")) != VOICES:
		push_error(
			"smoke_sfx: voices_available want %d got %d"
			% [VOICES, int(sfx.call("voices_available"))]
		)
		failed += 1

	# Fire every voice; silent streams so headless stays beep-free.
	for _i: int in VOICES:
		sfx.call("play", &"muzzle")
	if int(sfx.call("voices_available")) != 0:
		push_error(
			"smoke_sfx: after fill available want 0 got %d" % int(sfx.call("voices_available"))
		)
		failed += 1
	# Exhaustion must no-op (non-blocking).
	sfx.call("play", &"ui_click")
	if int(sfx.call("voices_in_use")) != VOICES:
		push_error(
			"smoke_sfx: in_use want %d got %d" % [VOICES, int(sfx.call("voices_in_use"))]
		)
		failed += 1

	# Wait for silent clips to finish and return to the free stack.
	var frames_waited: int = 0
	while int(sfx.call("voices_available")) < VOICES and frames_waited < 180:
		await process_frame
		frames_waited += 1
	if int(sfx.call("voices_available")) != VOICES:
		# Dummy audio drivers can skip finished; reclaim explicitly then re-check.
		sfx.call("force_reclaim_all")
		await process_frame
		if int(sfx.call("voices_available")) != VOICES:
			push_error(
				"smoke_sfx: after finish/reclaim available want %d got %d (waited %d frames)"
				% [VOICES, int(sfx.call("voices_available")), frames_waited]
			)
			failed += 1

	sfx.call("play_ui_click")
	sfx.call("play_muzzle")
	var mid_stats: Dictionary = sfx.call("stats") as Dictionary
	if int(mid_stats.get("peak", -1)) < VOICES:
		push_error("smoke_sfx: peak want >= %d got %s" % [VOICES, str(mid_stats.get("peak"))])
		failed += 1
	if int(mid_stats.get("clips", 0)) < 2:
		push_error("smoke_sfx: clips want >= 2 got %s" % str(mid_stats.get("clips")))
		failed += 1

	# Static helper path (no cached autoload ref required).
	var script: Script = load("res://core/sfx_pool.gd") as Script
	if script != null:
		script.call("try_play", self, &"ui_click")

	sfx.call("force_reclaim_all")

	if failed > 0:
		push_error("smoke_sfx: FAILED (%d)" % failed)
		quit(1)
		return
	print(
		"smoke_sfx: OK buses=%d sfx_idx=%d ui_idx=%d voices=%d peak=%s frames=%d"
		% [bus_count, sfx_idx, ui_idx, VOICES, str(mid_stats.get("peak")), frames_waited]
	)
	quit(0)
