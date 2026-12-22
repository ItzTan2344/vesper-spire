class_name HudButton
extends Button
## A flat battle control. With a glyph it draws the icon and keeps `text` as its hidden name,
## for the tooltip and screen readers.

enum Glyph { NONE, PAUSE, SKIP, LOG, LEAVE }

@export var glyph := Glyph.NONE


func _init() -> void:
	custom_minimum_size = Vector2(36, 32)
	clip_text = true
	add_theme_font_size_override("font_size", 16)
	add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	add_theme_stylebox_override("hover", _fill(Color(Palette.TEXT, 0.14)))
	add_theme_stylebox_override("pressed", _fill(Color(Palette.GOLD, 0.2)))
	add_theme_stylebox_override("hover_pressed", _fill(Color(Palette.GOLD, 0.3)))
	var focus := _fill(Color.TRANSPARENT)
	focus.border_color = Palette.GOLD
	focus.set_border_width_all(2)
	add_theme_stylebox_override("focus", focus)


func _ready() -> void:
	if glyph == Glyph.NONE:
		return
	for state in ["", "hover_", "pressed_", "hover_pressed_", "focus_", "disabled_"]:
		add_theme_color_override("font_%scolor" % state, Color.TRANSPARENT)
		add_theme_constant_override("outline_size", 0)


func _get_tooltip(_at_position: Vector2) -> String:
	if glyph == Glyph.NONE:
		return tooltip_text
	return "%s. %s" % [text, tooltip_text] if tooltip_text else text


## The translucent strip behind the controls and the round counter.
static func glass() -> StyleBoxFlat:
	var style := Palette.panel_style(Color(0.04, 0.04, 0.09, 0.5), Color(Palette.TEXT, 0.16), 19)
	style.shadow_size = 0
	style.set_content_margin_all(3)
	return style


static func _fill(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(16)
	return style


func _draw() -> void:
	var ink := Palette.TEXT
	if disabled:
		ink = Color(Palette.TEXT, 0.35)
	elif button_pressed:
		ink = Palette.GOLD
	elif glyph == Glyph.LEAVE and is_hovered():
		ink = Palette.BAD.lightened(0.3)
	var c := (size / 2).round()
	match glyph:
		Glyph.PAUSE when button_pressed:
			_triangle(c + Vector2(1, 0), 7, ink)
		Glyph.PAUSE:
			draw_rect(Rect2(c + Vector2(-6, -7), Vector2(4, 14)), ink)
			draw_rect(Rect2(c + Vector2(2, -7), Vector2(4, 14)), ink)
		Glyph.SKIP:
			_triangle(c + Vector2(-5, 0), 6, ink)
			_triangle(c + Vector2(3, 0), 6, ink)
			draw_rect(Rect2(c + Vector2(8, -7), Vector2(3, 14)), ink)
		Glyph.LOG:
			for row in [-6, 0, 6]:
				draw_circle(c + Vector2(-8, row), 1.6, ink, true, -1.0, true)
				draw_line(c + Vector2(-4, row), c + Vector2(9, row), ink, 2.0, true)
		Glyph.LEAVE:
			var frame := PackedVector2Array(
				[Vector2(0, -8), Vector2(-8, -8), Vector2(-8, 8), Vector2(0, 8)]
			)
			draw_polyline(Transform2D(0.0, c) * frame, ink, 2.0, true)
			draw_line(c + Vector2(-3, 0), c + Vector2(9, 0), ink, 2.0, true)
			var head := PackedVector2Array([Vector2(5, -4), Vector2(9, 0), Vector2(5, 4)])
			draw_polyline(Transform2D(0.0, c) * head, ink, 2.0, true)


func _triangle(center: Vector2, half: float, ink: Color) -> void:
	draw_colored_polygon(
		PackedVector2Array(
			[
				center + Vector2(-half * 0.7, -half),
				center + Vector2(half * 0.9, 0),
				center + Vector2(-half * 0.7, half)
			]
		),
		ink
	)
