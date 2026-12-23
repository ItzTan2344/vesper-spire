class_name StageGlass
extends RefCounted
## Stained glass shared by the road's medallions and the chapter windows: a pane lights up when
## its stage is cleared.

const LIT: Array[Color] = [Color("c2402f"), Color("2467b5"), Color("23855a"), Color("7b3bb8")]
const NEXT := Color("f2a71b")
const DARK := Color("40306f")
const LEAD := Color("8d7cc0")
## Multiplied into boss art whose stage is not cleared yet.
const ART_DIM := Color(0.42, 0.36, 0.62)


## &"cleared", &"next" (open, not cleared yet) or &"locked".
static func state(stage: StageData) -> StringName:
	var save := GameState.save
	if save.cleared.has(stage.id):
		return &"cleared"
	var stages := GameState.catalog.stages
	return &"next" if StageFlow.is_unlocked(save, stages, stages.find(stage)) else &"locked"


static func color(index: int, stage_state: StringName) -> Color:
	match stage_state:
		&"cleared":
			return LIT[index % LIT.size()]
		&"next":
			return NEXT
	return DARK


static func circle(center: Vector2, radius: float, steps := 48) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in steps:
		points.append(center + Vector2.from_angle(TAU * i / steps) * radius)
	return points


## A flat pane with light rays fanning out from `source`.
static func pane(
	canvas: CanvasItem, shape: PackedVector2Array, fill: Color, source: Vector2, rays: int
) -> void:
	canvas.draw_colored_polygon(shape, fill)
	var light := Color(1, 1, 1, 0.05 if fill == DARK else 0.18)
	for i in rays:
		var wedge := PackedVector2Array([source])
		for edge in [0.0, 0.5]:
			wedge.append(source + Vector2.from_angle(TAU * (i + edge) / rays) * 1000.0)
		for piece in Geometry2D.intersect_polygons(shape, wedge):
			# Rays that only graze an edge leave slivers too thin to draw.
			if not Geometry2D.triangulate_polygon(piece).is_empty():
				canvas.draw_colored_polygon(piece, light)


## Troop art cropped to fill `shape`.
static func art(
	canvas: CanvasItem, shape: PackedVector2Array, texture: Texture2D, tint := Color.WHITE
) -> void:
	var box := Rect2(shape[0], Vector2.ZERO)
	for point in shape:
		box = box.expand(point)
	var size := texture.get_size()
	size *= maxf(box.size.x / size.x, box.size.y / size.y)
	var origin := box.get_center() - size / 2.0
	var uvs := PackedVector2Array()
	for point in shape:
		uvs.append((point - origin) / size)
	canvas.draw_polygon(shape, PackedColorArray([tint]), uvs, texture)


## The dark lead around a pane, with a thin light edge outside it.
static func lead(canvas: CanvasItem, shape: PackedVector2Array, width: float) -> void:
	outline(canvas, shape, LEAD, width + 3.0)
	outline(canvas, shape, Palette.INK, width)


static func outline(
	canvas: CanvasItem, shape: PackedVector2Array, line: Color, width: float
) -> void:
	var closed := shape.duplicate()
	closed.append(shape[0])
	closed.append(shape[1])
	canvas.draw_polyline(closed, line, width, true)


## A stage number in the title font, centered on `center`.
static func number(
	canvas: CanvasItem, center: Vector2, text: String, font_size: int, tint := Palette.TEXT
) -> void:
	var font := Palette.DISPLAY_FONT
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := center + Vector2(-width / 2.0, font_size * 0.32)
	canvas.draw_string_outline(
		font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Palette.INK
	)
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
