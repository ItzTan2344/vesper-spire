class_name ArchPortrait
extends Control
## A troop's picture under a gilded arch, with rays behind it. Fills its height.

const RAYS := 64
const SHAPE := 0.92

var _troop: TroopData
var _art: Control


func _init(troop: TroopData, least := 112.0) -> void:
	_troop = troop
	custom_minimum_size = Vector2(least, least)
	size_flags_vertical = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_PASS
	tooltip_text = (
		"%s (%s, %s)"
		% [
			troop.display_name,
			String(troop.element).capitalize(),
			Screen.family_name(troop.family),
		]
	)


func _ready() -> void:
	if not _troop.art:
		_art = Screen.portrait(_troop)
		add_child(_art)
	resized.connect(_arrange)
	_arrange()


func _frame() -> Rect2:
	var tall := size.y - 12
	var wide := minf(tall * SHAPE, size.x - 24)
	tall = minf(tall, wide * 1.35)
	return Rect2((size - Vector2(wide, tall)) / 2, Vector2(wide, tall))


func _arrange() -> void:
	if _art:
		var frame := _frame().grow(-6)
		_art.position = frame.position + Vector2(0, frame.size.y * 0.2)
		_art.size = frame.size * Vector2(1, 0.8)
	queue_redraw()


func _draw() -> void:
	var frame := _frame()
	var reach := size.x / 2 + 4
	var middle := frame.get_center()
	Engraving.rays(
		self, middle, frame.size.x * 0.4, reach, RAYS, 1.0, 0.8, Color(Palette.GOLD, 0.4)
	)
	draw_colored_polygon(_arch(frame), Palette.INK)
	var inner := _arch(frame.grow(-4))
	if _troop.art:
		draw_colored_polygon(inner, Color.WHITE, _cover(inner, frame.grow(-4)), _troop.art)
	else:
		draw_colored_polygon(inner, Palette.element(_troop.element).darkened(0.55))
	inner.append(inner[0])
	draw_polyline(inner, Palette.GOLD, 2.5, true)


static func _arch(area: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var radius := area.size.x / 2
	for i in 25:
		var way := Vector2.from_angle(PI + i * PI / 24)
		points.append(area.position + Vector2(radius, radius) + way * radius)
	points.append(area.end)
	points.append(Vector2(area.position.x, area.end.y))
	return points


## Texture coordinates that crop the art to `area` without stretching it.
func _cover(points: PackedVector2Array, area: Rect2) -> PackedVector2Array:
	var art := _troop.art.get_size()
	var shown := area.size / maxf(area.size.x / art.x, area.size.y / art.y) / art
	var uvs := PackedVector2Array()
	for point in points:
		uvs.append((Vector2.ONE - shown) / 2 + (point - area.position) / area.size * shown)
	return uvs
