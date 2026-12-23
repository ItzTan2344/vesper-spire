class_name CardFan
extends Control
## Troop cards held like a hand. The one under the pointer comes to the front.

const CARD_SCALE := 1.15
const HOVER_GROWTH := 1.1
const MAX_STEP := 168.0
## Tilt between neighbours and the drop at the ends, for a full hand of `FULL_HAND` cards.
const TILT := 3.4
const END_DROP := 46.0
const FULL_HAND := 8


func _init() -> void:
	name = "SpotlightFan"
	size_flags_vertical = SIZE_EXPAND_FILL
	size_flags_horizontal = SIZE_EXPAND_FILL
	resized.connect(_arrange)


func add_card(card: TroopCard) -> void:
	add_child(card)
	card.mouse_entered.connect(_raise.bind(card, true))
	card.mouse_exited.connect(_raise.bind(card, false))
	_arrange()


func _arrange() -> void:
	var count := get_child_count()
	if count == 0:
		return
	var last := maxf(count - 1, 1)
	var card_width := TroopCard.SIZE.x * CARD_SCALE
	var step := minf(MAX_STEP, (size.x - card_width * 1.2) / last)
	var spread := minf(last / (FULL_HAND - 1), 1.0)
	for i in count:
		var card := get_child(i) as TroopCard
		var side := i - (count - 1) / 2.0
		var reach := side / (last / 2.0)
		card.scale = Vector2.ONE * CARD_SCALE
		card.rotation_degrees = reach * TILT * (FULL_HAND - 1) / 2.0 * spread
		var center := Vector2(
			size.x / 2.0 + side * step, size.y / 2.0 + END_DROP * spread * (reach * reach - 0.5)
		)
		card.position = center - TroopCard.SIZE / 2.0


func _raise(card: TroopCard, is_up: bool) -> void:
	card.z_index = 1 if is_up else 0
	var goal := Vector2.ONE * CARD_SCALE * (HOVER_GROWTH if is_up else 1.0)
	if GameState.save.reduce_effects:
		card.scale = goal
		return
	card.create_tween().tween_property(card, "scale", goal, 0.12)
