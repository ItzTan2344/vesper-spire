class_name Album
extends Control
## The green cloth cover of the card album behind the Troops screen.

const CLOTH: Array[Color] = [Color("22402c"), Color("264630"), Color("1f3b29")]
const SEAM := Color("14261a")
const PAGE := Color("14291d")
const MOUNT := Color("8a6633")
const PANEL_WIDTH := 143.0
## How far the page reaches past the list of cards, at the sides and the top.
const OVERHANG := 10.0
## The page runs off the foot of the window.
const FOOT := 60.0


func _init() -> void:
	name = "Album"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SEAM)
	for i in ceili(size.x / PANEL_WIDTH):
		var strip := Rect2(i * PANEL_WIDTH, 0, PANEL_WIDTH - 2, size.y)
		draw_rect(strip, CLOTH[i % CLOTH.size()])
	var shade := Color(0, 0, 0, 0.35)
	var corners := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	draw_polygon(corners, [Color.TRANSPARENT, Color.TRANSPARENT, shade, shade])


## Draws the framed page on `box`, which holds the list of cards.
static func draw_page(box: Control) -> void:
	var page := Rect2(-OVERHANG, 0, box.size.x + OVERHANG * 2, box.size.y + FOOT)
	box.draw_rect(Rect2(page.position + Vector2(3, 6), page.size), Color(0, 0, 0, 0.35))
	box.draw_rect(page, PAGE)
	Engraving.border(box, page, 2.0)


## Brass photo corners that hold a card on the page. Drawn under it, so only their tips show.
static func draw_mounts(holder: Control) -> void:
	var area := Rect2(Vector2.ZERO, holder.size).grow(4)
	for i in 4:
		var side := Vector2(int(i in [1, 2]), int(i > 1))
		var tip := area.position + area.size * side
		var way := Vector2.ONE - side * 2
		holder.draw_colored_polygon(
			[tip, tip + Vector2(way.x * 26, 0), tip + Vector2(0, way.y * 26)], MOUNT
		)
