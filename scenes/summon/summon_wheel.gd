class_name SummonWheel
extends Control
## The Summon observatory: a navy night with engraved rays and brass rings around the cards. The
## ring's ticks count toward the banner's guarantee.

const SKY := [Color("2a3f9e"), Color("101a52"), Color("0a1038")]
const FLOOR := Color("2b140e")
const FLOOR_HEIGHT := 60.0
const LIT := Color("ffe3a0")
const DIM := Color("4a5a98")
const TURN := 0.05
const STARS := 46
## Seconds the rings race before a summon shows its cards.
const GATHER_TIME := 0.55

## The rings' middle and radius. No radius hides them, for the results.
var center := Vector2.ZERO
var radius := 0.0
var count := 0
var goal := 0

var _clock := 0.0
var _speed := 1.0
var _orbit := Control.new()


func _init() -> void:
	name = "SummonWheel"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_orbit.mouse_filter = MOUSE_FILTER_IGNORE
	_orbit.draw.connect(_draw_orbit)
	add_child(_orbit)


func _process(delta: float) -> void:
	if GameState.animated():
		_clock += delta * _speed
		_orbit.rotation = _clock * TURN


## Rings of `p_radius` around `p_center` with `p_count` of `p_goal` ticks lit.
func aim(p_center: Vector2, p_radius: float, p_count: int, p_goal: int) -> void:
	center = p_center
	radius = p_radius
	count = p_count
	goal = p_goal
	_orbit.position = center
	_orbit.queue_redraw()
	queue_redraw()


## Races the rings and throws gold sparks. Ends when the cards should show.
func gather() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_speed", 90.0, GATHER_TIME).set_ease(Tween.EASE_IN)
	await tween.finished
	_speed = 1.0
	Sparks.burst(self, center, Sparks.GILT, 70, 620.0)


func _draw() -> void:
	var middle := center if radius > 0 else size / 2
	draw_rect(Rect2(Vector2.ZERO, size), SKY[2])
	Engraving.disc(self, middle, size.length() * 0.62, SKY[0], SKY[2])
	var dice := RandomNumberGenerator.new()
	dice.seed = 79
	for i in STARS:
		var at := Vector2(dice.randf(), dice.randf()) * size
		Engraving.star(self, at, dice.randf_range(3, 8), Color(LIT, dice.randf_range(0.15, 0.5)))
	if radius > 0:
		Engraving.rays(self, center, radius * 1.1, radius * 1.75, 72, 1.1, 0.7, Color(LIT, 0.4))
		draw_circle(center, radius, Color(SKY[1], 0.55), true, -1.0, true)
		Engraving.ring(self, center, radius, 4.0)
		Engraving.ring(self, center, radius - 7, 1.0)
		for i in goal:
			var way := Vector2.from_angle(i * TAU / goal - PI / 2)
			var reach := 21.0 if i % 10 == 0 else 13.0
			var tone := LIT if i < count else DIM
			draw_line(
				center + way * (radius - 14), center + way * (radius - 14 - reach), tone, 4.0, true
			)
	draw_rect(Rect2(0, size.y - FLOOR_HEIGHT, size.x, FLOOR_HEIGHT), FLOOR)
	draw_rect(Rect2(0, size.y - FLOOR_HEIGHT, size.x, 3), Palette.GOLD)


func _draw_orbit() -> void:
	if radius <= 0:
		return
	var inner := radius * 0.83
	Engraving.ring(_orbit, Vector2.ZERO, inner, 2.0, Color(Palette.GOLD, 0.8))
	for i in 8:
		Engraving.star(_orbit, Vector2.from_angle(i * TAU / 8) * inner, 11, LIT)
	for i in 3:
		Engraving.star(_orbit, Vector2.from_angle(i * TAU / 3 + 0.4) * radius, 14, LIT)
