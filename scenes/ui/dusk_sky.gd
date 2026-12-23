class_name DuskSky
extends Control
## A dusk sky with a low moon over dark hills, behind Summon, the Spire and the story scenes.

const SKY := [Color("2f2266"), Color("6a3f86"), Color("a86079")]
const MOON := Color("ffe7ae")
const HILLS := [Color("533268"), Color("35235f"), Palette.PANEL]
## Each hill's heights along its width, as a share of the screen's height.
const RIDGES := [
	[0.60, 0.47, 0.58, 0.50, 0.61, 0.49, 0.60],
	[0.69, 0.65, 0.63, 0.66, 0.69, 0.68, 0.64],
	[0.78, 0.75, 0.74, 0.75, 0.76, 0.75, 0.73],
]

## Where the moon sits, as a share of the area between the two margins.
var moon := Vector2(0.5, 0.44)
## Pixels at each side that other controls cover.
var left_margin := 0.0
var right_margin := 0.0


func _init() -> void:
	name = "DuskSky"
	mouse_filter = MOUSE_FILTER_IGNORE
	modulate = Color(Screen.BACKDROP_LIGHT, Screen.BACKDROP_LIGHT, Screen.BACKDROP_LIGHT)


func _draw() -> void:
	var middle := size.y * 0.45
	var bottom := size.y * 0.78
	_draw_band(0.0, middle, SKY[0], SKY[1])
	_draw_band(middle, bottom, SKY[1], SKY[2])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 60:
		var spot := Vector2(rng.randf() * size.x, rng.randf() * size.y * 0.42)
		draw_circle(spot, rng.randf_range(0.6, 1.5), Color(Palette.TEXT, rng.randf_range(0.2, 0.7)))
	var open_width := size.x - left_margin - right_margin
	var center := Vector2(left_margin + open_width * moon.x, size.y * moon.y)
	var radius := size.y * 0.19
	for i in 14:
		draw_circle(center, radius * (1.0 + i * 0.11), Color(MOON, 0.022))
	draw_circle(center, radius, MOON, true, -1.0, true)
	for i in HILLS.size():
		_draw_hill(RIDGES[i], HILLS[i])


func _draw_band(top: float, bottom: float, from: Color, to: Color) -> void:
	draw_polygon(
		[Vector2(0, top), Vector2(size.x, top), Vector2(size.x, bottom), Vector2(0, bottom)],
		[from, from, to, to]
	)


func _draw_hill(heights: Array, color: Color) -> void:
	var curve := Curve2D.new()
	var step := size.x / (heights.size() - 1)
	for i in heights.size():
		var reach := Vector2(step * 0.4, 0)
		curve.add_point(Vector2(step * i, size.y * heights[i]), -reach, reach)
	var points := curve.tessellate(4)
	points.append(size)
	points.append(Vector2(0, size.y))
	draw_colored_polygon(points, color)
