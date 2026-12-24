class_name MissionRoom
extends Control
## The Missions wall: lamplit timber with the shelf the mission cards stand on.

const BOARDS := [Color("6a3f22"), Color("633a1f"), Color("5d361c")]
const SEAM := Color("40230f")
const BOARD := 88.0
const CABINET := Color("3a1f12")
const SHELF := Color("a86c39")
## The shelf's distance from the bottom of the window.
const SHELF_UP := 134.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _ready() -> void:
	var fade := Gradient.new()
	fade.colors = [
		Color(1, 0.74, 0.36, 0.42), Color(0.5, 0.25, 0.1, 0.05), Color(0.07, 0.03, 0.02, 0.62)
	]
	fade.offsets = [0.0, 0.5, 1.0]
	var light := GradientTexture2D.new()
	light.gradient = fade
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.55, 0.15)
	light.fill_to = Vector2(1.15, 0.7)
	light.width = 256
	light.height = 144
	var lamp := TextureRect.new()
	lamp.texture = light
	lamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lamp.mouse_filter = MOUSE_FILTER_IGNORE
	lamp.show_behind_parent = false
	lamp.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(lamp)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SEAM)
	for i in ceili(size.y / BOARD):
		draw_rect(Rect2(0, i * BOARD, size.x, BOARD - 2), BOARDS[i % BOARDS.size()])
	var top := size.y - SHELF_UP
	draw_rect(Rect2(0, top + 20, size.x, SHELF_UP), CABINET)
	draw_rect(Rect2(0, top + 20, size.x, 12), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(0, top, size.x, 20), SHELF)
	draw_line(Vector2(0, top + 10), Vector2(size.x, top + 10), Palette.GOLD, 2.0)
