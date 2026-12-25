class_name TroopDrawer
extends VBoxContainer
## The drawer under the war table: a wooden front that holds the filters and a felt tray with the
## troops. It runs off the foot of the window.

const FRONT := 50.0
const OVERHANG := 10.0
const FOOT := 40.0
const TRAY := Color("1d3a36")


func _init() -> void:
	name = "TroopDrawer"
	add_theme_constant_override("separation", 12)
	resized.connect(queue_redraw)


func _draw() -> void:
	var area := Rect2(-OVERHANG, 0, size.x + OVERHANG * 2, size.y + FOOT)
	draw_rect(area, WarTable.WOOD[1])
	draw_rect(area.grow_individual(-10, -FRONT, -10, 0), TRAY)
	var front := Rect2(area.position, Vector2(area.size.x, FRONT))
	draw_rect(front, Color("7b4727"))
	draw_rect(
		Rect2(front.position + Vector2(0, FRONT), Vector2(front.size.x, 6)), Color(0, 0, 0, 0.3)
	)
	for y: float in [1.0, FRONT]:
		draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Palette.GOLD, 2.0)
