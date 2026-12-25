class_name Library
extends Control
## The library behind the Index: a shelf of old books above a plum reading desk, with the title on
## a pennant and a candle beside the open book.

const WALL := Color("1d0f1a")
const DESK := [Color("2d1a28"), Color("28162a"), Color("301b2b")]
const SPINES := [
	Color("3a1f3a"),
	Color("5a1f22"),
	Color("243a5c"),
	Color("2f4a2c"),
	Color("54451f"),
	Color("4a2448")
]
const BOARD := Color("6e4320")
const PLATE := Color("5e2f56")
const SHELF_Y := 108.0
const PLANK_WIDTH := 150.0
const CANDLE_FOOT := Vector2(-74, 184)

var _candle := Candle.new(true, 320.0)


func _init() -> void:
	name = "Library"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_candle)
	resized.connect(_arrange)


func _arrange() -> void:
	_candle.size = _candle.custom_minimum_size
	_candle.position = (
		Vector2(size.x, 0) + CANDLE_FOOT - Vector2(_candle.size.x / 2, _candle.size.y)
	)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), WALL)
	var pick := RandomNumberGenerator.new()
	pick.seed = 7  # the same books every visit
	var x := float(SideMenu.WIDTH)
	while x < size.x:
		var spine := Rect2(x, 0, pick.randf_range(15, 30), 0)
		spine.size.y = pick.randf_range(66, 98)
		spine.position.y = SHELF_Y - spine.size.y
		var cloth: Color = SPINES[pick.randi() % SPINES.size()]
		draw_rect(spine, cloth.darkened(pick.randf() * 0.25))
		draw_rect(Rect2(spine.position, Vector2(3, spine.size.y)), Color(1, 1, 1, 0.07))
		for band: float in [10.0, 15.0, spine.size.y - 14]:
			var y := spine.position.y + band
			draw_line(
				Vector2(x + 2, y), Vector2(spine.end.x - 2, y), Color(Palette.GOLD, 0.35), 1.0
			)
		x += spine.size.x + 1.5
	var desk := SHELF_Y + 10
	for i in ceili(size.x / PLANK_WIDTH):
		var plank := Rect2(i * PLANK_WIDTH, desk, PLANK_WIDTH - 2, size.y)
		draw_rect(plank, DESK[i % DESK.size()])
	draw_rect(Rect2(0, desk, size.x, 14), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(0, SHELF_Y, size.x, 10), BOARD)
	draw_line(Vector2(0, SHELF_Y + 1), Vector2(size.x, SHELF_Y + 1), Palette.GOLD, 2.0)
	var left := SideMenu.WIDTH + 12.0
	var pennant := PackedVector2Array(
		[
			Vector2(left, 9),
			Vector2(left + 126, 9),
			Vector2(left + 126, 66),
			Vector2(left + 63, 80),
			Vector2(left, 66),
		]
	)
	draw_colored_polygon(pennant, PLATE)
	pennant.append(pennant[0])
	draw_polyline(pennant, Palette.GOLD, 2.0, true)
