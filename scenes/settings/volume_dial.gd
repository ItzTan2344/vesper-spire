class_name VolumeDial
extends HSlider
## A volume slider drawn as a clock dial. Drag around it, scroll over it or use the arrow keys.

const FACE := 118.0
## The needle's angle at 0 and how far it swings to reach 1, clockwise from the right.
const START := PI * 0.75
const SWING := PI * 1.5
const TICKS := 11


func _init(start_value: float) -> void:
	max_value = 1.0
	step = 0.05
	value = start_value
	custom_minimum_size = Vector2(FACE, FACE) + Vector2(8, 8)
	size_flags_horizontal = SIZE_SHRINK_CENTER
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for style in ["slider", "grabber_area", "grabber_area_highlight"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	for icon in ["grabber", "grabber_highlight", "grabber_disabled", "tick"]:
		add_theme_icon_override(icon, ImageTexture.new())
	value_changed.connect(func(_value: float) -> void: queue_redraw())
	for change: Signal in [focus_entered, focus_exited, mouse_entered, mouse_exited]:
		change.connect(queue_redraw)


## Points the needle at the mouse. The keys and the wheel keep the slider's own handling.
func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	var drag := event as InputEventMouseMotion
	if press and press.button_index == MOUSE_BUTTON_LEFT:
		if press.pressed:
			grab_focus()
			value = value_at(press.position)
		accept_event()
	elif drag and drag.button_mask & MOUSE_BUTTON_MASK_LEFT:
		value = value_at(drag.position)
		accept_event()


## The value the needle shows when it points at `at`. In the gap at the foot, the nearer end.
func value_at(at: Vector2) -> float:
	var turned := fposmod((at - size / 2).angle() - START, TAU)
	if turned > SWING:
		return 1.0 if turned < (SWING + TAU) / 2 else 0.0
	return turned / SWING


func _draw() -> void:
	var middle := size / 2
	var radius := FACE / 2
	draw_circle(middle + Vector2(0, 4), radius + 2, Color(0, 0, 0, 0.4), true, -1.0, true)
	draw_circle(middle, radius, Palette.GOLD_DEEP, true, -1.0, true)
	Engraving.disc(self, middle, radius - 4, Color("fbecc4"), Color("ecd39c"))
	var is_lit := has_focus() or is_hovered()
	Engraving.ring(self, middle, radius - 2, 3.0, Palette.GOLD_LIT if is_lit else Palette.GOLD)
	for i in TICKS:
		var way := Vector2.from_angle(START + SWING * i / (TICKS - 1))
		var is_major := i % 5 == 0
		var from := radius - (18.0 if is_major else 14.0)
		draw_line(
			middle + way * from,
			middle + way * (radius - 9),
			Parchment.INK,
			3.0 if is_major else 1.5,
			true
		)
	var needle := Vector2.from_angle(START + SWING * value)
	draw_line(middle - needle * 10, middle + needle * (radius - 18), WaxSeal.WAX, 4.0, true)
	draw_circle(middle, 9, Parchment.INK, true, -1.0, true)
	draw_circle(middle, 7, Palette.GOLD, true, -1.0, true)


func is_hovered() -> bool:
	return is_visible_in_tree() and Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
