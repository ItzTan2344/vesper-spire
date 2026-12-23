class_name SpireTower
extends Control
## A drawn tower for the Spire screen: a window of stacked floors around the selected one.
## Cleared floors glow warm, the next floor is lit, floors above it fade into mist. Boss floors
## fly red banners, and in an Ascent the boon floors carry a violet gem. Clicking an open floor
## emits `floor_picked`.

signal floor_picked(floor_number: int)

## Floors shown at once. The selected floor sits BELOW_SELECTED rows above the bottom.
const ROWS := 8
const BELOW_SELECTED := 2
const CAP_HEIGHT := 70.0
const BASE_HEIGHT := 26.0
const STONE := Color("5a478f")
const STONE_LIT := Color("8a5a6c")
const MIST := Color("33265f")

var selected := 1
## The highest cleared floor. Floors up to best + 1 are open.
var best := 0
var boss_every := 10
## 0 hides boon gems; otherwise every Nth floor is marked as a boon floor.
var boon_every := 0
## Draws every floor shut, with a lock over the tower.
var sealed := false
## False stops clicks (the Ascent climbs in order).
var pickable := true


func _ready() -> void:
	custom_minimum_size = custom_minimum_size.max(Vector2(280, 400))
	mouse_filter = MOUSE_FILTER_STOP


func setup(p_selected: int, p_best: int, p_boss_every: int, p_boon_every := 0) -> SpireTower:
	selected = maxi(p_selected, 1)
	best = p_best
	boss_every = maxi(p_boss_every, 1)
	boon_every = p_boon_every
	queue_redraw()
	return self


## The lowest floor drawn.
func first_floor() -> int:
	return maxi(1, selected - BELOW_SELECTED)


func visible_floors() -> Array[int]:
	var floors: Array[int] = []
	for i in ROWS:
		floors.append(first_floor() + i)
	return floors


## The floor under local `y`, or 0 outside the floor bands.
func floor_at(y: float) -> int:
	var row := int(floor((_bands_bottom() - y) / _row_height()))
	if row < 0 or row >= ROWS:
		return 0
	return first_floor() + row


func is_open(floor_number: int) -> bool:
	return not sealed and floor_number >= 1 and floor_number <= best + 1


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if not click or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var floor_number := floor_at(click.position.y)
	if pickable and is_open(floor_number) and floor_number != selected:
		floor_picked.emit(floor_number)
		accept_event()


func _get_tooltip(at_position: Vector2) -> String:
	var floor_number := floor_at(at_position.y)
	if floor_number == 0 or sealed:
		return ""
	var text := "Floor %d" % floor_number
	if floor_number % boss_every == 0:
		text += " · Boss"
	if boon_every and floor_number % boon_every == 0:
		text += " · Boon after clearing"
	if floor_number <= best:
		text += " · Cleared"
	elif floor_number == best + 1:
		text += " · Next climb"
	else:
		text += " · Locked"
	return text


func _bands_bottom() -> float:
	return size.y - BASE_HEIGHT


func _row_height() -> float:
	return (size.y - CAP_HEIGHT - BASE_HEIGHT) / ROWS


## Half width of the tower at row `t` (0 at the bottom, 1 at the top): it tapers upward.
func _half_width(t: float) -> float:
	return lerpf(size.x * 0.40, size.x * 0.27, t)


func _draw() -> void:
	var cx := size.x * 0.5
	var rh := _row_height()
	var bottom := _bands_bottom()
	_draw_cap(cx, bottom - rh * ROWS)
	_draw_base(cx, bottom)
	var font := Palette.BOLD_FONT
	for i in ROWS:
		var floor_number := first_floor() + i
		var y0 := bottom - rh * i
		var y1 := y0 - rh
		var w0 := _half_width(float(i) / ROWS)
		var w1 := _half_width(float(i + 1) / ROWS)
		var fill := _floor_color(floor_number)
		var band := PackedVector2Array(
			[
				Vector2(cx - w0, y0 - 2),
				Vector2(cx + w0, y0 - 2),
				Vector2(cx + w1, y1 + 2),
				Vector2(cx - w1, y1 + 2),
			]
		)
		draw_colored_polygon(band, fill)
		# A ledge under every floor and a lit window in the middle.
		draw_line(Vector2(cx - w0 - 4, y0 - 1), Vector2(cx + w0 + 4, y0 - 1), Palette.LINE, 3.0)
		_draw_window(Vector2(cx, (y0 + y1) * 0.5), rh, floor_number)
		var is_boss := floor_number % boss_every == 0
		if is_boss:
			_draw_banner(Vector2(cx - w1 + 2, y1 + 4), -1.0, rh)
			_draw_banner(Vector2(cx + w1 - 2, y1 + 4), 1.0, rh)
		if boon_every and floor_number % boon_every == 0 and not sealed:
			_draw_gem(Vector2(cx + w0 - 14, (y0 + y1) * 0.5))
		var tone := Palette.TEXT if is_open(floor_number) else Palette.MUTED.darkened(0.3)
		if floor_number == selected and not sealed:
			tone = Palette.GOLD
			var outline := band.duplicate()
			outline.append(band[0])
			draw_polyline(outline, Palette.GOLD, 2.5, true)
			draw_colored_polygon(
				PackedVector2Array(
					[
						Vector2(cx - w0 - 16, (y0 + y1) * 0.5 - 7),
						Vector2(cx - w0 - 4, (y0 + y1) * 0.5),
						Vector2(cx - w0 - 16, (y0 + y1) * 0.5 + 7),
					]
				),
				Palette.GOLD
			)
		var number_x := cx - w0 + 20
		draw_string(
			font, Vector2(number_x, (y0 + y1) * 0.5 + 6), str(floor_number), 0, -1, 16, tone
		)
	if sealed:
		var lock := Vector2(cx, bottom - rh * ROWS * 0.5)
		draw_circle(lock, 30, Palette.INK)
		draw_arc(lock, 30, 0, TAU, 32, Palette.OMEN, 2.0, true)
		draw_rect(Rect2(lock + Vector2(-11, -2), Vector2(22, 16)), Palette.OMEN)
		draw_arc(lock + Vector2(0, -3), 8, PI, TAU, 12, Palette.OMEN, 3.0, true)


func _floor_color(floor_number: int) -> Color:
	if sealed or floor_number > best + 1:
		# Locked floors fade into the mist the higher they are.
		var above := floor_number - best - 1
		return STONE.lerp(MIST, clampf(0.35 + above * 0.15, 0.0, 0.9))
	if floor_number == best + 1:
		return STONE.lerp(Palette.OMEN, 0.25)
	var tint := STONE_LIT
	if floor_number % boss_every == 0:
		tint = tint.lerp(Palette.BAD, 0.25)
	return tint


func _draw_window(center: Vector2, rh: float, floor_number: int) -> void:
	var h := rh * 0.5
	var rect := Rect2(center + Vector2(-7, -h * 0.5), Vector2(14, h))
	var light := Palette.INK
	if not sealed and floor_number <= best:
		light = Palette.GOLD.darkened(0.15)
	elif is_open(floor_number):
		light = Palette.OMEN.lightened(0.2)
	draw_rect(rect, light)
	draw_circle(rect.position + Vector2(7, 0), 7, light)


func _draw_banner(top: Vector2, side: float, rh: float) -> void:
	var length := rh * 0.8
	var points := PackedVector2Array(
		[
			top,
			top + Vector2(side * 10, 0),
			top + Vector2(side * 10, length),
			top + Vector2(side * 5, length - 6),
			top + Vector2(0, length),
		]
	)
	draw_colored_polygon(points, Palette.BAD.darkened(0.1 if not sealed else 0.6))
	draw_line(top + Vector2(0, -3), top + Vector2(0, length), Palette.GOLD_DEEP, 2.0)


func _draw_gem(center: Vector2) -> void:
	var points := PackedVector2Array(
		[
			center + Vector2(0, -7),
			center + Vector2(6, 0),
			center + Vector2(0, 7),
			center + Vector2(-6, 0)
		]
	)
	draw_colored_polygon(points, Palette.OMEN)
	draw_line(center + Vector2(-3, -1), center + Vector2(0, -4), Color(1, 1, 1, 0.7), 1.5)


func _draw_cap(cx: float, top_band: float) -> void:
	# The spire's peak, lost in cloud: there is always another floor.
	var w := _half_width(1.0) + 6
	var peak := Vector2(cx, top_band - CAP_HEIGHT + 14)
	var eave_l := Vector2(cx - w, top_band + 2)
	var eave_r := Vector2(cx + w, top_band + 2)
	draw_colored_polygon(PackedVector2Array([eave_l, eave_r, peak]), MIST.lerp(Palette.OMEN, 0.2))
	draw_colored_polygon(
		PackedVector2Array([Vector2(cx, top_band + 2), eave_r, peak]), MIST.lerp(Palette.INK, 0.4)
	)
	draw_polyline(PackedVector2Array([eave_l, peak, eave_r]), Palette.GOLD_DEEP, 2.0, true)
	# A beacon at the tip, then a soft cloud band across the roof.
	for i in 3:
		draw_circle(peak, 9.0 - i * 3, Color(Palette.OMEN.lightened(0.3), 0.2 + i * 0.3))
	draw_line(peak, peak + Vector2(0, -12), Palette.GOLD, 2.0)
	for i in 2:
		var band_y := top_band - 16 - i * 20
		var cloud := Color(Palette.OMEN, 0.12 - i * 0.04)
		draw_set_transform(Vector2(cx + (i * 2 - 1) * 12, band_y), 0.0, Vector2(3.2, 0.7))
		draw_circle(Vector2.ZERO, 22, cloud)
		draw_set_transform(Vector2.ZERO)


func _draw_base(cx: float, bottom: float) -> void:
	var w := _half_width(0.0) + 14
	var ground := Palette.INK if first_floor() == 1 else MIST
	draw_rect(Rect2(cx - w, bottom, w * 2, BASE_HEIGHT * 0.6), ground)
	draw_line(Vector2(cx - w, bottom), Vector2(cx + w, bottom), Palette.GOLD_DEEP, 2.0)
	if first_floor() > 1:
		# More floors continue below the window.
		var dots := Palette.MUTED.darkened(0.2)
		for i in 3:
			draw_circle(Vector2(cx - 10 + i * 10, bottom + BASE_HEIGHT * 0.75), 2, dots)
