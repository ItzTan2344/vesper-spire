class_name ResultBanner
extends Control
## Drawn behind the results title: a ribbon with folded tails, and on a victory slow gold rays
## and twinkling sparkles. A defeat gets a dark, drooping, cracked ribbon instead.
## Reduce Effects keeps the rays still.

const RAYS := 14
const RAY_LENGTH := 240.0
const SPIN := 0.12
const SPARKLES := [
	Vector2(-0.42, -0.55), Vector2(0.38, -0.7), Vector2(-0.3, 0.6), Vector2(0.45, 0.45)
]

var won := true
var _time := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	show_behind_parent = true
	set_process(false)


## Sets the title text on the parent label and restyles the banner for the outcome.
func show_result(title: String, p_won: bool) -> void:
	(get_parent() as Label).text = title
	won = p_won
	_time = 0.0
	set_process(won and not GameState.save.reduce_effects)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	if won:
		_draw_rays(center)
	_draw_ribbon(center)
	if won:
		for i in SPARKLES.size():
			var twinkle := 0.55 + 0.45 * sin(_time * 2.2 + i * 1.7)
			var at: Vector2 = center + SPARKLES[i] * Vector2(size.x * 0.5, size.y)
			_draw_sparkle(at, 7.0 + i % 2 * 3.0, Color(Palette.GOLD.lightened(0.4), twinkle))


func _draw_rays(center: Vector2) -> void:
	draw_set_transform(center, _time * SPIN, Vector2(1.0, 0.6))
	var half := PI / RAYS * 0.5
	for i in RAYS:
		var angle := TAU * i / RAYS
		var tone := Color(Palette.GOLD, 0.16 if i % 2 == 0 else 0.08)
		var points := PackedVector2Array(
			[
				Vector2.ZERO,
				Vector2.from_angle(angle - half) * RAY_LENGTH,
				Vector2.from_angle(angle + half) * RAY_LENGTH,
			]
		)
		var colors := PackedColorArray([tone, Color(tone, 0.0), Color(tone, 0.0)])
		draw_polygon(points, colors)
	draw_set_transform(Vector2.ZERO)


func _draw_ribbon(center: Vector2) -> void:
	var w := minf(size.x - 80.0, 420.0) * 0.5
	var h := 30.0
	var droop := 4.0 if won else 12.0
	var face := Palette.GOLD_DEEP.darkened(0.45) if won else Color("4a1c26")
	var tail := face.darkened(0.35)
	var edge := Palette.GOLD if won else Color("e8a0a0", 0.55)
	for side: float in [-1.0, 1.0]:
		var inner := center.x + side * (w - 10)
		var outer := center.x + side * (w + 38)
		var top := center.y - h * 0.5 + droop + 10
		var points := PackedVector2Array(
			[
				Vector2(inner, top),
				Vector2(outer, top + droop),
				Vector2(outer - side * 14, top + h * 0.5 + droop),
				Vector2(outer, top + h + droop),
				Vector2(inner, top + h),
			]
		)
		draw_colored_polygon(points, tail)
		if not won:
			# A crack across each tail.
			var crack := PackedVector2Array(
				[
					Vector2(inner + side * 8, top + 4),
					Vector2(inner + side * 16, top + h * 0.45),
					Vector2(inner + side * 12, top + h * 0.6),
					Vector2(inner + side * 22, top + h - 2),
				]
			)
			draw_polyline(crack, Palette.INK, 2.0, true)
	var body := Rect2(center.x - w, center.y - h * 0.5 - 4, w * 2, h + 8)
	draw_rect(body, face)
	draw_line(body.position, body.position + Vector2(body.size.x, 0), edge, 2.0)
	var bottom := body.position + Vector2(0, body.size.y)
	draw_line(bottom, bottom + Vector2(body.size.x, 0), edge, 2.0)


func _draw_sparkle(at: Vector2, radius: float, tone: Color) -> void:
	var thin := radius * 0.22
	draw_colored_polygon(
		PackedVector2Array(
			[
				at + Vector2(0, -radius),
				at + Vector2(thin, -thin),
				at + Vector2(radius, 0),
				at + Vector2(thin, thin),
				at + Vector2(0, radius),
				at + Vector2(-thin, thin),
				at + Vector2(-radius, 0),
				at + Vector2(-thin, -thin),
			]
		),
		tone
	)
