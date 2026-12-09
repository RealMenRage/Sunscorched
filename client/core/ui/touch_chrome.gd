class_name TouchChrome
extends Object
## Portrait one-handed HUD helpers for Expedition + mini-games.
## Sized for 1080×1920 stretch. APIs stay Godot 4.6–4.8 compatible.
## Godot 4.8: native GUI touch + ScrollContainer drag with emulate_touch_from_mouse.

## Minimum interactive target (game pixels). Aim ~7–9 mm on typical phones after stretch.
const MIN_HIT := Vector2(168, 72)
const MIN_HIT_COMPACT := Vector2(120, 72)
const BUTTON_FONT := 30
const READOUT_FONT := 34
const HINT_FONT := 28
## Bottom fraction of the viewport reserved for critical one-thumb actions (plans/controls.md).
const THUMB_ZONE_FRAC := 0.40
## ScrollContainer drag deadzone; keep modest so thumb flicks start scroll.
const SCROLL_DEADZONE := 16


static func apply_button(btn: BaseButton, compact: bool = false) -> void:
	if btn == null:
		return
	var floor_size: Vector2 = MIN_HIT_COMPACT if compact else MIN_HIT
	# Never shrink a scene-authored larger hold target (e.g. Drill / Thermal).
	btn.custom_minimum_size = Vector2(
		maxf(btn.custom_minimum_size.x, floor_size.x),
		maxf(btn.custom_minimum_size.y, floor_size.y),
	)
	btn.add_theme_font_size_override("font_size", BUTTON_FONT)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP


static func apply_readout_label(label: Label) -> void:
	if label == null:
		return
	# Labels must not steal taps from thumb drag / underlay gameplay.
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", READOUT_FONT)


static func apply_hint_label(label: Label) -> void:
	if label == null:
		return
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", HINT_FONT)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func configure_scroll(scroll: ScrollContainer) -> void:
	if scroll == null:
		return
	# Godot 4.8 fixed ScrollContainer drag when emulate_touch_from_mouse is on.
	# Keep vertical-only lists for portrait; disable unused axis.
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = SCROLL_DEADZONE
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP


## True on press for ScreenTouch, or MouseButton when touch-from-mouse emulation is off.
## Prevents double-fire when project enables emulate_touch_from_mouse for desktop testing.
static func is_primary_press(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT or not mb.pressed:
			return false
		if Input.is_emulating_touch_from_mouse():
			return false
		return true
	return false


static func is_primary_release(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return not (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT or mb.pressed:
			return false
		if Input.is_emulating_touch_from_mouse():
			return false
		return true
	return false


static func is_primary_held_change(event: InputEvent) -> bool:
	return is_primary_press(event) or is_primary_release(event)
