class_name OpenBook
extends MarginContainer
## The open book the Index is written in: a gilded cover, two curved pages and the leaf that turns
## between them. Fill `body` with a page's content.

const COVER := Color("4a1f36")
const RIM := 13.0
const COLUMNS := 28
const TURN_TIME := 0.42
## The page's color from its outer edge (0) to the gutter (1).
const SHADES := {
	0.0: Color("c9a166"),
	0.05: Color("ecd29a"),
	0.3: Color("f5e3b6"),
	0.78: Color("ecd29a"),
	0.92: Color("cfa565"),
	1.0: Color("9d6c39"),
}

var body := VBoxContainer.new()

var _leaf := Control.new()
## How far the leaf has turned, 0 to 1.
var _turned := 1.0
var _forward := true
var _tween: Tween


func _init() -> void:
	name = "OpenBook"
	for side in ["left", "right"]:
		add_theme_constant_override("margin_" + side, 40)
	add_theme_constant_override("margin_top", 34)
	add_theme_constant_override("margin_bottom", 28)
	body.add_theme_constant_override("separation", 10)
	add_child(body)
	_leaf.mouse_filter = MOUSE_FILTER_IGNORE
	_leaf.draw.connect(_draw_leaf)
	_leaf.visible = false
	add_child(_leaf)
	resized.connect(queue_redraw)


## Turns one leaf over the pages, whose content has already changed.
func turn(forward := true) -> void:
	if not GameState.animated():
		return
	if _tween:
		_tween.kill()
	_forward = forward
	_leaf.visible = true
	_tween = create_tween()
	_tween.tween_method(_turn_to, 0.0, 1.0, TURN_TIME).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_IN_OUT
	)
	_tween.tween_callback(_leaf.hide)


func _turn_to(share: float) -> void:
	_turned = share
	_leaf.queue_redraw()


func _pages() -> Rect2:
	return Rect2(Vector2.ZERO, size).grow(-RIM)


func _draw() -> void:
	var cover := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(Vector2(0, 8), size), Color(0, 0, 0, 0.35))
	draw_rect(cover, COVER)
	Engraving.border(self, cover, 2.0)
	var pages := _pages()
	var spine := pages.get_center().x
	# The edges of the leaves underneath show along the foot of the book.
	for under in [7.0, 4.5, 2.0]:
		for edge: float in [pages.position.x, pages.end.x]:
			_draw_page(self, spine, edge, pages, Color(0.8, 0.72, 0.6), under)
	for edge: float in [pages.position.x, pages.end.x]:
		_draw_page(self, spine, edge, pages, Color.WHITE, 0.0)
	draw_line(
		Vector2(spine, pages.position.y + 9),
		Vector2(spine, pages.end.y),
		Color(Parchment.INK, 0.45),
		1.5
	)


func _draw_leaf() -> void:
	var pages := _pages()
	pages.position -= _leaf.position
	var spine := pages.get_center().x
	var swing := cos(_turned * PI) * (1.0 if _forward else -1.0)
	var edge := spine + pages.size.x / 2 * swing
	var tint := Color.WHITE.darkened(sin(_turned * PI) * 0.22)
	_draw_page(_leaf, spine, edge, pages, tint, 0.0, sin(_turned * PI) * 26.0)


## One page from the spine to `edge`, curving down into the gutter. `lift` raises its outer edge.
static func _draw_page(
	on: Control, spine: float, edge: float, pages: Rect2, tint: Color, under: float, lift := 0.0
) -> void:
	if absf(edge - spine) < 1.0:
		return
	var top := pages.position.y
	var foot := pages.end.y - 8 + under
	var last := PackedVector2Array()
	var last_color := Color.WHITE
	for i in COLUMNS + 1:
		var share := float(i) / COLUMNS
		var bend := 9.0 * pow(share, 5) - 5.0 * sin(share * PI) - lift * (1.0 - share)
		var x := lerpf(edge, spine, share)
		var next := PackedVector2Array([Vector2(x, top + 5 + bend), Vector2(x, foot + bend)])
		var color := _shade(share) * tint
		if i > 0:
			on.draw_polygon(
				[last[0], next[0], next[1], last[1]], [last_color, color, color, last_color]
			)
		last = next
		last_color = color


static func _shade(share: float) -> Color:
	var stops := SHADES.keys()
	for i in range(1, stops.size()):
		if share <= stops[i]:
			var between := inverse_lerp(stops[i - 1], stops[i], share)
			return SHADES[stops[i - 1]].lerp(SHADES[stops[i]], between)
	return SHADES[1.0]
