class_name Sparks
extends RefCounted
## One-shot bursts of small bright flakes. Silent with Reduce effects or without a display.

const WAX: Array[Color] = [WaxSeal.WAX, WaxSeal.FACE, WaxSeal.SHINE]
const GILT: Array[Color] = [Palette.GOLD, Palette.GOLD_LIT, Color.WHITE]


static func burst(
	on: Node, at: Vector2, colors: Array[Color], amount := 28, speed := 320.0
) -> void:
	if not GameState.animated():
		return
	for color in colors:
		var flakes := CPUParticles2D.new()
		flakes.position = at
		flakes.z_index = 90
		flakes.one_shot = true
		flakes.explosiveness = 1.0
		flakes.amount = maxi(1, floori(amount / float(colors.size())))
		flakes.lifetime = 0.8
		flakes.direction = Vector2.UP
		flakes.spread = 180.0
		flakes.gravity = Vector2(0, 700)
		flakes.initial_velocity_min = speed * 0.3
		flakes.initial_velocity_max = speed
		flakes.angular_velocity_min = -400.0
		flakes.angular_velocity_max = 400.0
		flakes.scale_amount_min = 3.0
		flakes.scale_amount_max = 8.0
		flakes.color = color
		flakes.finished.connect(flakes.queue_free)
		on.add_child(flakes)
		flakes.emitting = true
