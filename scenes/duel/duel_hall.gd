class_name DuelHall
extends Control
## The duelling hall behind Rival Duels: a crimson wall with a faint star pattern, a brass rail for
## the banners and dark wainscot along the floor.

const WALL := [Color("5a1a1a"), Color("7a2422")]
const RAIL := Color("c79a52")
const WAINSCOT := Color("341c12")
const FIELD := Color("3f2317")
const STAR_GAP := Vector2(78, 66)
const BOARD := 32.0
## The wainscot's height, from the bottom of the window.
const WAINSCOT_UP := 120.0

## The brass rail's distance from the top, or 0 for a bare wall.
var rail := 0.0:
	set(value):
		rail = value
		queue_redraw()


func _init() -> void:
	name = "DuelHall"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _draw() -> void:
	var top := size.y - WAINSCOT_UP
	var corners := [Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, top), Vector2(0, top)]
	draw_polygon(corners, [WALL[0], WALL[0], WALL[1], WALL[1]])
	for row in ceili(top / STAR_GAP.y):
		for column in ceili(size.x / STAR_GAP.x):
			var at := Vector2(column + 0.5 * (row % 2), row + 0.5) * STAR_GAP
			Engraving.star(self, at, 11, Color(Palette.GOLD, 0.13))
	if rail > 0.0:
		draw_rect(Rect2(0, rail + 6, size.x, 5), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(0, rail, size.x, 6), RAIL)
		draw_line(Vector2(0, rail + 1), Vector2(size.x, rail + 1), Palette.GOLD_LIT, 1.0)
	draw_rect(Rect2(0, top, size.x, WAINSCOT_UP), WAINSCOT)
	draw_rect(Rect2(0, top, size.x, 5), RAIL)
	draw_line(Vector2(0, top + 12), Vector2(size.x, top + 12), Color(Palette.GOLD, 0.5), 1.0)
	for i in ceili(size.x / BOARD):
		draw_rect(Rect2(i * BOARD, top + 18, BOARD - 3, WAINSCOT_UP), FIELD)
