class_name MissionTrack
extends Control
## One lock per daily mission: dim while in progress, a gold ring when ready to claim, solid gold
## once claimed.

enum { TODO, READY, CLAIMED }

const STEP := 56.0
const RADIUS := 21.0

var states: Array[int] = []


func _ready() -> void:
	custom_minimum_size = Vector2(STEP * states.size(), 44)
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in states.size():
		var tone: Color = [Palette.LINE, Palette.GOLD, Palette.INK][states[i]]
		var icon := GameIcon.make(&"check" if states[i] == CLAIMED else &"lock", 22, tone)
		add_child(icon)
		icon.position = Vector2(STEP * (i + 0.5) - 11, 11)


func claimed_count() -> int:
	return states.count(CLAIMED)


func _draw() -> void:
	for i in states.size():
		var center := Vector2(STEP * (i + 0.5), 22)
		if states[i] == CLAIMED:
			for glow in 4:
				draw_circle(center, RADIUS + 2 + glow * 3, Color(Palette.WARN, 0.1))
		var lit := states[i] == CLAIMED
		draw_circle(center, RADIUS, Palette.GOLD if lit else Palette.INK, true, -1.0, true)
		var edge := Palette.LINE if states[i] == TODO else Palette.GOLD_LIT
		Engraving.ring(self, center, RADIUS, 2.0, edge)
