extends SceneTree
## Headless smoke for expedition Trail3D / muzzle / dust polish.
## Safe on Godot 4.6 CI: Trail3D absence must degrade, not fail parse/load.
##
##   godot --headless --path client --script res://tools/smoke_expedition_vfx.gd

const TrailUtil := preload("res://features/expedition/trail3d_util.gd")
const RunVfx := preload("res://features/expedition/run_vfx.gd")
const ShotStreaksScript := preload("res://features/expedition/shot_streaks.gd")
const EXPEDITION_SCENE: String = "res://scenes/expedition_run.tscn"


func _initialize() -> void:
	var failed: int = 0
	var ver: Dictionary = Engine.get_version_info()
	print(
		"smoke_vfx: start godot=%s trail_supported=%s class_exists=%s"
		% [
			str(ver.get("string", "?")),
			str(TrailUtil.is_supported()),
			str(ClassDB.class_exists(&"Trail3D")),
		]
	)

	# Factory must never throw; on 4.6 make_trail returns null.
	var probe: Node3D = TrailUtil.make_trail()
	if TrailUtil.is_supported():
		if probe == null:
			push_error("smoke_vfx: Trail3D reported supported but make_trail returned null")
			failed += 1
		else:
			probe.queue_free()
	elif probe != null:
		push_error("smoke_vfx: make_trail returned node though unsupported")
		failed += 1
		probe.queue_free()

	var packed: PackedScene = load(EXPEDITION_SCENE) as PackedScene
	if packed == null:
		push_error("smoke_vfx: failed to load %s" % EXPEDITION_SCENE)
		quit(1)
		return
	var root_scene: Node = packed.instantiate()
	if root_scene == null:
		push_error("smoke_vfx: instantiate null")
		quit(1)
		return
	root.add_child(root_scene)
	await process_frame
	await process_frame

	var muzzle_flash: GPUParticles3D = root_scene.get_node_or_null(
		"PlayerRig/Muzzle/MuzzleFlash"
	) as GPUParticles3D
	if muzzle_flash == null:
		push_error("smoke_vfx: missing MuzzleFlash")
		failed += 1
	elif muzzle_flash.process_material == null:
		push_error("smoke_vfx: MuzzleFlash missing process_material")
		failed += 1
	else:
		RunVfx.pulse_muzzle(muzzle_flash)

	var dust: GPUParticles3D = root_scene.get_node_or_null("DustParticles") as GPUParticles3D
	if dust == null:
		push_error("smoke_vfx: missing DustParticles")
		failed += 1
	else:
		RunVfx.polish_dust(dust)
		if not dust.emitting:
			push_error("smoke_vfx: dust should emit after polish")
			failed += 1

	var streaks: Node = root_scene.get_node_or_null("ShotStreaks")
	if streaks == null:
		push_error("smoke_vfx: missing ShotStreaks")
		failed += 1
	elif not streaks.has_method("spawn") or not streaks.has_method("step"):
		push_error("smoke_vfx: ShotStreaks missing spawn/step")
		failed += 1
	else:
		if streaks.get_script() == null:
			push_error("smoke_vfx: ShotStreaks has no script (expected shot_streaks.gd)")
			failed += 1
		if streaks.has_method("configure"):
			streaks.call("configure", 42.0)
		streaks.call("spawn", Vector3(0.0, 0.7, -1.0))
		streaks.call("step", 1.0 / 60.0)
		if streaks.has_method("using_trail3d"):
			print("smoke_vfx: streaks_trail3d=%s" % str(streaks.call("using_trail3d")))
	# Keep preload referenced so CI validates the script parses.
	if ShotStreaksScript == null:
		push_error("smoke_vfx: ShotStreaksScript preload null")
		failed += 1

	var player: Node3D = root_scene.get_node_or_null("PlayerRig") as Node3D
	if player != null:
		var wake: Node3D = RunVfx.attach_rig_wake(player)
		if TrailUtil.is_supported() and wake == null:
			push_error("smoke_vfx: expected rig wake when Trail3D supported")
			failed += 1
		elif not TrailUtil.is_supported() and wake != null and wake.get_class() == "Trail3D":
			push_error("smoke_vfx: unexpected Trail3D wake on unsupported build")
			failed += 1
		print("smoke_vfx: rig_wake=%s" % (wake.name if wake != null else "none"))

	if failed > 0:
		push_error("smoke_vfx: FAILED (%d)" % failed)
		quit(1)
		return
	print("smoke_vfx: OK")
	quit(0)
