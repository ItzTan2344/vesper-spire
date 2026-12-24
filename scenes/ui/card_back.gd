class_name CardBack
extends Control
## The back of a tarot card in a room's color, with that room's icon in the middle.

const DISC := 0.22
const RAYS := Vector2(0.27, 0.42)
const ICON := 0.26

var room := &"":
	set(value):
		room = value
		if _icon:
			_icon.kind = Palette.room_icon(room)
		queue_redraw()

var _icon: GameIcon


static func make(p_room: StringName, area: Vector2) -> CardBack:
	var back := CardBack.new()
	back.room = p_room
	back.size = area
	back.custom_minimum_size = area
	return back


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	_icon = GameIcon.make(Palette.room_icon(room), size.x * ICON, Palette.GOLD_LIT)
	add_child(_icon)
	_icon.position = (size - Vector2.ONE * size.x * ICON) / 2


func _draw() -> void:
	var tone := Palette.room(room)
	var middle := size / 2
	draw_rect(Rect2(Vector2.ZERO, size), tone)
	Engraving.border(self, Rect2(Vector2.ZERO, size), size.x * 0.045)
	Engraving.rays(self, middle, size.x * RAYS.x, size.x * RAYS.y, 32, maxf(1.0, size.x / 220))
	draw_circle(middle, size.x * DISC, tone.darkened(0.45), true, -1.0, true)
	Engraving.ring(self, middle, size.x * DISC, maxf(1.2, size.x / 160))
