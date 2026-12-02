extends Node2D
## One transient attack slash, elemental strike, or support ward in arena coordinates.

enum Shape { SLASH, BOLT, WARD }
## How an offensive active skill travels, from its target type (Update 035).
enum Delivery { STRIKE, EXECUTE, BARRAGE, STORM, COLUMN }

const WINDUP_END := 0.34
## Fraction of the cast each later target of a storm or barrage waits, so hits ripple.
const STAGGER := 0.06
## Highest arena y that sky effects start from, below the top HUD rows.
const SKY_TOP := 96.0

var active_skill := false
var show_cast_seal := false
var multi_target := false
var element_id: StringName
var bloom := 0.0
var shape: Shape
var origin: Vector2
var destination: Vector2
var tint: Color
var progress := 0.0
var emblem: GameIcon
var delivery := Delivery.STRIKE
## This target's place among the cast's targets.
var target_index := 0

var _raw := 0.0


func play(element: StringName, duration: float) -> void:
	z_index = 5
	element_id = element
	tint = Palette.element(element)
	if (
		shape != Shape.SLASH
		and not (active_skill and shape == Shape.BOLT and element in [&"light", &"dark"])
		and not (active_skill and shape == Shape.BOLT and delivery != Delivery.STRIKE)
	):
		var px := 26.0 if active_skill else 22.0
		emblem = GameIcon.make(element, px, tint.lightened(0.6))
		emblem.size = emblem.custom_minimum_size
		emblem.modulate.a = 0.0 if active_skill else 0.9
		add_child(emblem)
	_advance(0.0)
	var tween := create_tween()
	tween.tween_method(_advance, 0.0, 1.0, duration)
	if active_skill:
		tween.tween_method(_open_bloom, 0.0, 1.0, 0.28)
	else:
		tween.tween_property(self, "modulate:a", 0.0, 0.13)
	tween.tween_callback(queue_free)


func _point(t: float) -> Vector2:
	if shape == Shape.SLASH:
		var side := signf(destination.x - origin.x)
		if is_zero_approx(side):
			side = 1.0
		return (
			destination
			+ Vector2(side * lerpf(-64.0, 62.0, t), lerpf(54.0, -50.0, t) - sin(t * PI) * 24.0)
		)
	var lift := 36.0 if multi_target else 50.0
	if active_skill and element_id == &"light":
		lift = 0.0
	elif active_skill and element_id == &"dark":
		lift = 28.0
	return origin.lerp(destination, t) + Vector2.UP * sin(t * PI) * lift


func _advance(value: float) -> void:
	_raw = value
	if active_skill:
		progress = smoothstep(WINDUP_END, 1.0, value)
	elif shape == Shape.SLASH:
		progress = smoothstep(0.18, 1.0, value)
	else:
		progress = value
	if emblem:
		if active_skill:
			emblem.modulate.a = smoothstep(WINDUP_END - 0.06, WINDUP_END + 0.12, value)
			if shape == Shape.WARD:
				emblem.modulate.a *= 1.0 - smoothstep(0.82, 1.0, progress)
		var center := destination + Vector2(0.0, lerpf(16.0, -24.0, progress))
		if shape != Shape.WARD:
			center = _point(progress)
		emblem.position = center - emblem.size * 0.5
		emblem.scale = Vector2.ONE * (0.85 + sin(progress * PI) * 0.35)
		emblem.pivot_offset = emblem.size * 0.5
	queue_redraw()


func _open_bloom(value: float) -> void:
	bloom = value
	if emblem:
		emblem.visible = false
	modulate.a = 1.0 - smoothstep(0.45, 1.0, value)
	queue_redraw()


func _draw() -> void:
	if show_cast_seal and _raw < 0.72 and bloom <= 0.0:
		_draw_cast_seal()
	if active_skill and bloom > 0.0:
		_draw_element_bloom()
		return
	match shape:
		Shape.SLASH:
			_draw_slash()
		Shape.WARD:
			_draw_ward()
		Shape.BOLT:
			_draw_bolt()


func _draw_slash() -> void:
	if progress <= 0.01:
		return
	var tail := maxf(0.0, progress - 0.72)
	var samples := 12
	var left_edge := PackedVector2Array()
	var right_edge := PackedVector2Array()
	var inner_left := PackedVector2Array()
	var inner_right := PackedVector2Array()
	for i in samples + 1:
		var frac := i / float(samples)
		var t := lerpf(tail, progress, frac)
		var p := _point(t)
		var next_p := _point(minf(1.0, t + 0.02))
		var tangent := (next_p - p).normalized()
		if tangent == Vector2.ZERO:
			tangent = Vector2.RIGHT
		var normal := tangent.orthogonal()
		var taper := sin(frac * PI) * (0.55 + frac * 0.65)
		var half_w := 14.0 * taper
		left_edge.append(p + normal * half_w)
		right_edge.append(p - normal * half_w)
		inner_left.append(p + normal * half_w * 0.42)
		inner_right.append(p - normal * half_w * 0.42)

	var glow_poly := _ribbon(left_edge, right_edge)
	var core_poly := _ribbon(inner_left, inner_right)
	draw_colored_polygon(glow_poly, Color(tint, 0.32))
	draw_colored_polygon(_inset_ribbon(left_edge, right_edge, 0.72), Color(tint, 0.88))
	draw_colored_polygon(core_poly, tint.lerp(Color.WHITE, 0.85))

	# Cross-glint and impact sparks at slash peak.
	if progress > 0.42:
		var spark_t := smoothstep(0.42, 1.0, progress)
		var alpha := 1.0 - spark_t * 0.55
		var side := signf(destination.x - origin.x)
		if is_zero_approx(side):
			side = 1.0
		var center := _point(0.55)
		var ring_r := lerpf(10.0, 44.0, spark_t)
		draw_arc(center, ring_r, 0.0, TAU, 32, Color(tint, alpha * 0.45), 2.5, true)
		_draw_star_flare(center, lerpf(26.0, 12.0, spark_t), 4.0, Color(tint.lightened(0.7), alpha))
		# Secondary crisp cross-line.
		var cross_dir := Vector2(side, 0.85).normalized()
		var cross_len := lerpf(8.0, 38.0, sin(spark_t * PI))
		draw_line(
			center - cross_dir * cross_len,
			center + cross_dir * cross_len,
			Color(tint.lightened(0.8), alpha * 0.85),
			2.5,
			true
		)
		for i in 5:
			var ang := (-0.65 + i * 0.32) if side > 0.0 else (PI - 0.65 + i * 0.32)
			var dir := Vector2.from_angle(ang)
			var dist := lerpf(12.0, 68.0, spark_t) * (0.75 + (i % 2) * 0.35)
			var p0 := center + dir * dist
			var p1 := center + dir * (dist + 14.0 * (1.0 - spark_t * 0.5))
			draw_line(p0, p1, Color(tint.lightened(0.65), alpha), 2.2, true)


func _draw_cast_seal() -> void:
	var charge_t := clampf(_raw / WINDUP_END, 0.0, 1.0)
	var release_t := clampf((_raw - WINDUP_END) / 0.38, 0.0, 1.0)
	var fade := 1.0 - release_t
	var radius := lerpf(22.0, 56.0, ease(charge_t, 0.45)) + release_t * 28.0
	var bright := tint.lightened(0.55)

	# Soft inner aura disc behind the caster.
	draw_circle(origin, radius * 0.85, Color(tint, 0.14 * fade), true, -1, true)
	draw_arc(origin, radius, 0.0, TAU, 48, Color(tint, 0.82 * fade), 2.6, true)
	draw_arc(origin, radius * 0.72, 0.0, TAU, 40, Color(bright, 0.55 * fade), 1.6, true)

	# Counter-rotating arcane hex-points.
	var rot := _raw * 2.4
	for i in 6:
		var a := i * TAU / 6.0 + rot
		var ray := Vector2.from_angle(a)
		var perp := ray.orthogonal() * 4.5
		var tip := origin + ray * radius
		draw_colored_polygon(
			PackedVector2Array([tip + ray * 11.0, tip + perp, tip - ray * 7.0, tip - perp]),
			Color(bright, 0.88 * fade)
		)
		var next_a := ((i + 2) % 6) * TAU / 6.0 - rot * 0.7
		draw_line(
			origin + Vector2.from_angle(i * TAU / 6.0 - rot * 0.7) * (radius * 0.72),
			origin + Vector2.from_angle(next_a) * (radius * 0.72),
			Color(tint, 0.45 * fade),
			1.5,
			true
		)

	# Inward-gathering anime energy streaks during windup, then launch shock ring.
	if _raw < WINDUP_END:
		for i in 8:
			var ang := i * TAU / 8.0 + charge_t * 0.5
			var dir := Vector2.from_angle(ang)
			var outer := lerpf(92.0, 26.0, charge_t)
			var inner := maxf(10.0, outer - 24.0)
			draw_line(
				origin + dir * outer,
				origin + dir * inner,
				Color(bright, 0.75 * sin(charge_t * PI)),
				2.2,
				true
			)
	else:
		var shock_r := lerpf(42.0, 96.0, ease(release_t, 0.4))
		draw_arc(origin, shock_r, 0.0, TAU, 44, Color(bright, 0.7 * fade), 3.5 * fade, true)


## Seconds an active cast takes. Wide deliveries get longer so every target's hit reads.
static func cast_time(p_delivery: Delivery) -> float:
	return [0.54, 0.62, 0.7, 0.78, 0.66][p_delivery]


static func delivery_for(skill: SkillData) -> Delivery:
	if skill == null:
		return Delivery.STRIKE
	match skill.target_type:
		SkillData.TargetType.ALL_ENEMIES:
			return Delivery.STORM
		SkillData.TargetType.RANDOM_ENEMIES:
			return Delivery.BARRAGE
		SkillData.TargetType.LOWEST_HP_ENEMY:
			return Delivery.EXECUTE
		SkillData.TargetType.ROW:
			return Delivery.COLUMN
	return Delivery.STRIKE


func _draw_bolt() -> void:
	if active_skill and delivery != Delivery.STRIKE:
		match delivery:
			Delivery.EXECUTE:
				_draw_execute()
			Delivery.BARRAGE:
				_draw_barrage()
			Delivery.STORM:
				_draw_storm()
			Delivery.COLUMN:
				_draw_column()
		return
	if active_skill and _raw < WINDUP_END:
		return
	if not active_skill:
		_draw_simple_bolt()
		return
	match element_id:
		&"fire":
			_draw_fire_strike()
		&"water":
			_draw_water_strike()
		&"nature":
			_draw_nature_strike()
		&"light":
			_draw_light_beam()
		&"dark":
			_draw_dark_crescent()
		_:
			_draw_simple_bolt()


func _draw_simple_bolt() -> void:
	var head := _point(progress)
	var tail := maxf(0.0, progress - 0.30)
	for i in 8:
		var a := _point(lerpf(tail, progress, i / 8.0))
		var b := _point(lerpf(tail, progress, (i + 1) / 8.0))
		var width := (i + 1) * 0.9
		draw_line(a, b, Color(tint, 0.25), width * 2.5, true)
		draw_line(a, b, tint, width, true)
		draw_line(a, b, tint.lightened(0.8), maxf(1.0, width * 0.35), true)
	draw_circle(head, 15.0, tint.darkened(0.65), true, -1, true)
	draw_arc(head, 15.0, 0.0, TAU, 28, tint, 2.0, true)


func _draw_fire_strike() -> void:
	var head := _point(progress)
	var tail := maxf(0.0, progress - 0.44)
	var dir := (
		(_point(minf(1.0, progress + 0.02)) - _point(maxf(0.0, progress - 0.02))).normalized()
	)
	if dir == Vector2.ZERO:
		dir = origin.direction_to(destination)
	var perp := dir.orthogonal()

	# Dual flickering flame ribbons.
	for i in 12:
		var f0 := i / 12.0
		var f1 := (i + 1) / 12.0
		var a := _point(lerpf(tail, progress, f0))
		var b := _point(lerpf(tail, progress, f1))
		var wave0 := sin(f0 * 14.0 - progress * 18.0) * 6.0 * (1.0 - f0)
		var wave1 := sin(f1 * 14.0 - progress * 18.0) * 6.0 * (1.0 - f1)
		var w := lerpf(1.5, 11.5, f1)
		draw_line(a + perp * wave0, b + perp * wave1, Color(tint, 0.28), w * 2.6, true)
		draw_line(a, b, tint, w * 1.15, true)
		draw_line(a, b, Color("fff3c4"), maxf(1.5, w * 0.42), true)

	# Trailing ember diamonds.
	for i in 5:
		var et := maxf(0.0, progress - 0.08 * (i + 1))
		var jitter := sin(i * 3.1 + progress * 16.0) * 14.0
		var ep := _point(et) + perp * jitter
		_draw_diamond(ep, 6.0 - i * 0.8, 3.0, Color("ffd166", 0.85 - i * 0.14))

	# Blazing spear comet head.
	draw_circle(head, 24.0, Color(tint, 0.30), true, -1, true)
	var tip := head + dir * 24.0
	var back := head - dir * 16.0
	draw_colored_polygon(
		PackedVector2Array([tip, head + perp * 12.0, back, head - perp * 12.0]), tint
	)
	draw_colored_polygon(
		PackedVector2Array(
			[head + dir * 16.0, head + perp * 6.0, head - dir * 9.0, head - perp * 6.0]
		),
		Color("fff7d6")
	)


func _draw_water_strike() -> void:
	var head := _point(progress)
	var tail := maxf(0.0, progress - 0.42)
	var dir := (
		(_point(minf(1.0, progress + 0.02)) - _point(maxf(0.0, progress - 0.02))).normalized()
	)
	if dir == Vector2.ZERO:
		dir = origin.direction_to(destination)
	var perp := dir.orthogonal()

	for i in 12:
		var f0 := i / 12.0
		var f1 := (i + 1) / 12.0
		var a := _point(lerpf(tail, progress, f0))
		var b := _point(lerpf(tail, progress, f1))
		var w := lerpf(1.5, 10.0, f1)
		draw_line(a, b, Color(tint, 0.25), w * 2.5, true)
		draw_line(a, b, tint.lightened(0.15), w, true)
		draw_line(a, b, Color("e6f8ff"), maxf(1.2, w * 0.35), true)
		if i % 2 == 0:
			var offset := sin(f0 * 12.0 + progress * 14.0) * 13.0
			draw_circle(a + perp * offset, 3.0 * f1 + 1.0, Color("c4f1ff", 0.75 * f1), true)

	# Crystalline frost trident head.
	draw_circle(head, 20.0, Color(tint, 0.26), true, -1, true)
	for prong: Array in [[0.0, 26.0, 8.0], [11.0, 14.0, 4.5], [-11.0, 14.0, 4.5]]:
		var base := head + perp * float(prong[0])
		var tip := base + dir * float(prong[1])
		var tail_p := base - dir * 10.0
		var side := perp * float(prong[2])
		draw_colored_polygon(
			PackedVector2Array([tip, base + side, tail_p, base - side]), tint.lightened(0.35)
		)
	draw_colored_polygon(
		PackedVector2Array(
			[head + dir * 18.0, head + perp * 4.0, head - dir * 6.0, head - perp * 4.0]
		),
		Color.WHITE
	)


func _draw_nature_strike() -> void:
	var head := _point(progress)
	var tail := maxf(0.0, progress - 0.48)
	var dir := (
		(_point(minf(1.0, progress + 0.02)) - _point(maxf(0.0, progress - 0.02))).normalized()
	)
	if dir == Vector2.ZERO:
		dir = origin.direction_to(destination)
	var perp := dir.orthogonal()

	# Double-helix emerald gale ribbons.
	for strand: float in [-1.0, 1.0]:
		for i in 12:
			var f0 := i / 12.0
			var f1 := (i + 1) / 12.0
			var s0 := sin(f0 * TAU * 1.5 - progress * 14.0) * 12.0 * strand * sin(f0 * PI)
			var s1 := sin(f1 * TAU * 1.5 - progress * 14.0) * 12.0 * strand * sin(f1 * PI)
			var a := _point(lerpf(tail, progress, f0)) + perp * s0
			var b := _point(lerpf(tail, progress, f1)) + perp * s1
			var w := lerpf(1.2, 6.5, f1)
			draw_line(a, b, Color(tint, 0.30), w * 2.2, true)
			draw_line(a, b, tint.lightened(0.25), w, true)
			draw_line(a, b, Color("e8ffe8"), maxf(1.0, w * 0.35), true)

	# Spinning razor leaves along the gust.
	for i in 4:
		var lt := maxf(0.0, progress - i * 0.11)
		var lp := _point(lt) + perp * (sin(i * 2.4 + progress * 12.0) * 14.0)
		var ang := dir.angle() + progress * 10.0 + i * 1.5
		draw_set_transform(lp, ang, Vector2.ONE * (1.15 - i * 0.15))
		_draw_facet(Vector2(15, 0), Vector2(2, 6), Vector2(-11, 0), Vector2(2, -6))
	draw_set_transform(Vector2.ZERO)
	_draw_star_flare(head, 18.0, 3.5, Color("d8ffde", 0.9))


func _draw_light_beam() -> void:
	var dir := origin.direction_to(destination)
	var dist := origin.distance_to(destination)
	var tip_dist := dist * ease(progress, 0.35)
	var tip := origin + dir * tip_dist
	var tail_dist := maxf(0.0, tip_dist - dist * 0.65)
	var start := origin + dir * tail_dist
	var beam_w := lerpf(14.0, 6.0, progress * 0.5)

	# Piercing radiant lance beam.
	draw_line(start, tip, Color(tint, 0.24), beam_w * 3.0, true)
	draw_line(start, tip, Color(tint.lightened(0.2), 0.85), beam_w * 1.35, true)
	draw_line(start, tip, Color.WHITE, beam_w * 0.52, true)

	# Halo rings spaced along the beam.
	var angle := dir.angle()
	for i in 3:
		var frac := 0.25 + i * 0.3
		if frac <= progress:
			var ring_pos := origin.lerp(destination, frac)
			draw_set_transform(ring_pos, angle, Vector2(0.35, 1.0))
			draw_arc(Vector2.ZERO, 24.0 - i * 3.0, 0.0, TAU, 28, Color(tint, 0.72), 2.5, true)
	draw_set_transform(Vector2.ZERO)

	# Blazing star-lance tip.
	_draw_star_flare(tip, 32.0, 5.0, Color("fff8dc", 0.95))
	draw_circle(tip, 9.0, Color.WHITE, true, -1, true)


func _draw_dark_crescent() -> void:
	var head := _point(progress)
	var tail := maxf(0.0, progress - 0.42)
	var dir := (
		(_point(minf(1.0, progress + 0.02)) - _point(maxf(0.0, progress - 0.02))).normalized()
	)
	if dir == Vector2.ZERO:
		dir = origin.direction_to(destination)
	var perp := dir.orthogonal()

	# Jagged violet shadow-lightning trail.
	var prev := _point(tail)
	for i in 10:
		var f := (i + 1) / 10.0
		var zig := sin(i * 4.7 + progress * 22.0) * 11.0 * (1.0 - f * 0.4)
		var next := _point(lerpf(tail, progress, f)) + perp * zig
		var w := lerpf(1.5, 8.0, f)
		draw_line(prev, next, Color(tint, 0.30), w * 2.6, true)
		draw_line(prev, next, Color(0.07, 0.03, 0.14, 0.9), w * 1.2, true)
		draw_line(prev, next, tint.lightened(0.55), maxf(1.2, w * 0.36), true)
		prev = next

	# Sweeping void crescent blade.
	draw_set_transform(head, dir.angle(), Vector2.ONE)
	draw_arc(Vector2(-10, 0), 30.0, -1.35, 1.35, 24, Color(tint, 0.35), 14.0, true)
	draw_arc(Vector2(-10, 0), 30.0, -1.3, 1.3, 24, Color(0.07, 0.03, 0.16, 0.95), 7.5, true)
	draw_arc(Vector2(-7, 0), 30.0, -1.25, 1.25, 24, tint.lightened(0.65), 3.0, true)
	draw_set_transform(Vector2.ZERO)


func _draw_ward() -> void:
	if active_skill and _raw < WINDUP_END * 0.7:
		return
	var p := progress if not active_skill else smoothstep(WINDUP_END * 0.7, 1.0, _raw)

	# Arcing energy tether from caster to ally target.
	if active_skill and origin.distance_to(destination) > 12.0:
		var tether_alpha := sin(p * PI) * 0.85
		var segs := 12
		for i in segs:
			var t0 := i / float(segs)
			var t1 := (i + 1) / float(segs)
			if t0 > p:
				break
			var a := origin.lerp(destination, t0) + Vector2.UP * sin(t0 * PI) * 56.0
			var b := (
				origin.lerp(destination, minf(t1, p)) + Vector2.UP * sin(minf(t1, p) * PI) * 56.0
			)
			draw_line(a, b, Color(tint, tether_alpha * 0.35), 8.0, true)
			draw_line(a, b, Color(tint.lightened(0.6), tether_alpha), 2.5, true)

	# Rising translucent aura pillar around the target card (softened top fade).
	var pillar_alpha := sin(p * PI) * (0.26 if active_skill else 0.16)
	var pillar_w := lerpf(36.0, 56.0, p)
	var pillar_h := lerpf(40.0, 152.0, ease(p, 0.5))
	var base_y := destination.y + 76.0
	for band in 4:
		var frac := band / 4.0
		var next_frac := (band + 1) / 4.0
		var seg_y := base_y - pillar_h * next_frac
		var seg_h := pillar_h * (next_frac - frac)
		var fade_w := 1.0 - frac * 0.22
		var band_a := pillar_alpha * (1.0 - frac * 0.72)
		draw_rect(
			Rect2(destination.x - pillar_w * fade_w, seg_y, pillar_w * 2.0 * fade_w, seg_h),
			Color(tint, band_a * 0.55)
		)
		draw_rect(
			Rect2(destination.x - pillar_w * 0.45 * fade_w, seg_y, pillar_w * 0.9 * fade_w, seg_h),
			Color(tint.lightened(0.5), band_a * 0.65)
		)

	# Counter-rotating rising perspective rune rings.
	var ring_count := 2 if active_skill else 1
	for r_idx in ring_count:
		var rp := clampf(p * 1.15 - r_idx * 0.18, 0.0, 1.0)
		var ring_y := destination.y + lerpf(66.0, -54.0, rp)
		var radius := lerpf(34.0, 62.0, rp)
		var spin := (1.0 if r_idx == 0 else -1.0) * rp * 2.4
		draw_set_transform(Vector2(destination.x, ring_y), 0.0, Vector2(1.0, 0.34))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 44, Color(tint, 0.36), 6.0, true)
		for i in 4:
			var angle := i * PI * 0.5 + spin
			draw_arc(Vector2.ZERO, radius, angle, angle + 1.05, 12, tint.lightened(0.35), 2.6, true)
			var tip := Vector2.from_angle(angle) * (radius + 4.0)
			draw_circle(tip, 3.0, Color.WHITE, true, -1, true)
	draw_set_transform(Vector2.ZERO)

	# Ascending diamond sparkles.
	var mote_count := 7 if active_skill else 4
	for i in mote_count:
		var mp := fposmod(p + i * 0.14, 1.0)
		var x := destination.x + sin(i * 2.3) * 48.0
		var y := destination.y + lerpf(64.0, -76.0, mp)
		var ma := sin(mp * PI)
		_draw_diamond(Vector2(x, y), 6.0 * ma + 1.5, 3.0 * ma + 0.8, Color(tint.lightened(0.7), ma))


func _draw_element_bloom() -> void:
	var spread := ease(bloom, 0.45)
	var fade := 1.0 - smoothstep(0.35, 1.0, bloom)
	var bright := tint.lightened(0.65)

	# Crisp anime cross-flare and shockwave ring shared by all active impacts.
	var ring_r := lerpf(20.0, 74.0, spread)
	draw_arc(destination, ring_r, 0.0, TAU, 48, Color(tint, 0.55 * fade), 4.0 * fade + 1.0, true)
	draw_arc(destination, ring_r * 0.68, 0.0, TAU, 36, Color(bright, 0.45 * fade), 2.0, true)
	if shape != Shape.WARD:
		_draw_star_flare(
			destination, lerpf(46.0, 14.0, spread), lerpf(7.0, 2.0, spread), Color(bright, fade)
		)

	match element_id:
		&"fire":
			draw_circle(
				destination, lerpf(28.0, 8.0, spread), Color("fff4cc", 0.55 * fade), true, -1, true
			)
			for i in 8:
				var ang := i * TAU / 8.0 + bloom * 0.25 + (0.14 if i % 2 == 0 else -0.14)
				var ray := Vector2.from_angle(ang)
				var scale_f := (1.15 if i % 2 == 0 else 0.82) * (1.0 - bloom * 0.35)
				var root := destination + ray * lerpf(10.0, 54.0, spread)
				draw_set_transform(root, ang, Vector2.ONE * scale_f)
				_draw_facet(Vector2(26, 0), Vector2(3, 7), Vector2(-10, 0), Vector2(3, -7))
			draw_set_transform(Vector2.ZERO)
		&"water":
			for r in 3:
				var rr := lerpf(16.0, 68.0, clampf(spread * 1.1 - r * 0.14, 0.0, 1.0))
				draw_arc(
					destination,
					rr,
					0.0,
					TAU,
					44,
					Color(bright, (0.55 - r * 0.14) * fade),
					2.8,
					true
				)
			for i in 6:
				var ang := i * TAU / 6.0 - PI * 0.5
				var root := destination + Vector2.from_angle(ang) * lerpf(14.0, 58.0, spread)
				draw_set_transform(root, ang, Vector2.ONE)
				_draw_facet(Vector2(20, 0), Vector2(0, 5), Vector2(-12, 0), Vector2(0, -5))
			draw_set_transform(Vector2.ZERO)
		&"nature":
			for i in 6:
				var ang := i * TAU / 6.0 + spread * 1.4
				var root := destination + Vector2.from_angle(ang) * lerpf(14.0, 60.0, spread)
				draw_set_transform(root, ang + 0.55, Vector2.ONE)
				_draw_facet(Vector2(20, -6), Vector2(7, 5), Vector2(-10, 5), Vector2(-2, -5))
			draw_set_transform(Vector2.ZERO)
			var slash_r := lerpf(16.0, 48.0, spread)
			draw_line(
				destination + Vector2(-slash_r, -slash_r),
				destination + Vector2(slash_r, slash_r),
				Color(bright, 0.7 * fade),
				3.0,
				true
			)
			draw_line(
				destination + Vector2(slash_r, -slash_r),
				destination + Vector2(-slash_r, slash_r),
				Color(bright, 0.7 * fade),
				3.0,
				true
			)
		&"light":
			var col_w := lerpf(34.0, 4.0, spread)
			draw_rect(
				Rect2(destination.x - col_w, destination.y - 120.0, col_w * 2.0, 240.0),
				Color(tint, 0.28 * fade)
			)
			draw_rect(
				Rect2(destination.x - col_w * 0.4, destination.y - 120.0, col_w * 0.8, 240.0),
				Color(Color.WHITE, 0.65 * fade)
			)
			for i in 8:
				var ang := i * TAU / 8.0
				var root := destination + Vector2.from_angle(ang) * lerpf(12.0, 52.0, spread)
				draw_set_transform(root, ang, Vector2.ONE)
				_draw_facet(Vector2(24, 0), Vector2(0, 3.5), Vector2(-12, 0), Vector2(0, -3.5))
			draw_set_transform(Vector2.ZERO)
		&"dark":
			var orb_r := lerpf(32.0, 6.0, spread)
			draw_circle(destination, orb_r, Color(0.05, 0.02, 0.12, 0.88 * fade), true, -1, true)
			draw_arc(destination, orb_r, 0.0, TAU, 32, Color(bright, 0.9 * fade), 3.0, true)
			for i in 4:
				var ang := i * PI * 0.5 + spread * 1.5
				var root := destination + Vector2.from_angle(ang) * lerpf(20.0, 56.0, spread)
				draw_set_transform(root, ang, Vector2.ONE)
				draw_arc(Vector2.ZERO, 15.0, -1.5, 1.3, 14, Color(tint, 0.9 * fade), 4.5, true)
				draw_arc(Vector2.ZERO, 15.0, -1.2, 1.0, 12, Color(bright, 0.85 * fade), 2.0, true)
			draw_set_transform(Vector2.ZERO)
		_:
			for i in 6:
				var ang := i * TAU / 6.0
				var root := destination + Vector2.from_angle(ang) * lerpf(14.0, 54.0, spread)
				draw_set_transform(root, ang, Vector2.ONE)
				_draw_facet(Vector2(20, 0), Vector2(0, 4), Vector2(-10, 0), Vector2(0, -4))
			draw_set_transform(Vector2.ZERO)


func _draw_facet(tip: Vector2, left: Vector2, base: Vector2, right: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([tip, left, base, right]), tint)
	draw_colored_polygon(PackedVector2Array([tip, base, right]), tint.lightened(0.68))


func _draw_diamond(center: Vector2, rx: float, ry: float, color: Color) -> void:
	draw_colored_polygon(
		PackedVector2Array(
			[
				center + Vector2(0.0, -rx),
				center + Vector2(ry, 0.0),
				center + Vector2(0.0, rx),
				center + Vector2(-ry, 0.0),
			]
		),
		color
	)


func _draw_star_flare(center: Vector2, length: float, half_w: float, color: Color) -> void:
	_draw_diamond(center, length, half_w, color)
	_draw_diamond(center, half_w, length, color)


static func _ribbon(
	left_edge: PackedVector2Array, right_edge: PackedVector2Array
) -> PackedVector2Array:
	var poly := PackedVector2Array()
	poly.append_array(left_edge)
	for i in range(right_edge.size() - 1, -1, -1):
		poly.append(right_edge[i])
	return poly


static func _inset_ribbon(
	left_edge: PackedVector2Array, right_edge: PackedVector2Array, keep: float
) -> PackedVector2Array:
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in left_edge.size():
		var mid := (left_edge[i] + right_edge[i]) * 0.5
		a.append(mid.lerp(left_edge[i], keep))
		b.append(mid.lerp(right_edge[i], keep))
	return _ribbon(a, b)


func _ground() -> Vector2:
	return destination + Vector2(0.0, TroopCard.SIZE.y * 0.5 - 4.0)


func _side() -> float:
	var side := signf(destination.x - origin.x)
	return side if not is_zero_approx(side) else 1.0


## Ground ring under a target during the windup, so area skills show what they will hit.
func _draw_area_mark(alpha: float) -> void:
	if alpha <= 0.0:
		return
	var charge_t := clampf(_raw / WINDUP_END, 0.0, 1.0)
	var radius := lerpf(96.0, 70.0, ease(charge_t, 0.5))
	draw_set_transform(_ground(), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, radius, Color(tint, 0.12 * alpha), true, -1, true)
	for i in 6:
		var a := i * TAU / 6.0 + _raw * 3.0
		draw_arc(Vector2.ZERO, radius, a, a + 0.7, 10, Color(tint.lightened(0.4), alpha), 3.0, true)
	draw_set_transform(Vector2.ZERO)


## Release progress for this target over `span`, shifted by its stagger. 0 before it starts.
func _release(span: float) -> float:
	return clampf((_raw - WINDUP_END - target_index * STAGGER) / span, 0.0, 1.0)


## A tapered elemental comet: soft trail, bright core and a hot head.
func _draw_comet(head: Vector2, dir: Vector2, length: float, width: float) -> void:
	var perp := dir.orthogonal()
	draw_colored_polygon(
		PackedVector2Array([head + perp * width, head - dir * length, head - perp * width]),
		Color(tint, 0.45)
	)
	draw_colored_polygon(
		PackedVector2Array(
			[head + perp * width * 0.45, head - dir * length * 0.7, head - perp * width * 0.45]
		),
		Color(tint.lightened(0.55), 0.9)
	)
	draw_circle(head, width * 1.1, Color(tint, 0.5), true, -1, true)
	draw_circle(head, width * 0.6, Color.WHITE, true, -1, true)


## Lowest-HP hunters: a reticle locks on during the windup, then one piercing line.
func _draw_execute() -> void:
	var charge_t := clampf(_raw / WINDUP_END, 0.0, 1.0)
	var r := smoothstep(WINDUP_END, 0.62, _raw)
	var bright := tint.lightened(0.6)
	var lock_alpha := smoothstep(0.0, 0.4, charge_t) * (1.0 - smoothstep(0.5, 0.75, _raw))
	if lock_alpha > 0.0:
		var radius := lerpf(92.0, 34.0, ease(charge_t, 0.4)) - r * 14.0
		var spin := (1.0 - charge_t) * 2.2
		for i in 4:
			var a := i * PI * 0.5 + PI * 0.25 + spin
			draw_arc(
				destination, radius, a - 0.42, a + 0.42, 10, Color(bright, lock_alpha), 3.0, true
			)
			var ray := Vector2.from_angle(i * PI * 0.5 + spin)
			draw_line(
				destination + ray * (radius + 14.0),
				destination + ray * (radius - 10.0),
				Color(Palette.BAD, lock_alpha),
				2.5,
				true
			)
		draw_circle(destination, 4.0, Color(Palette.BAD, lock_alpha), true, -1, true)
	if r <= 0.0:
		return
	var dir := origin.direction_to(destination)
	var reach := origin.distance_to(destination) + 140.0
	var fade := 1.0 - smoothstep(0.7, 1.0, _raw)
	var tip := origin + dir * reach * ease(r, 0.3)
	draw_line(origin, tip, Color(tint, 0.35 * fade), 16.0 * fade + 2.0, true)
	draw_line(origin, tip, Color(bright, fade), 4.0, true)
	draw_line(origin, tip, Color(Color.WHITE, fade), 1.6, true)
	if r > 0.6:
		var cut := smoothstep(0.6, 1.0, r) * 56.0
		var perp := dir.orthogonal()
		for d: Vector2 in [dir + perp, dir - perp]:
			var n := d.normalized()
			draw_line(
				destination - n * cut, destination + n * cut, Color(tint, 0.5 * fade), 10.0, true
			)
			draw_line(
				destination - n * cut, destination + n * cut, Color(Color.WHITE, fade), 4.0, true
			)


func _barrage_point(aim: Vector2, lift: float, t: float) -> Vector2:
	return origin.lerp(aim, t) + Vector2.UP * sin(t * PI) * lift


## Random-target skills: three quick shots per target, each on its own arc.
func _draw_barrage() -> void:
	_draw_area_mark(0.55 * sin(clampf(_raw / WINDUP_END, 0.0, 1.0) * PI))
	var lifts := [74.0, -46.0, 18.0]
	var offsets := [-18.0, 22.0, 0.0]
	for k in 3:
		var start := WINDUP_END + k * 0.09 + target_index * STAGGER
		var t := clampf((_raw - start) / 0.3, 0.0, 1.0)
		if t <= 0.0:
			continue
		var lift: float = lifts[k]
		var aim := destination + Vector2(0.0, offsets[k])
		if t < 1.0:
			var head := _barrage_point(aim, lift, t)
			var dir := (head - _barrage_point(aim, lift, maxf(0.0, t - 0.05))).normalized()
			if dir == Vector2.ZERO:
				dir = origin.direction_to(aim)
			_draw_comet(head, dir, 46.0, 7.0)
			continue
		var age := clampf((_raw - start - 0.3) / 0.14, 0.0, 1.0)
		if age < 1.0:
			var ring := Color(tint.lightened(0.5), 1.0 - age)
			draw_arc(aim, lerpf(8.0, 34.0, age), 0.0, TAU, 24, ring, 3.0, true)
			_draw_star_flare(aim, lerpf(24.0, 8.0, age), 3.0, Color(Color.WHITE, 1.0 - age))


## All-enemy skills: the blow falls on every target from the sky or ground, not from the caster.
func _draw_storm() -> void:
	_draw_area_mark(smoothstep(0.0, 0.5, _raw / WINDUP_END) * (1.0 - _release(0.3)))
	var r := _release(0.42)
	if r <= 0.0:
		return
	match element_id:
		&"fire":
			_draw_meteor(r)
		&"water":
			_draw_geyser(r)
		&"nature":
			_draw_cyclone(r)
		&"light":
			_draw_sky_pillar(r)
		_:
			_draw_rift(r)


func _draw_meteor(r: float) -> void:
	var start := Vector2(destination.x - _side() * 190.0, SKY_TOP)
	if r < 0.6:
		var head := start.lerp(destination, ease(r / 0.6, 2.2))
		_draw_comet(
			head, start.direction_to(destination), minf(150.0, start.distance_to(head)), 16.0
		)
		return
	var burst := (r - 0.6) / 0.4
	var fade := 1.0 - burst
	var ground := _ground()
	draw_circle(destination, lerpf(20.0, 70.0, burst), Color(tint, 0.35 * fade), true, -1, true)
	for i in 7:
		var tip := ground + Vector2.from_angle(-PI + i * PI / 6.0) * lerpf(20.0, 96.0, burst)
		draw_line(ground, tip, Color(tint.lightened(0.6), fade), 5.0 * fade + 1.0, true)


func _draw_geyser(r: float) -> void:
	var ground := _ground()
	var fade := 1.0 - smoothstep(0.75, 1.0, r)
	var bright := tint.lightened(0.6)
	var top := ground + Vector2(0.0, -sin(r * PI) * 200.0)
	var w := lerpf(30.0, 46.0, r)
	draw_colored_polygon(
		PackedVector2Array(
			[
				ground + Vector2(-w, 0),
				top + Vector2(-w * 0.4, 0),
				top + Vector2(w * 0.4, 0),
				ground + Vector2(w, 0),
			]
		),
		Color(tint, 0.42 * fade)
	)
	draw_line(ground, top, Color(Color.WHITE, 0.8 * fade), 5.0, true)
	for i in 6:
		var a := -PI * 0.5 + (i - 2.5) * 0.45
		var drop := top + Vector2.from_angle(a) * 46.0 * r + Vector2(0.0, 120.0 * r * r)
		draw_circle(drop, 5.0, Color(bright, fade), true, -1, true)
	draw_set_transform(ground, 0.0, Vector2(1.0, 0.3))
	draw_arc(Vector2.ZERO, lerpf(30.0, 96.0, r), 0.0, TAU, 40, Color(bright, fade), 3.0, true)
	draw_set_transform(Vector2.ZERO)


func _draw_cyclone(r: float) -> void:
	var ground := _ground()
	var fade := 1.0 - smoothstep(0.75, 1.0, r)
	var bright := tint.lightened(0.6)
	for i in 7:
		var y := ground.y - i * 30.0 * ease(r, 0.5)
		var spin := r * 9.0 + i * 0.8
		draw_set_transform(Vector2(destination.x + sin(spin) * 6.0, y), 0.0, Vector2(1.0, 0.32))
		var radius := 16.0 + i * 9.0
		draw_arc(Vector2.ZERO, radius, spin, spin + 3.6, 18, Color(bright, 0.8 * fade), 3.0, true)
		draw_arc(Vector2.ZERO, radius, spin + PI, spin + PI + 2.0, 12, Color(tint, 0.5 * fade), 5.0)
	for i in 5:
		var a := r * 8.0 + i * TAU / 5.0
		var leaf := Vector2(
			destination.x + cos(a) * (40.0 + i * 8.0), ground.y - 30.0 - i * 30.0 * r
		)
		draw_set_transform(leaf, a, Vector2.ONE * fade)
		_draw_facet(Vector2(12, 0), Vector2(1, 5), Vector2(-9, 0), Vector2(1, -5))
	draw_set_transform(Vector2.ZERO)


func _draw_sky_pillar(r: float) -> void:
	var ground := _ground()
	var fade := 1.0 - smoothstep(0.75, 1.0, r)
	var w := sin(r * PI) * 40.0
	var band_h := (ground.y - SKY_TOP) / 5.0
	# Bands fade toward the sky so the beam has no hard top edge.
	for band in 5:
		var a := (band + 1) / 5.0
		var y := SKY_TOP + band * band_h
		draw_rect(Rect2(destination.x - w, y, w * 2.0, band_h), Color(tint, 0.3 * a))
		draw_rect(
			Rect2(destination.x - w * 0.35, y, w * 0.7, band_h), Color(Color.WHITE, 0.8 * fade * a)
		)
	draw_set_transform(ground, 0.0, Vector2(1.0, 0.3))
	draw_arc(
		Vector2.ZERO, lerpf(24.0, 110.0, r), 0.0, TAU, 40, Color(tint.lightened(0.6), fade), 4.0
	)
	draw_set_transform(Vector2.ZERO)


func _draw_rift(r: float) -> void:
	var ground := _ground()
	var fade := 1.0 - smoothstep(0.75, 1.0, r)
	var open := ease(minf(r * 1.6, 1.0), 0.4)
	draw_set_transform(ground, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 84.0 * open, Color(0.04, 0.01, 0.1, 0.85 * fade), true, -1, true)
	draw_arc(Vector2.ZERO, 84.0 * open, 0.0, TAU, 40, Color(tint.lightened(0.6), fade), 3.0, true)
	draw_set_transform(Vector2.ZERO)
	for i in 6:
		var h := sin(r * PI) * (90.0 + (i % 3) * 34.0)
		var base := Vector2(
			destination.x + (i - 2.5) * 26.0, ground.y + (absf(i - 2.5) - 2.5) * 4.0
		)
		draw_colored_polygon(
			PackedVector2Array(
				[base + Vector2(-8, 0), base + Vector2(0, -h), base + Vector2(8, 0)]
			),
			Color(0.08, 0.02, 0.16, 0.9 * fade)
		)
		draw_line(base, base + Vector2(0, -h), Color(tint.lightened(0.4), fade), 2.0, true)


## Row skills: a tall crescent wave rolls out of the caster and crashes through the column.
func _draw_column() -> void:
	_draw_area_mark(smoothstep(0.0, 0.5, _raw / WINDUP_END) * (1.0 - smoothstep(0.6, 0.8, _raw)))
	var r := smoothstep(WINDUP_END, 0.92, _raw)
	if r <= 0.0:
		return
	var side := _side()
	var fade := 1.0 - smoothstep(0.8, 1.0, r)
	var end_x := destination.x + side * 70.0
	for ghost in 4:
		var x := lerpf(origin.x + side * 40.0, end_x, ease(maxf(0.0, r - ghost * 0.07), 0.6))
		var a := (1.0 - ghost * 0.24) * fade
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 13:
			var f := i / 12.0
			var y := destination.y + lerpf(-112.0, 112.0, f)
			var bulge := sin(f * PI) * 34.0 * side
			outer.append(Vector2(x + bulge, y))
			inner.append(Vector2(x + bulge - side * sin(f * PI) * 16.0, y))
		var poly := outer.duplicate()
		inner.reverse()
		poly.append_array(inner)
		draw_colored_polygon(poly, Color(tint, 0.5 * a))
		draw_polyline(outer, Color(tint.lightened(0.7), a), 3.0 if ghost == 0 else 1.5, true)
