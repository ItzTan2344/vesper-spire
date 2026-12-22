class_name StatusAura
extends Control
## Lasting looped visuals on a battle card for each status it carries (Updates 035, 068).
## Fire, armor, cracks and frost are painted by status_aura.gdshader; everything that moves as
## a separate object is drawn here. The StatusSeal badges stay the exact readout.

const SHADER := preload("res://assets/shaders/status_aura.gdshader")
const MARGIN := 48.0
## Shader weight for each status painted by the shader.
const SHADER_PARAMS := {
	EffectData.Status.BURN: &"burn",
	EffectData.Status.DEF_UP: &"armor",
	EffectData.Status.DEF_DOWN: &"cracks",
	EffectData.Status.SPD_DOWN: &"frost",
}
const FADE_SPEED := 4.0
## Fire height while it smoulders, and when it lands or ticks.
const BURN_REST := 0.6
const BURN_PEAK := 1.3
const EMBER := Color("ffc266")
const STUN_TINT := Color("ffe27a")
const ARC_TINT := Color("c9b0ff")
const ATK_UP_TINT := Color("ff7a4a")
const ATK_DOWN_TINT := Color("a8596a")
const HASTE_TINT := Color("7ee8b0")

var statuses: Array[int] = []
## Status -> how visible it is right now, so effects ease in and out.
var _weights := {}
var _flare := 0.0
var _time := randf() * 20.0
var _paint: ColorRect
var _material: ShaderMaterial
## Drawn behind the card, so orbits pass around it.
var _behind: Control


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("card", TroopCard.SIZE)
	_material.set_shader_parameter("margin", MARGIN)
	_material.set_shader_parameter("seed", randf())
	_paint = ColorRect.new()
	_paint.material = _material
	_paint.size = TroopCard.SIZE + Vector2.ONE * MARGIN * 2
	_paint.mouse_filter = MOUSE_FILTER_IGNORE
	_paint.hide()
	add_child(_paint)
	set_process(false)


## Adds the layer behind the card. It must be the card's own child to sort under its panel.
func attach(card: Control) -> void:
	_behind = Control.new()
	_behind.show_behind_parent = true
	_behind.mouse_filter = MOUSE_FILTER_IGNORE
	_behind.draw.connect(_draw_orbits.bind(_behind, false))
	card.add_child(_behind)
	card.add_child(self)


func add(status: int) -> void:
	if status not in statuses:
		statuses.append(status)
	if status == EffectData.Status.BURN:
		flare()
	set_process(true)


func remove(status: int) -> void:
	statuses.erase(status)


func clear() -> void:
	statuses.clear()
	_weights.clear()
	_flare = 0.0
	set_process(false)
	_refresh()


## Makes the fire surge, as it lands and on every burn tick.
func flare() -> void:
	_flare = 1.0


func _process(delta: float) -> void:
	_time += delta
	_flare = move_toward(_flare, 0.0, delta * 1.4)
	for status in statuses:
		_weights[status] = move_toward(_weight(status), 1.0, delta * FADE_SPEED)
	for status: int in _weights.keys():
		if status in statuses:
			continue
		_weights[status] = move_toward(_weight(status), 0.0, delta * FADE_SPEED)
		if _weights[status] <= 0.0:
			_weights.erase(status)
	if _weights.is_empty():
		set_process(false)
	_refresh()


func _weight(status: int) -> float:
	return _weights.get(status, 0.0)


func _refresh() -> void:
	var painted := false
	for status: int in SHADER_PARAMS:
		var weight := _weight(status)
		painted = painted or weight > 0.0
		if status == EffectData.Status.BURN:
			weight *= BURN_REST + _flare * (BURN_PEAK - BURN_REST)
		_material.set_shader_parameter(SHADER_PARAMS[status], weight)
	_material.set_shader_parameter("time", _time)
	_paint.visible = painted
	# The card is a container that insets this node, so shift back to the card's own corner.
	_paint.position = -position - Vector2.ONE * MARGIN
	queue_redraw()
	if _behind:
		_behind.queue_redraw()


func _draw() -> void:
	draw_set_transform(-position)
	_draw_embers(_weight(EffectData.Status.BURN))
	_draw_swords(_weight(EffectData.Status.ATK_UP), true)
	_draw_swords(_weight(EffectData.Status.ATK_DOWN), false)
	_draw_shock(_weight(EffectData.Status.STUN))
	_draw_orbits(self, true)


func _draw_embers(weight: float) -> void:
	if weight <= 0.0:
		return
	for i in 9:
		var t := fposmod(_time * (0.35 + 0.07 * (i % 4)) + i * 0.37, 1.0)
		var x := lerpf(-6.0, TroopCard.SIZE.x + 6.0, fposmod(i * 0.618, 1.0))
		var from_y := 0.0 if i % 3 else TroopCard.SIZE.y * 0.6
		if from_y > 0.0:
			x = -4.0 if i % 2 else TroopCard.SIZE.x + 4.0
		var at := Vector2(x + sin(t * 7.0 + i) * 7.0, from_y - t * 74.0)
		draw_circle(at, 2.2 * (1.0 - t) + 0.5, Color(EMBER, (1.0 - t) * weight), true, -1, true)


## ATK Up: blades rise beside the card. ATK Down: snapped blades tumble past it.
func _draw_swords(weight: float, up: bool) -> void:
	if weight <= 0.0:
		return
	var tint := ATK_UP_TINT if up else ATK_DOWN_TINT
	for i in 4:
		var t := fposmod(_time * (0.5 if up else 0.32) + i * 0.29, 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := TroopCard.SIZE.x / 2 + side * (TroopCard.SIZE.x / 2 + 12.0 + (i % 3) * 5.0)
		var y := lerpf(TroopCard.SIZE.y - 10.0, 24.0, t if up else 1.0 - t)
		var alpha := sin(t * PI) * weight
		var angle := 0.0 if up else side * (0.5 + t * 2.4)
		draw_set_transform(Vector2(x, y) - position, angle, Vector2.ONE * 1.35)
		_draw_sword(tint, alpha, up)
		draw_set_transform(-position)


func _draw_sword(tint: Color, alpha: float, whole: bool) -> void:
	var steel := Color(tint.lightened(0.7), alpha)
	var shade := Color(tint.lightened(0.25), alpha)
	var tip := -21.0 if whole else -4.0
	var shoulder := tip + 9.0 if whole else tip + 3.0
	draw_colored_polygon(
		PackedVector2Array(
			[Vector2(0, 5), Vector2(-2.8, 5), Vector2(-2.2, shoulder), Vector2(0, tip)]
		),
		steel
	)
	draw_colored_polygon(
		PackedVector2Array(
			[Vector2(0, 5), Vector2(0, tip), Vector2(2.2, shoulder), Vector2(2.8, 5)]
		),
		shade
	)
	draw_line(Vector2(-6.5, 6), Vector2(6.5, 6), Color(tint, alpha), 2.4, true)
	draw_line(Vector2(0, 6), Vector2(0, 12), Color(tint.darkened(0.2), alpha), 2.4, true)
	if not whole:
		draw_colored_polygon(
			PackedVector2Array([Vector2(0, -7), Vector2(5, -9), Vector2(5, -17)]), steel
		)


## Stun: the portrait dims and sparks crawl over it. The star halo is in _draw_orbits.
func _draw_shock(weight: float) -> void:
	if weight <= 0.0:
		return
	# Fades out above the seals and the family icon.
	var veil := Color(0.09, 0.05, 0.2, 0.5 * weight)
	var right := TroopCard.SIZE.x - 4
	draw_polygon(
		PackedVector2Array([Vector2(4, 4), Vector2(right, 4), Vector2(right, 82), Vector2(4, 82)]),
		PackedColorArray([veil, veil, Color(veil, 0), Color(veil, 0)])
	)
	for i in 3:
		var beat := floori(_time * 9.0 + i * 0.33)
		var roll := hash(beat * 7 + i * 131)
		if roll % 5 > 2:
			continue
		var from := Vector2(12 + roll % 110, 14 + (roll / 128) % 40)
		var to := from + Vector2(((roll / 16) % 70) - 35, 24 + (roll / 64) % 28)
		to.x = clampf(to.x, 10.0, TroopCard.SIZE.x - 10.0)
		var bolt := PackedVector2Array([from])
		for k in range(1, 5):
			var wobble := float((roll / (k * 37)) % 17) - 8.0
			bolt.append(from.lerp(to, k / 5.0) + (to - from).orthogonal().normalized() * wobble)
		bolt.append(to)
		draw_polyline(bolt, Color(ARC_TINT, 0.3 * weight), 5.0, true)
		draw_polyline(bolt, Color(ARC_TINT.lightened(0.6), 0.95 * weight), 1.6, true)


## Rings that circle the card. `front` picks the half nearest the viewer.
func _draw_orbits(canvas: Control, front: bool) -> void:
	canvas.draw_set_transform(-canvas.position)
	var stun := _weight(EffectData.Status.STUN)
	if stun > 0.0:
		var center := Vector2(TroopCard.SIZE.x / 2, 0)
		var radii := Vector2(64, 13)
		_draw_half_ring(canvas, center, radii, front, Color(STUN_TINT, 0.5 * stun))
		for i in 5:
			var angle := fposmod(_time * 2.2 + i * TAU / 5.0, TAU)
			if (angle < PI) != front:
				continue
			var at := center + Vector2.from_angle(angle) * radii
			var px := (7.5 + sin(angle) * 2.5) * (1.0 + 0.15 * sin(_time * 8.0 + i * 2.0))
			canvas.draw_circle(at, px, Color(STUN_TINT, 0.16 * stun))
			canvas.draw_colored_polygon(_glint(at, px), Color(STUN_TINT.lightened(0.3), stun))
	var haste := _weight(EffectData.Status.SPD_UP)
	if haste > 0.0:
		# Matches the glowing pad ArenaLayout draws under the card.
		var feet := Vector2(TroopCard.SIZE.x / 2, TroopCard.SIZE.y - 4)
		for i in 3:
			_draw_comet(canvas, feet, Vector2(96 - i * 7, 26 - i * 2), i * TAU / 3.0, front, haste)


func _draw_half_ring(
	canvas: Control, center: Vector2, radii: Vector2, front: bool, color: Color
) -> void:
	var points := PackedVector2Array()
	for i in 21:
		var angle := PI * i / 20.0 + (0.0 if front else PI)
		points.append(center + Vector2.from_angle(angle) * radii)
	canvas.draw_polyline(points, color, 1.5, true)


## SPD Up: a streak of wind racing round the card's feet.
func _draw_comet(
	canvas: Control, center: Vector2, radii: Vector2, offset: float, front: bool, weight: float
) -> void:
	var head := _time * 6.5 + offset
	for k in range(1, 25):
		var angle := fposmod(head - k * 0.07, TAU)
		if (angle < PI) != front:
			continue
		var quad := PackedVector2Array()
		for end: Array in [[k, 1.0], [k, -1.0], [k + 1, -1.0], [k + 1, 1.0]]:
			# A sharp nose, then a long taper.
			var width: float = minf(end[0] / 3.0, 1.0) * (1.0 - end[0] / 26.0) * 3.0
			var along: float = angle - (end[0] - k) * 0.07
			quad.append(center + Vector2.from_angle(along) * (radii + Vector2.ONE * width * end[1]))
		var fade := 1.0 - k / 26.0
		canvas.draw_colored_polygon(quad, Color(HASTE_TINT.lightened(fade * 0.6), fade * weight))


static func _glint(at: Vector2, px: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 8:
		points.append(at + Vector2.from_angle(k * PI / 4.0) * (px if k % 2 == 0 else px * 0.3))
	return points
