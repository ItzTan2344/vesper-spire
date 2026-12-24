class_name HubTable
extends Control
## The Hub's round table on a plank floor: a gold-inlaid rim, oxblood felt, an engraved chart that
## turns slowly and candlelight from two corners. Only the chart and the light ever move.

const PLANKS := [Color("331b14"), Color("392017"), Color("2e1712")]
const SEAM := Color("1e0f0a")
const PLANK_WIDTH := 143.0
const RIM := [Color("94592f"), Color("5e341c")]
const FELT := [Color("8a2438"), Color("3a0b19")]
const HEART := Color("5f1629")
## The table's middle, from the middle of the window.
const MIDDLE := Vector2(0, 14)
const RADIUS := 472.0
const FELT_RADIUS := 430.0
const CHART_RADIUS := 318.0
const HEART_RADIUS := 228.0
const CANDLES := [Vector2(-560, -270), Vector2(560, 270)]
const CANDLE_SIZE := 760.0

var _chart: Control
var _lights: Array[TextureRect] = []


func _init() -> void:
	name = "HubTable"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _ready() -> void:
	resized.connect(_arrange)
	_chart = Control.new()
	_chart.mouse_filter = MOUSE_FILTER_IGNORE
	_chart.draw.connect(_draw_chart)
	add_child(_chart)
	var heart := Control.new()
	heart.mouse_filter = MOUSE_FILTER_IGNORE
	heart.draw.connect(
		func() -> void:
			heart.draw_circle(Vector2.ZERO, HEART_RADIUS, HEART, true, -1.0, true)
			Engraving.ring(heart, Vector2.ZERO, HEART_RADIUS, 2.5)
			Engraving.ring(heart, Vector2.ZERO, HEART_RADIUS - 9, 1.0)
	)
	_chart.add_child(heart)
	var fade := Gradient.new()
	fade.colors = [Color(1, 0.72, 0.32, 0.34), Color(1, 0.6, 0.25, 0.1), Color(1, 0.6, 0.25, 0)]
	fade.offsets = [0.0, 0.5, 1.0]
	var glow := GradientTexture2D.new()
	glow.gradient = fade
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1, 0.5)
	glow.width = 128
	glow.height = 128
	for i in CANDLES.size():
		var light := TextureRect.new()
		light.texture = glow
		light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		light.mouse_filter = MOUSE_FILTER_IGNORE
		light.size = Vector2.ONE * CANDLE_SIZE
		add_child(light)
		_lights.append(light)
	_arrange()


## Turns the chart to `turn` radians and flickers the candles.
func move(turn: float, clock: float) -> void:
	_chart.rotation = turn
	for i in _lights.size():
		var beat := sin(clock * 5.1 + i * 2) * 0.05 + sin(clock * 11.3 + i) * 0.03
		_lights[i].modulate.a = 0.92 + beat


func _arrange() -> void:
	_chart.position = size / 2 + MIDDLE
	for i in _lights.size():
		_lights[i].position = size / 2 + CANDLES[i] * size / Vector2(1280, 720)
		_lights[i].position -= Vector2.ONE * CANDLE_SIZE / 2


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SEAM)
	for i in ceili(size.x / PLANK_WIDTH):
		draw_rect(Rect2(i * PLANK_WIDTH, 0, PLANK_WIDTH - 2, size.y), PLANKS[i % PLANKS.size()])
	var middle := size / 2 + MIDDLE
	draw_circle(middle + Vector2(0, 22), RADIUS + 8, Color(0, 0, 0, 0.45), true, -1.0, true)
	Engraving.disc(self, middle, RADIUS, RIM[1], RIM[0])
	for i in 24:
		var way := Vector2.from_angle((i + 0.5) * TAU / 24)
		Engraving.star(self, middle + way * 453, 9, Palette.GOLD, false)
	draw_circle(middle, FELT_RADIUS + 6, Palette.GOLD, true, -1.0, true)
	Engraving.disc(self, middle, FELT_RADIUS, FELT[0], FELT[1])
	Engraving.ring(self, middle, FELT_RADIUS - 10, 1.5)


func _draw_chart() -> void:
	Engraving.ring(_chart, Vector2.ZERO, CHART_RADIUS, 3.0)
	for i in 72:
		var way := Vector2.from_angle(i * TAU / 72)
		var reach := 344.0 if i % 6 == 0 else 329.0
		_chart.draw_line(way * CHART_RADIUS, way * reach, Palette.GOLD, 2.0, true)
	Engraving.rays(_chart, Vector2.ZERO, 350, 412, 120, 1.1, 0.75, Color(Palette.GOLD, 0.7))
	for turn in 2:
		for i in 3:
			var from := Vector2.from_angle(turn * TAU / 6 + i * TAU / 3) * CHART_RADIUS
			var to := Vector2.from_angle(turn * TAU / 6 + (i + 1) * TAU / 3) * CHART_RADIUS
			_chart.draw_line(from, to, Color(Palette.GOLD, 0.45), 1.0, true)
