class_name CardFan
extends Control
## One big troop card with the others fanned out behind it. Pressing a card behind brings it to
## the front; pressing the front card asks to `inspect` it.

signal inspect(card: TroopCard)

const HERO_HEIGHT := 0.8
const HERO_SCALE := 1.8
const BACK_SHARE := 0.68
const BACK_SHADE := Color(0.66, 0.66, 0.78)
## Angles of the cards behind, nearest and farthest, in degrees.
const SPREAD := Vector2(10, 40)
const MOVE_TIME := 0.32

var _cards: Array[TroopCard] = []
var _front := 0


func _init() -> void:
	name = "SpotlightFan"
	size_flags_vertical = SIZE_EXPAND_FILL
	size_flags_horizontal = SIZE_EXPAND_FILL
	resized.connect(_arrange.bind(false))


func add_card(card: TroopCard) -> void:
	_cards.append(card)
	add_child(card)
	card.pressed.connect(_on_pressed.bind(card))
	card.mouse_entered.connect(_light.bind(card, true))
	card.mouse_exited.connect(_light.bind(card, false))
	_arrange(false)


## The card in front.
func hero() -> TroopCard:
	return _cards[_front]


func _on_pressed(card: TroopCard) -> void:
	if card == hero():
		inspect.emit(card)
		return
	_front = _cards.find(card)
	_arrange(GameState.animated())


func _light(card: TroopCard, is_over: bool) -> void:
	if card != hero():
		card.self_modulate = Color.WHITE
		card.modulate = Color.WHITE if is_over else BACK_SHADE


func _arrange(moving: bool) -> void:
	if _cards.is_empty() or size.x <= 0 or size.y <= 0:
		return
	var big := minf(HERO_SCALE, size.y * HERO_HEIGHT / TroopCard.SIZE.y)
	var small := big * BACK_SHARE
	var tilt := deg_to_rad(SPREAD.y)
	var half := (TroopCard.SIZE.x * cos(tilt) + TroopCard.SIZE.y * sin(tilt)) * small / 2
	var reach := minf(size.x / 2 - half, TroopCard.SIZE.x * big * 0.95)
	var others := _cards.size() - 1
	# Right-hand cards follow the front one, left-hand cards come before it.
	var right := ceili(others / 2.0)
	for step in range(others, -1, -1):
		var card := _cards[(_front + step) % _cards.size()]
		var goal := {"position": size / 2, "rotation": 0.0, "scale": Vector2.ONE * big}
		if step > 0:
			var side := 1 if step <= right else -1
			var place := step if side > 0 else others + 1 - step
			var most := right if side > 0 else others - right
			var angle := deg_to_rad(lerpf(SPREAD.x, SPREAD.y, place / float(most)))
			var out := sin(angle) / sin(tilt) * reach
			goal.position += Vector2(side * out, (1 - cos(angle)) * reach * 0.7)
			goal.rotation = side * angle
			goal.scale = Vector2.ONE * small
		goal.position -= TroopCard.SIZE / 2
		card.modulate = Color.WHITE if step == 0 else BACK_SHADE
		if moving:
			var tween := card.create_tween().set_parallel().set_trans(Tween.TRANS_BACK)
			tween.set_ease(Tween.EASE_OUT)
			for property: String in goal:
				tween.tween_property(card, property, goal[property], MOVE_TIME)
		else:
			for property: String in goal:
				card.set(property, goal[property])
	# Tree order decides both what is drawn on top and what the pointer hits.
	for i in range(others, 0, -1):
		var step := (i + 1) / 2 if i % 2 else others + 1 - i / 2
		move_child(_cards[(_front + step) % _cards.size()], -1)
	move_child(hero(), -1)
