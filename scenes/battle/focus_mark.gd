class_name FocusMark
extends Control
## The reticle over the enemy under Focus Fire. Added to its card, so it moves with it.

## Sits on the card's art, clear of its name and stats.
const CENTER := Vector2(74, 56)
const RADIUS := 38.0

var _t := 0.0


func _init() -> void:
	name = "FocusMark"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if not GameState.save.reduce_effects:
		_t += delta
		queue_redraw()


func _draw() -> void:
	draw_set_transform(CENTER, _t * 0.8)
	var pulse := RADIUS + sin(_t * 4.0) * 3.0
	for pass_color: Array in [[Color(0, 0, 0, 0.55), 8.0], [Palette.WARN, 4.0]]:
		for i in 4:
			var angle := i * TAU / 4.0
			draw_arc(
				Vector2.ZERO, pulse, angle + 0.25, angle + 1.32, 16, pass_color[0], pass_color[1]
			)
			var spoke := Vector2.from_angle(angle)
			draw_line(spoke * (pulse - 14.0), spoke * (pulse + 8.0), pass_color[0], pass_color[1])
