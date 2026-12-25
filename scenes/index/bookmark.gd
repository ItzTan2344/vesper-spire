class_name Bookmark
extends Button
## A ribbon between the pages of the Index. The open page's ribbon is pulled further out.

const HEIGHT := 54.0
const NOTCH := 11.0
const PULLED := Vector2(8, 16)

var _cloth: Color
var _ribbon := Control.new()


func _init(caption: String, cloth: Color) -> void:
	text = caption
	_cloth = cloth
	toggle_mode = true
	custom_minimum_size.y = HEIGHT
	var bare := StyleBoxEmpty.new()
	bare.content_margin_left = 17
	bare.content_margin_right = 17
	bare.content_margin_bottom = 8
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		add_theme_stylebox_override(state, bare)
	for state in ["font_pressed_color", "font_hover_pressed_color", "font_hover_color"]:
		add_theme_color_override(state, Palette.GOLD_LIT)
	add_theme_color_override("font_color", Color("ecd9b4"))
	_ribbon.show_behind_parent = true
	_ribbon.mouse_filter = MOUSE_FILTER_IGNORE
	_ribbon.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ribbon.draw.connect(_draw_ribbon)
	add_child(_ribbon)
	toggled.connect(func(_on: bool) -> void: _ribbon.queue_redraw())
	mouse_entered.connect(_ribbon.queue_redraw)
	mouse_exited.connect(_ribbon.queue_redraw)


func _draw_ribbon() -> void:
	var top := 0.0
	var foot := HEIGHT + 8
	var cloth := _cloth
	if button_pressed:
		top = -PULLED.x
		foot += PULLED.y
		cloth = cloth.lightened(0.06)
	elif is_hovered():
		top = -4.0
		foot += 4.0
	var shape := PackedVector2Array(
		[
			Vector2(0, top),
			Vector2(size.x, top),
			Vector2(size.x, foot),
			Vector2(size.x / 2, foot - NOTCH),
			Vector2(0, foot),
		]
	)
	_ribbon.draw_colored_polygon(Transform2D(0, Vector2(2, 4)) * shape, Color(0, 0, 0, 0.3))
	var dark := cloth.darkened(0.25)
	_ribbon.draw_polygon(shape, [cloth, cloth, dark, dark, dark])
	_ribbon.draw_line(Vector2(0, top + 1), Vector2(size.x, top + 1), Palette.GOLD, 2.5)
