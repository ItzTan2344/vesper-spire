class_name MissionChest
extends Control
## The bonus chest: green with gold bands. `open` swings the lid from shut (0) to open (1).

const AREA := Vector2(126, 92)
const BODY := Color("0f4a40")
const LID := Color("17705f")
const SHADE := Color("062620")

var open := 0.0:
	set(value):
		open = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = AREA
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	if open > 0:
		draw_colored_polygon(
			[Vector2(24, 40), Vector2(-14, -70), Vector2(140, -70), Vector2(102, 40)],
			Color(1, 0.91, 0.6, 0.3 * open)
		)
	draw_rect(Rect2(0, 38, 126, 54), BODY)
	draw_rect(Rect2(0, 38, 126, 10), SHADE)
	for x in [16, 100]:
		draw_rect(Rect2(x, 38, 10, 54), Palette.GOLD)
	draw_rect(Rect2(0, 86, 126, 6), Palette.GOLD)
	for x in [44, 82]:
		Engraving.star(self, Vector2(x, 72), 8, Palette.GOLD, false)
	draw_set_transform(Vector2(0, 38 - 4 * open), -0.5 * open)
	var lid := PackedVector2Array([Vector2(0, 0)])
	for i in 9:
		lid.append(Vector2(24, -14) + Vector2.from_angle(PI + i * PI / 16) * 24)
	for i in 9:
		lid.append(Vector2(102, -14) + Vector2.from_angle(PI * 1.5 + i * PI / 16) * 24)
	lid.append(Vector2(126, 0))
	draw_colored_polygon(lid, LID)
	for x in [16, 100]:
		draw_rect(Rect2(x, -37, 10, 37), Palette.GOLD)
	draw_rect(Rect2(0, -6, 126, 6), Palette.GOLD)
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(
		[Vector2(53, 30), Vector2(73, 30), Vector2(73, 52), Vector2(63, 60), Vector2(53, 52)],
		Palette.TEXT
	)
	draw_circle(Vector2(63, 44), 4, Palette.INK)
