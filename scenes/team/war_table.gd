class_name WarTable
extends Container
## The table the team is planned on: green felt in a wooden frame, with the battle diamond inlaid
## in gold under the cards of `formation`.

const FRAME := 14.0
## How far the table reaches past its place in the layout.
const OVERHANG := 10.0
const WOOD := [Color("94592f"), Color("5e341c")]
const FELT := [Color("2b7a70"), Color("0f3834")]
const STEPS := 40
const PADDING := Vector2(16, 22)
## Room for the cards at their closest. The gaps grow with the table but never hold it open, or a
## window made smaller would keep them.
const CARDS_WIDTH := 792.0
const LAND_TIME := 0.26

var formation := HBoxContainer.new()


func _init() -> void:
	name = "WarTable"
	formation.alignment = BoxContainer.ALIGNMENT_CENTER
	formation.sort_children.connect(queue_redraw)
	add_child(formation)


func _get_minimum_size() -> Vector2:
	return Vector2(CARDS_WIDTH, formation.get_combined_minimum_size().y + PADDING.y * 2)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_spread_cards()
		fit_child_in_rect(formation, Rect2(PADDING, size - PADDING * 2))


## Drops a card that just joined the team onto the felt.
func land(card: Control) -> void:
	if not GameState.animated():
		return
	card.offset_transform_enabled = true
	card.offset_transform_scale = Vector2.ONE * 1.22
	card.offset_transform_position = Vector2(0, -16)
	card.z_index = 2
	var tween := card.create_tween().set_parallel()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(card, "offset_transform_scale", Vector2.ONE, LAND_TIME)
	tween.tween_property(card, "offset_transform_position", Vector2.ZERO, LAND_TIME)
	tween.chain().tween_callback(
		func() -> void:
			card.z_index = 0
			Sfx.play(&"place", 0.06)
	)


func _spread_cards() -> void:
	var gap := clampi(int((size.x - CARDS_WIDTH) / 3) + 8, 8, 72)
	if formation.get_theme_constant("separation") != gap:
		formation.add_theme_constant_override("separation", gap)
	queue_redraw()


func _draw() -> void:
	var table := Rect2(Vector2.ZERO, size).grow(OVERHANG)
	_plate(Rect2(table.position + Vector2(0, 9), table.size), 26, Color(0, 0, 0, 0.45))
	_plate(table, 24, WOOD[1])
	_plate(table.grow_individual(-2, -2, -2, -5), 22, WOOD[0])
	var felt := table.grow(-FRAME)
	_plate(felt.grow(2), 13, Palette.GOLD)
	_plate(felt, 12, FELT[1])
	_draw_light(felt.grow(-4))
	var middle := _middle()
	var reach := felt.size.y / 2 - 12
	Engraving.rays(self, middle, 40, reach, 72, 1.0, 0.8, Color(Palette.GOLD, 0.35))
	_draw_ellipse(middle, Vector2(felt.size.x * 0.4, reach), Color(Palette.GOLD, 0.5))
	_draw_ellipse(middle, Vector2(felt.size.x * 0.4 - 7, reach - 7), Color(Palette.GOLD, 0.25))
	_draw_diamond()
	draw_rect(felt.grow(-7), Color(Palette.GOLD, 0.6), false, 1.0)
	for corner in 4:
		var at := felt.position + felt.size * Vector2(int(corner in [1, 2]), int(corner > 1))
		at += (felt.get_center() - at).sign() * 20
		draw_circle(at, 7, Palette.GOLD, true, -1.0, true)
		draw_circle(at, 5, WOOD[1], true, -1.0, true)


func _plate(area: Rect2, radius: int, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style, area)


## Lights the felt from the middle.
func _draw_light(area: Rect2) -> void:
	var middle := area.get_center()
	var rim := PackedVector2Array()
	for i in STEPS + 1:
		rim.append(middle + Vector2.from_angle(i * TAU / STEPS) * area.size / 2)
	var dim := Color(FELT[0], 0)
	for i in STEPS:
		draw_primitive([middle, rim[i], rim[i + 1]], [FELT[0], dim, dim], PackedVector2Array())


func _draw_ellipse(middle: Vector2, reach: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 97:
		points.append(middle + Vector2.from_angle(i * TAU / 96) * reach)
	draw_polyline(points, color, 1.5, true)


func _middle() -> Vector2:
	if formation.get_child_count() < 2:
		return size / 2
	var middles := formation.get_child(1) as Control
	return formation.position + middles.position + middles.size / 2


## Gold lines from Back over both Middles to Front.
func _draw_diamond() -> void:
	if formation.get_child_count() < 3:
		return
	var middle := _middle()
	var reach := formation.get_child(1).size as Vector2
	var back := formation.get_child(0) as Control
	var front := formation.get_child(2) as Control
	var points := PackedVector2Array(
		[
			formation.position + back.position + back.size / 2,
			middle - Vector2(0, reach.y / 2),
			formation.position + front.position + front.size / 2,
			middle + Vector2(0, reach.y / 2),
		]
	)
	points.append(points[0])
	draw_polyline(points, Color(Palette.GOLD, 0.75), 2.0, true)
	Engraving.star(self, middle, 26)
