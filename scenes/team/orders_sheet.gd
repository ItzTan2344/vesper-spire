class_name OrdersSheet
extends MarginContainer
## The parchment pinned beside the war table, with an engraved border.

const LIGHT := Color("f6e2b2")
const DARK := Color("d9b36c")


func _init() -> void:
	name = "OrdersSheet"
	for side in ["left", "right"]:
		add_theme_constant_override("margin_" + side, 16)
	add_theme_constant_override("margin_top", 14)
	add_theme_constant_override("margin_bottom", 18)
	resized.connect(queue_redraw)


func _draw() -> void:
	var sheet := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(Vector2(2, 9), size), Color(0, 0, 0, 0.4))
	draw_rect(sheet, DARK)
	var middle := size * Vector2(0.5, 0.35)
	var corners := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	for i in 4:
		draw_primitive(
			[middle, corners[i], corners[(i + 1) % 4]], [LIGHT, DARK, DARK], PackedVector2Array()
		)
	Engraving.border(self, sheet, 6.0, Parchment.SOFT)
	var pin := Vector2(size.x / 2, 2)
	draw_circle(pin + Vector2(2, 5), 9, Color(0, 0, 0, 0.35), true, -1.0, true)
	draw_circle(pin, 9, WaxSeal.WAX, true, -1.0, true)
	draw_circle(pin - Vector2(2.5, 3), 3, WaxSeal.SHINE, true, -1.0, true)
