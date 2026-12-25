class_name WarRoom
extends Control
## The plank floor of the Team screen, lit by two candles outside the picture.

const CANDLES := [Vector2(0.09, 0.05), Vector2(0.78, 0.98)]
const LIGHT := 620.0

var _clock := 0.0
var _lights: Array[TextureRect] = []


func _init() -> void:
	name = "WarRoom"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for i in CANDLES.size():
		var light := Candle.glow(LIGHT)
		_lights.append(light)
		add_child(light)
	resized.connect(_arrange)


func _ready() -> void:
	set_process(GameState.animated())


func _process(delta: float) -> void:
	_clock += delta
	for i in _lights.size():
		_lights[i].modulate.a = (
			0.9 + sin(_clock * 5.1 + i * 2) * 0.05 + sin(_clock * 11.3 + i) * 0.03
		)


func _arrange() -> void:
	for i in _lights.size():
		_lights[i].position = size * CANDLES[i] - _lights[i].size / 2


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), HubTable.SEAM)
	var wide := HubTable.PLANK_WIDTH
	for i in ceili(size.x / wide):
		var plank := Rect2(i * wide, 0, wide - 2, size.y)
		draw_rect(plank, HubTable.PLANKS[i % HubTable.PLANKS.size()])
