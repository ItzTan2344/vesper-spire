class_name Candle
extends Control
## A wax candle on a small brass dish, with a flame that flickers and lights the wall around it.
## `snuff` puts it out with a curl of smoke.

const WAX := Color("f6e2b2")
const COLD := Color("8f7a58")
const DISH := Color("c79a52")
const FLAME := Color("ffc04a")
const CORE := Color("fff3c4")
const SMOKE_TIME := 1.4

static var _glow: GradientTexture2D

var lit := true
var tall := 34.0

var _clock := randf() * TAU
var _light: TextureRect
## Seconds since the flame went out, while the smoke still rises.
var _smoke := SMOKE_TIME


func _init(p_lit := true, light := 170.0) -> void:
	lit = p_lit
	custom_minimum_size = Vector2(28, 62)
	mouse_filter = MOUSE_FILTER_IGNORE
	_light = glow(light)
	_light.visible = lit
	add_child(_light)


## A soft round pool of candlelight, `px` wide.
static func glow(px: float) -> TextureRect:
	if not _glow:
		var fade := Gradient.new()
		fade.colors = [Color(1, 0.72, 0.32, 0.34), Color(1, 0.6, 0.25, 0.1), Color(1, 0.6, 0.25, 0)]
		fade.offsets = [0.0, 0.5, 1.0]
		_glow = GradientTexture2D.new()
		_glow.gradient = fade
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1, 0.5)
		_glow.width = 128
		_glow.height = 128
	var light := TextureRect.new()
	light.texture = _glow
	light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	light.mouse_filter = MOUSE_FILTER_IGNORE
	light.size = Vector2.ONE * px
	return light


func snuff() -> void:
	lit = false
	_light.hide()
	_smoke = 0.0 if GameState.animated() else SMOKE_TIME
	set_process(GameState.animated())
	queue_redraw()


func _ready() -> void:
	set_process(lit and GameState.animated())


func _process(delta: float) -> void:
	_clock += delta
	if lit:
		_light.modulate.a = 0.9 + sin(_clock * 5.1) * 0.06 + sin(_clock * 11.3) * 0.04
	else:
		_smoke += delta
		set_process(_smoke < SMOKE_TIME)
	queue_redraw()


func _draw() -> void:
	var foot := Vector2(size.x / 2, size.y - 6)
	var wick := foot - Vector2(0, tall)
	draw_rect(Rect2(foot - Vector2(13, 0), Vector2(26, 5)), DISH)
	draw_rect(Rect2(wick - Vector2(6, 0), Vector2(12, tall)), WAX if lit else COLD)
	draw_line(wick, wick - Vector2(0, 5), Palette.INK, 1.5)
	if lit:
		_light.position = wick - Vector2(0, 10) - _light.size / 2
		var sway := sin(_clock * 3.7) * 1.4 + sin(_clock * 8.9) * 0.7
		var reach := 20.0 + sin(_clock * 6.3) * 1.5
		draw_colored_polygon(_flame(wick, reach, 5.5, sway), FLAME)
		draw_colored_polygon(_flame(wick, reach * 0.55, 2.6, sway * 0.5), CORE)
	elif _smoke < SMOKE_TIME:
		var gone := _smoke / SMOKE_TIME
		var curl := PackedVector2Array()
		for i in 12:
			var up := i / 11.0 * 46.0 * minf(1.0, gone * 2)
			curl.append(wick - Vector2(sin(up * 0.16 + _smoke * 4) * up * 0.12, 6 + up))
		draw_polyline(curl, Color(Palette.TEXT, 0.5 * (1.0 - gone)), 2.0, true)


static func _flame(wick: Vector2, reach: float, half: float, sway: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 16:
		var turn := i * TAU / 16
		var rise := (1.0 - cos(turn)) / 2
		var x := sin(turn) * half * (1.0 - rise * 0.55)
		points.append(wick + Vector2(x + sway * rise * rise, -2 - rise * reach))
	return points
