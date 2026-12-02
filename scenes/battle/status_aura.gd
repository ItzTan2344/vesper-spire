class_name StatusAura
extends Control
## Lasting looped visuals on a battle card for each status it carries (Update 035).
## Drawn over the card; the small badges stay the exact readout.

## Stat -> chevron colour for the stat statuses.
const STAT_TINTS := {&"atk": Color("ff8a5c"), &"def": Color("6cc4ff"), &"spd": Color("7ee8b0")}
const BURN_TINT := Color("ff7a3d")
const STUN_TINT := Color("ffe27a")

var statuses: Array[int] = []
var _time := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(false)


func add(status: int) -> void:
	if status not in statuses:
		statuses.append(status)
	set_process(true)
	queue_redraw()


func remove(status: int) -> void:
	statuses.erase(status)
	set_process(not statuses.is_empty())
	queue_redraw()


func clear() -> void:
	statuses.clear()
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for status in statuses:
		match status:
			EffectData.Status.BURN:
				_draw_burn()
			EffectData.Status.STUN:
				_draw_stun()
			_:
				var stat: Array = EffectData.STAT_EFFECTS.get(status, [])
				if stat:
					_draw_stat(STAT_TINTS.get(stat[0], Color.WHITE), stat[1] > 0, stat[0] == &"def")


## Flames lick up both side edges so the stats and HP bar stay readable.
func _draw_burn() -> void:
	var glow := 0.45 + 0.2 * sin(_time * 7.0)
	draw_rect(
		Rect2(Vector2(-2, -2), size + Vector2(4, 4)), Color(BURN_TINT, glow), false, 3.0, true
	)
	for edge in 2:
		var x := -2.0 if edge == 0 else size.x + 2.0
		var inward := 1.0 if edge == 0 else -1.0
		for i in 5:
			var y := lerpf(size.y * 0.35, size.y - 6.0, i / 4.0)
			var flick := sin(_time * 9.0 + i * 1.7 + edge * 2.0) * 0.5 + 0.5
			var h := 18.0 + flick * 14.0
			var sway := sin(_time * 5.0 + i + edge) * 3.0 - inward * 5.0
			var outer := PackedVector2Array(
				[Vector2(x, y + 6), Vector2(x + sway, y - h), Vector2(x + inward * 9.0, y + 6)]
			)
			draw_colored_polygon(outer, Color(BURN_TINT, 0.75))
			var inner := PackedVector2Array(
				[
					Vector2(x + inward * 2.0, y + 6),
					Vector2(x + sway * 0.7, y - h * 0.55),
					Vector2(x + inward * 6.0, y + 6),
				]
			)
			draw_colored_polygon(inner, Color("ffe08a", 0.9))
	for i in 4:
		var t := fposmod(_time * 0.7 + i * 0.25, 1.0)
		var px := 4.0 if i % 2 == 0 else size.x - 4.0
		var p := Vector2(px + sin(t * 6.0 + i) * 5.0, size.y * 0.5 - t * 90.0)
		draw_circle(p, 2.5 * (1.0 - t) + 0.8, Color("ffd166", 1.0 - t), true, -1, true)


func _draw_stun() -> void:
	var center := Vector2(size.x * 0.5, 14.0)
	for i in 3:
		var a := _time * 3.2 + i * TAU / 3.0
		var p := center + Vector2(cos(a) * 34.0, sin(a) * 9.0)
		# Stars behind the orbit's far side are dimmer, so the ring reads as round.
		var alpha := 0.55 + 0.45 * (sin(a) * 0.5 + 0.5)
		var r := 6.5 + sin(a) * 1.5
		var points := PackedVector2Array()
		for k in 10:
			var rr := r if k % 2 == 0 else r * 0.45
			points.append(p + Vector2.from_angle(k * TAU / 10.0 - PI * 0.5 + _time) * rr)
		draw_colored_polygon(points, Color(STUN_TINT, alpha))
	draw_set_transform(center, 0.0, Vector2(1.0, 0.26))
	draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 32, Color(STUN_TINT, 0.35), 2.0, true)
	draw_set_transform(Vector2.ZERO)


## Rising chevrons on the left edge for a buff, sinking ones on the right for a debuff.
func _draw_stat(tint: Color, up: bool, shield: bool) -> void:
	var x := 14.0 if up else size.x - 14.0
	for i in 3:
		var t := fposmod(_time * 0.55 + i / 3.0, 1.0)
		var y := lerpf(size.y - 30.0, 40.0, t) if up else lerpf(40.0, size.y - 30.0, t)
		var alpha := sin(t * PI) * 0.9
		var tip := -7.0 if up else 7.0
		var line := PackedVector2Array(
			[
				Vector2(x - 8, y - tip * 0.5),
				Vector2(x, y + tip * 0.5),
				Vector2(x + 8, y - tip * 0.5)
			]
		)
		draw_polyline(line, Color(tint, alpha * 0.35), 7.0, true)
		draw_polyline(line, Color(tint.lightened(0.4), alpha), 2.5, true)
	if shield and up:
		var pulse := 0.35 + 0.25 * sin(_time * 4.0)
		var rect := Rect2(Vector2(-3, -3), size + Vector2(6, 6))
		draw_rect(rect, Color(tint, pulse * 0.5), false, 6.0, true)
		draw_rect(rect, Color(tint.lightened(0.5), pulse), false, 2.0, true)
	elif shield:
		# Cracks on the frame read as broken guard.
		var crack := Color(tint.darkened(0.2), 0.8)
		for c: Array in [
			[Vector2(0, 30), Vector2(10, 38), Vector2(4, 50)],
			[Vector2(size.x, 120), Vector2(size.x - 9, 128), Vector2(size.x - 3, 142)]
		]:
			draw_polyline(PackedVector2Array(c), crack, 2.0, true)
