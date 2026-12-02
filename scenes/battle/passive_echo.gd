class_name PassiveEcho
extends Node2D
## Shows why a passive fired (Update 035): a link from the unit that set it off, and a
## glyph at the owner that is different for each trigger.

const DURATION := 0.7
const COUNTER_TINT := Color("ffb347")

var trigger: SkillData.Trigger
## Owner card center.
var destination: Vector2
## Trigger source card center, or the owner's own center when nothing set it off.
var origin: Vector2
var tint := Palette.GOLD
var _t := 0.0


static func make(p_trigger: SkillData.Trigger, element: StringName, from: Vector2) -> PassiveEcho:
	var echo := PassiveEcho.new()
	echo.trigger = p_trigger
	echo.tint = Palette.element(element)
	echo.origin = from
	return echo


func _ready() -> void:
	z_index = 5
	_advance(0.0)
	var tween := create_tween()
	tween.tween_method(_advance, 0.0, 1.0, DURATION)
	tween.tween_callback(queue_free)


func _advance(value: float) -> void:
	_t = value
	queue_redraw()


func _has_link() -> bool:
	return origin.distance_to(destination) > 12.0


func _draw() -> void:
	var fade := 1.0 - smoothstep(0.7, 1.0, _t)
	if _has_link() and trigger != SkillData.Trigger.ON_KILL:
		_draw_link(fade)
	match trigger:
		SkillData.Trigger.ON_HIT:
			_draw_counter(fade)
		SkillData.Trigger.ON_KILL:
			_draw_devour(fade)
		SkillData.Trigger.ALLY_DEATH:
			_draw_vengeance(fade)
		SkillData.Trigger.FAMILY_ALLY_SKILL:
			_draw_resonance(fade)
		_:
			_draw_awaken(fade)


## Beads flow from the source to the owner along a soft arc.
func _draw_link(fade: float) -> void:
	var reach := smoothstep(0.0, 0.45, _t)
	var lift := 40.0
	var prev := origin
	for i in 16:
		var f := (i + 1) / 16.0
		if f > reach:
			break
		var p := origin.lerp(destination, f) + Vector2.UP * sin(f * PI) * lift
		draw_line(prev, p, Color(tint, 0.25 * fade), 9.0, true)
		draw_line(prev, p, Color(tint.lightened(0.4), 0.7 * fade), 3.0, true)
		prev = p
	for i in 4:
		var f := fposmod(_t * 1.8 + i * 0.25, 1.0) * reach
		var p := origin.lerp(destination, f) + Vector2.UP * sin(f * PI) * lift
		draw_circle(p, 5.5, Color(tint.lightened(0.6), fade), true, -1, true)


## Retaliation spikes burst outward from the owner.
func _draw_counter(fade: float) -> void:
	var burst := ease(smoothstep(0.15, 0.6, _t), 0.4)
	if burst <= 0.0:
		return
	for i in 8:
		var a := i * TAU / 8.0 + PI / 8.0
		var dir := Vector2.from_angle(a)
		var base := destination + dir * 52.0
		var tip := base + dir * lerpf(4.0, 34.0, burst)
		var side := dir.orthogonal() * 6.0
		draw_colored_polygon(
			PackedVector2Array([base + side, tip, base - side]), Color(COUNTER_TINT, 0.9 * fade)
		)
	draw_arc(destination, 48.0 + burst * 10.0, 0.0, TAU, 40, Color(COUNTER_TINT, fade), 3.0, true)


## Wisps spiral out of the fallen target and into the owner.
func _draw_devour(fade: float) -> void:
	for i in 6:
		var f := clampf(_t * 1.5 - i * 0.07, 0.0, 1.0)
		if f <= 0.0 or f >= 1.0:
			continue
		var swirl := Vector2.from_angle(f * 7.0 + i) * sin(f * PI) * 30.0
		var p := origin.lerp(destination, ease(f, 1.8)) + swirl
		draw_circle(p, 11.0 * (1.0 - f * 0.4), Color(tint, 0.45 * fade), true, -1, true)
		draw_circle(p, 5.0, Color(tint.lightened(0.7), fade), true, -1, true)
	var gulp := smoothstep(0.5, 0.9, _t)
	if gulp > 0.0:
		draw_arc(destination, lerpf(70.0, 20.0, gulp), 0.0, TAU, 36, Color(tint, fade), 3.0, true)


## A rising flare of grief and resolve over the owner.
func _draw_vengeance(fade: float) -> void:
	var rise := smoothstep(0.1, 0.8, _t)
	var w := 46.0 * sin(rise * PI)
	var top := destination.y - 60.0 - rise * 110.0
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(destination.x - w, destination.y + 60.0),
				Vector2(destination.x, top),
				Vector2(destination.x + w, destination.y + 60.0),
			]
		),
		Color(tint, 0.55 * fade)
	)
	draw_line(
		Vector2(destination.x, destination.y + 50.0),
		Vector2(destination.x, top),
		Color(tint.lightened(0.6), fade),
		3.0,
		true
	)
	for i in 3:
		var y := destination.y + 70.0 - fposmod(rise + i / 3.0, 1.0) * 60.0
		draw_set_transform(Vector2(destination.x, y), 0.0, Vector2(1.0, 0.3))
		draw_arc(Vector2.ZERO, 56.0, 0.0, TAU, 32, Color(tint, 0.6 * fade), 2.5, true)
	draw_set_transform(Vector2.ZERO)


## Echo rings pulse at both ends: the family ally's cast resonates in the owner.
func _draw_resonance(fade: float) -> void:
	for i in 3:
		var p := clampf(_t * 1.4 - i * 0.18, 0.0, 1.0)
		if p <= 0.0:
			continue
		var c := Color(tint.lightened(0.4), (1.0 - p) * fade)
		draw_arc(destination, lerpf(20.0, 84.0, p), 0.0, TAU, 40, c, 5.0, true)
		if _has_link():
			draw_arc(origin, lerpf(14.0, 50.0, p), 0.0, TAU, 32, Color(c, c.a * 0.6), 2.0, true)


## A rune circle turns under the owner's feet.
func _draw_awaken(fade: float) -> void:
	var ground := destination + Vector2(0.0, TroopCard.SIZE.y * 0.5 - 4.0)
	var open := ease(smoothstep(0.0, 0.4, _t), 0.4)
	draw_set_transform(ground, 0.0, Vector2(1.0, 0.3))
	var radius := 84.0 * open
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 44, Color(tint, 0.9 * fade), 3.0, true)
	draw_arc(Vector2.ZERO, radius * 0.72, 0.0, TAU, 36, Color(tint, 0.5 * fade), 2.0, true)
	for i in 8:
		var a := i * TAU / 8.0 + _t * 2.0
		var dir := Vector2.from_angle(a)
		draw_line(dir * radius * 0.72, dir * radius, Color(tint.lightened(0.5), fade), 2.0, true)
	draw_set_transform(Vector2.ZERO)
