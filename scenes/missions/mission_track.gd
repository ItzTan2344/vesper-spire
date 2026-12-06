class_name MissionTrack
extends Control
## A row of nodes joined by a line, one per daily mission: dark while in progress, a gold ring
## when ready to claim, filled gold once claimed. The line fills up to the last claimed node.

enum { TODO, READY, CLAIMED }

var states: Array[int] = []


func _ready() -> void:
	custom_minimum_size = Vector2(160, 44)
	mouse_filter = MOUSE_FILTER_IGNORE


func claimed_count() -> int:
	return states.count(CLAIMED)


func _draw() -> void:
	if states.is_empty():
		return
	var y := size.y * 0.5
	var step := size.x / states.size()
	var start := Vector2(step * 0.5, y)
	var end := Vector2(size.x, y)
	draw_line(start, end, Palette.LINE, 6.0, true)
	var lit := 0
	while lit < states.size() and states[lit] == CLAIMED:
		lit += 1
	if lit > 0:
		var reach := end if lit == states.size() else Vector2(step * (lit - 0.5), y)
		draw_line(start, reach, Palette.GOLD, 6.0, true)
	for i in states.size():
		var center := Vector2(step * (i + 0.5), y)
		match states[i]:
			CLAIMED:
				draw_circle(center, 13, Palette.GOLD)
				draw_polyline(
					PackedVector2Array(
						[center + Vector2(-6, 0), center + Vector2(-2, 5), center + Vector2(7, -5)]
					),
					Palette.INK,
					3.0,
					true
				)
			READY:
				draw_circle(center, 13, Palette.INK)
				draw_arc(center, 13, 0, TAU, 32, Palette.GOLD, 3.0, true)
				draw_circle(center, 5, Palette.GOLD)
			_:
				draw_circle(center, 11, Palette.INK)
				draw_arc(center, 11, 0, TAU, 32, Palette.LINE.lightened(0.2), 2.0, true)
