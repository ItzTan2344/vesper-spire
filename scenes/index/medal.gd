class_name Medal
extends Control
## An achievement's medal: gold on a striped ribbon once earned, a dashed outline until then.

const AREA := Vector2(92, 124)
const RADIUS := 39.0
const RIBBONS := [Color("356a35"), Color("2f4a72"), Color("a02a38"), Color("61385f")]
const EMPTY := Color("b58c50")
const STAMP_TIME := 0.38

var _earned: bool
var _ribbon: Color


func _init(icon: StringName, earned: bool, ribbon: int) -> void:
	_earned = earned
	_ribbon = RIBBONS[ribbon % RIBBONS.size()]
	custom_minimum_size = AREA
	size_flags_horizontal = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE
	var mark := GameIcon.make(icon, 38, Parchment.INK if earned else Color("9a7440"))
	mark.position = _middle() - Vector2.ONE * 19
	add_child(mark)


## Drops the medal onto the page after `delay` seconds.
func stamp(delay: float) -> void:
	if not GameState.animated():
		return
	offset_transform_enabled = true
	offset_transform_scale = Vector2.ONE * 2.2
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(self, "modulate:a", 1.0, STAMP_TIME * 0.4)
	(
		tween
		. parallel()
		. tween_property(self, "offset_transform_scale", Vector2.ONE, STAMP_TIME)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_IN)
	)
	tween.tween_callback(
		func() -> void:
			Sfx.play(&"place")
			Sparks.burst(self, _middle(), Sparks.GILT, 18, 220.0)
	)


static func _middle() -> Vector2:
	return Vector2(AREA.x / 2, AREA.y - RADIUS - 3)


func _draw() -> void:
	var middle := _middle()
	var strap := Rect2(middle.x - 24, 0, 48, middle.y - RADIUS + 8)
	if not _earned:
		var corners := [
			Vector2(strap.position.x, strap.end.y),
			strap.position,
			Vector2(strap.end.x, strap.position.y),
			strap.end,
		]
		for i in 3:
			draw_dashed_line(corners[i], corners[i + 1], EMPTY, 1.5, 5.0)
		draw_circle(middle, RADIUS, Color(EMPTY, 0.35), true, -1.0, true)
		for i in 24:
			draw_arc(middle, RADIUS, i * TAU / 24, (i + 0.55) * TAU / 24, 4, EMPTY, 2.0, true)
		Engraving.ring(self, middle, RADIUS - 7, 1.0, EMPTY)
		return
	draw_rect(strap, _ribbon)
	draw_rect(Rect2(middle.x - 8, 0, 16, strap.size.y), Palette.GOLD)
	draw_circle(middle + Vector2(0, 3), RADIUS + 2, Color(Parchment.INK, 0.3), true, -1.0, true)
	draw_circle(middle, RADIUS + 2, Palette.GOLD_DEEP, true, -1.0, true)
	draw_circle(middle, RADIUS, Color("e2ad4c"), true, -1.0, true)
	draw_circle(middle, RADIUS - 6, Palette.GOLD_LIT, true, -1.0, true)
	Engraving.rays(self, middle, 21, RADIUS - 8, 48, 1.0, 0.7, Palette.GOLD_DEEP)
	Engraving.ring(self, middle, RADIUS - 6, 1.5, Palette.GOLD_DEEP)
