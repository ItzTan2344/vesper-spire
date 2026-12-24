class_name WaxSeal
extends Control
## A red wax seal. Fills its rect.

const WAX := Color("a51a2b")
const FACE := Color("c42c3c")
const EDGE := Color("7d0f1d")
const SHINE := Color("ff9aa0")


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var middle := size / 2
	var radius := minf(size.x, size.y) / 2
	var blob := PackedVector2Array()
	for i in 72:
		var angle := i * TAU / 72
		var wobble := 0.93 + 0.045 * sin(angle * 7 + 0.6) + 0.025 * sin(angle * 11 + 2)
		blob.append(middle + Vector2.from_angle(angle) * radius * wobble)
	draw_colored_polygon(blob, WAX)
	blob.append(blob[0])
	draw_polyline(blob, WAX, 1.5, true)
	draw_circle(middle, radius * 0.69, FACE, true, -1.0, true)
	draw_arc(middle, radius * 0.69, 0, TAU, 64, EDGE, radius * 0.07, true)
	draw_arc(middle, radius * 0.55, PI * 1.08, PI * 1.45, 16, SHINE, radius * 0.08, true)
