class_name HallBanner
extends MarginContainer
## A cloth banner hanging from the hall's rail by two cords, with a gold hem and a pointed foot.

const POINT := 34.0

var cloth: Color
## How far above the banner its cords reach the rail.
var cord := 18.0


func _init(p_cloth: Color, pad := 18) -> void:
	cloth = p_cloth
	for side in ["left", "right"]:
		add_theme_constant_override("margin_" + side, pad)
	add_theme_constant_override("margin_top", 16)
	add_theme_constant_override("margin_bottom", int(POINT) + 8)
	resized.connect(queue_redraw)


func _draw() -> void:
	for x: float in [30.0, size.x - 30.0]:
		draw_line(Vector2(x, -cord), Vector2(x, 2), Palette.GOLD, 2.5)
	draw_colored_polygon(_shape(0, Vector2(0, 8)), Color(0, 0, 0, 0.32))
	var outline := _shape(0)
	var shades := PackedColorArray()
	for point in outline:
		shades.append(cloth.lightened(0.08).lerp(cloth.darkened(0.22), point.y / size.y))
	draw_polygon(outline, shades)
	for inset: Array in [[5.0, 2.0, 1.0], [10.0, 1.0, 0.6]]:
		var hem := _shape(inset[0])
		hem.append(hem[0])
		draw_polyline(hem, Color(Palette.GOLD, inset[2]), inset[1], true)


func _shape(inset: float, shift := Vector2.ZERO) -> PackedVector2Array:
	var foot := size.y - POINT - inset * 0.8
	var points := PackedVector2Array(
		[
			Vector2(inset, inset),
			Vector2(size.x - inset, inset),
			Vector2(size.x - inset, foot),
			Vector2(size.x / 2, size.y - inset * 1.2),
			Vector2(inset, foot),
		]
	)
	return Transform2D(0, shift) * points
