class_name RoseWindow
extends Control
## A chapter as a round stained-glass window with one petal per stage and its last boss in the
## middle. Large windows have clickable petals; small ones are only a picture.

signal stage_picked(stage: StageData)

## The window's shape is written for this petal radius and scaled to fit the control.
const BASE_RADIUS := 308.0
const HUB_RADIUS := 118.0

var chapter: ChapterData
var interactive := false


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func show_chapter(p_chapter: ChapterData, p_interactive := false) -> void:
	chapter = p_chapter
	interactive = p_interactive
	Screen.clear(self)
	if interactive:
		for i in chapter.stages.size():
			var petal := Petal.new()
			petal.window = self
			petal.index = i
			petal.name = String(chapter.stages[i].id)
			petal.tooltip_text = chapter.stages[i].display_name
			petal.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			petal.pressed.connect(func() -> void: stage_picked.emit(chapter.stages[petal.index]))
			add_child(petal)
	queue_redraw()


func petal_shape(i: int) -> PackedVector2Array:
	var wide := TAU / chapter.stages.size()
	var from := -PI / 2.0 + (i - 0.5) * wide
	var to := from + wide
	var tip := _at(BASE_RADIUS + 6.0, (from + to) / 2.0)
	var shape := PackedVector2Array([_at(HUB_RADIUS, from)])
	for step in 11:
		var t := step / 10.0
		shape.append(_curve(_at(256, from), _at(306, from + 0.04), tip, t))
	for step in range(1, 11):
		var t := step / 10.0
		shape.append(_curve(tip, _at(306, to - 0.04), _at(256, to), t))
	for step in 9:
		shape.append(_at(HUB_RADIUS, lerpf(to, from, step / 9.0)))
	return shape


static func _curve(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)


func _grow() -> float:
	return minf(size.x, size.y) / 2.0 / (BASE_RADIUS * 1.045)


func _at(radius: float, angle: float) -> Vector2:
	return size / 2.0 + Vector2.from_angle(angle) * radius * _grow()


func _draw() -> void:
	if not chapter:
		return
	var center := size / 2.0
	var grow := _grow()
	var lead := maxf(2.0, 8.0 * grow)
	draw_circle(center, BASE_RADIUS * 1.045 * grow, Palette.INK, true, -1.0, true)
	var next := PackedVector2Array()
	for i in chapter.stages.size():
		var shape := petal_shape(i)
		var state := StageGlass.state(chapter.stages[i])
		_draw_petal(i, shape, state)
		StageGlass.lead(self, shape, lead)
		if state == &"next":
			next = shape
	if next:
		StageGlass.outline(self, next, Palette.GOLD, maxf(2.0, 5.0 * grow))
	_draw_boss(center, grow, lead)


func _draw_petal(i: int, shape: PackedVector2Array, state: StringName) -> void:
	var stage := chapter.stages[i]
	var angle := -PI / 2.0 + i * TAU / chapter.stages.size()
	var troop := stage.boss_troop if stage.is_boss else null
	if state == &"next" and not troop:
		var foes := stage.enemies.filter(func(foe: TroopData) -> bool: return foe != null)
		troop = foes[0] if foes else null
	if interactive and troop and troop.art:
		StageGlass.art(
			self, shape, troop.art, StageGlass.ART_DIM if state == &"locked" else Color.WHITE
		)
	else:
		StageGlass.pane(self, shape, StageGlass.color(i, state), size / 2.0, 60)
	if not interactive:
		return
	var tint := Palette.MUTED if state == &"locked" else Palette.TEXT
	StageGlass.number(self, _at(152, angle), str(i + 1), 28, tint)
	var mark := _at(225, angle)
	if state == &"cleared" and not troop:
		var check := PackedVector2Array([Vector2(-13, 1), Vector2(-4, 10), Vector2(14, -11)])
		draw_polyline(Transform2D(0.0, mark) * check, Palette.TEXT, 6.0, true)
	elif state == &"locked" and not troop:
		draw_arc(mark - Vector2(0, 5), 6.0, PI, TAU, 16, StageGlass.LEAD, 3.0, true)
		draw_rect(Rect2(mark - Vector2(10, 5), Vector2(20, 15)), StageGlass.LEAD)


func _draw_boss(center: Vector2, grow: float, lead: float) -> void:
	var stage: StageData = chapter.stages.back()
	var shape := StageGlass.circle(center, 112.0 * grow)
	draw_colored_polygon(shape, Palette.PANEL)
	if stage.boss_troop and stage.boss_troop.art:
		var lit := interactive or StageGlass.state(stage) != &"locked"
		StageGlass.art(
			self, shape, stage.boss_troop.art, Color.WHITE if lit else StageGlass.ART_DIM
		)
	if interactive:
		var plate := Rect2(center + Vector2(-120, 40) * grow, Vector2(240, 80) * grow)
		var corners := PackedVector2Array(
			[
				plate.position,
				Vector2(plate.end.x, plate.position.y),
				plate.end,
				Vector2(plate.position.x, plate.end.y)
			]
		)
		for piece in Geometry2D.intersect_polygons(shape, corners):
			draw_colored_polygon(piece, Palette.INK)
		var title := stage.display_name.split(" ", false, 1)[-1]
		var font := Palette.DISPLAY_FONT
		var room := 166.0 * grow
		var wide := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var font_size := mini(22, floori(22.0 * room / wide))
		var at := center + Vector2(-room / 2.0, 66.0 * grow)
		draw_string(font, at, title, HORIZONTAL_ALIGNMENT_CENTER, room, font_size, Palette.TEXT)
		var note := center + Vector2(-room / 2.0, 87.0 * grow)
		draw_string(
			Palette.BOLD_FONT,
			note,
			"Chapter boss",
			HORIZONTAL_ALIGNMENT_CENTER,
			room,
			14,
			Palette.MUTED
		)
	StageGlass.lead(self, shape, lead)


## The clickable area of one petal. The window draws the glass.
class Petal:
	extends Button

	var window: RoseWindow
	var index := 0

	func _init() -> void:
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for style in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(style, StyleBoxEmpty.new())

	func _has_point(point: Vector2) -> bool:
		return Geometry2D.is_point_in_polygon(point, window.petal_shape(index))

	func _draw() -> void:
		if is_hovered() or has_focus():
			StageGlass.outline(self, window.petal_shape(index), Palette.PAPER, 4.0)
