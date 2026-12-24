class_name Engraving
extends RefCounted
## The gilded line work every room shares: borders with fan corners, rays and four-point stars.
## Each function draws on a CanvasItem from inside its draw callback.

const CORNER_ARCS := [0.5, 0.75, 1.0]


## A double border, `inset` pixels in, with a fan of arcs in each corner.
static func border(on: CanvasItem, area: Rect2, inset := 6.0, color := Palette.GOLD) -> void:
	var outer := area.grow(-inset)
	on.draw_rect(outer, color, false, 2.0, true)
	on.draw_rect(outer.grow(-4), Color(color, 0.7), false, 1.0, true)
	var fan := minf(24.0, outer.size.x / 6)
	for i in 4:
		var corner := outer.position + outer.size * Vector2(int(i in [1, 2]), int(i > 1))
		for share: float in CORNER_ARCS:
			on.draw_arc(corner, fan * share, i * PI / 2, (i + 1) * PI / 2, 12, color, 1.3, true)


## `count` rays around `center`. Every second one reaches only `short` of the way out.
static func rays(
	on: CanvasItem,
	center: Vector2,
	from: float,
	to: float,
	count: int,
	width := 1.4,
	short := 0.84,
	color := Palette.GOLD
) -> void:
	for i in count:
		var way := Vector2.from_angle(i * TAU / count - PI / 2)
		var reach := to if i % 2 == 0 else lerpf(from, to, short)
		on.draw_line(center + way * from, center + way * reach, color, width, true)


static func star(
	on: CanvasItem, center: Vector2, radius: float, color := Palette.GOLD, filled := true
) -> void:
	var points := PackedVector2Array()
	for i in 8:
		var reach := radius if i % 2 == 0 else radius * 0.31
		points.append(center + Vector2.from_angle(i * TAU / 8 - PI / 2) * reach)
	if filled:
		on.draw_colored_polygon(points, color)
	else:
		points.append(points[0])
		on.draw_polyline(points, color, 1.4, true)


static func ring(
	on: CanvasItem, center: Vector2, radius: float, width := 2.0, color := Palette.GOLD
) -> void:
	on.draw_arc(center, radius, 0, TAU, 128, color, width, true)


## A disc shaded from `inner` in the middle to `outer` at the rim.
static func disc(
	on: CanvasItem, center: Vector2, radius: float, inner: Color, outer: Color
) -> void:
	var steps := 96
	var rim := center + Vector2(radius, 0)
	for i in steps:
		var next := center + Vector2.from_angle((i + 1) * TAU / steps) * radius
		on.draw_primitive([center, rim, next], [inner, outer, outer], PackedVector2Array())
		rim = next
	on.draw_arc(center, radius, 0, TAU, steps, outer, 1.5, true)
