@tool
class_name EngravedStyle
extends StyleBox
## A gilded plate for buttons and panels: notched corners, a lit fill, an outer line and a finer
## line just inside it. Drawn, not a texture, so it stays sharp at any window size.

const INNER_GAP := 4.0

@export var fill := Color.BLACK
## The fill's far end, bottom right. Same as `fill` for a flat plate.
@export var fill_lit := Color.BLACK
@export var line := Color.WHITE
@export var inner := Color.TRANSPARENT
@export var notch := 5.0
@export var line_width := 1.5
@export var shadow := 0.0


func _draw(to: RID, rect: Rect2) -> void:
	if shadow > 0.0:
		var under := _outline(Rect2(rect.position + Vector2(0, shadow), rect.size), notch)
		RenderingServer.canvas_item_add_polygon(to, under, [Color(0, 0, 0, 0.35)])
	var points := _outline(rect.grow(-line_width / 2), notch)
	if fill.a > 0.0:
		var colors := PackedColorArray()
		for point in points:
			var along := (point - rect.position) / rect.size.max(Vector2.ONE)
			colors.append(fill.lerp(fill_lit, clampf((along.x + along.y) / 2, 0, 1)))
		RenderingServer.canvas_item_add_polygon(to, points, colors)
	_stroke(to, points, line, line_width)
	if inner.a > 0.0 and minf(rect.size.x, rect.size.y) > INNER_GAP * 4:
		_stroke(to, _outline(rect.grow(-INNER_GAP), notch), inner, 1.0)


## A rectangle with a square bite out of each corner.
static func _outline(rect: Rect2, bite: float) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	var n := minf(bite, minf(rect.size.x, rect.size.y) / 3)
	return PackedVector2Array(
		[
			Vector2(a.x + n, a.y),
			Vector2(b.x - n, a.y),
			Vector2(b.x - n, a.y + n),
			Vector2(b.x, a.y + n),
			Vector2(b.x, b.y - n),
			Vector2(b.x - n, b.y - n),
			Vector2(b.x - n, b.y),
			Vector2(a.x + n, b.y),
			Vector2(a.x + n, b.y - n),
			Vector2(a.x, b.y - n),
			Vector2(a.x, a.y + n),
			Vector2(a.x + n, a.y + n),
		]
	)


static func _stroke(to: RID, points: PackedVector2Array, color: Color, width: float) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	closed.append(points[1])
	RenderingServer.canvas_item_add_polyline(to, closed, [color], width, true)
