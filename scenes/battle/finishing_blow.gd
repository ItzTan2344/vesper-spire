class_name FinishingBlow
extends Control
## The knockout that ends a battle (Update 040): speed lines burst from the fallen card, the
## screen flashes, the card shatters into shards and a stamp names the outcome. With Reduce
## Effects on, only the stamp shows.

const DURATION := 1.2
const RAYS := 22
const SHARDS := 12

var _center := Vector2.ZERO
var _tint := Palette.GOLD
var _t := 0.0
var _calm := false


## The DEATH event that wiped out the losing side, or null when the battle ended another way
## (the round cap, or a draw-like end with survivors on both sides).
static func final_death(units: Array[BattleUnit], events: Array[BattleEvent]) -> BattleEvent:
	var end: BattleEvent = events[-1] if events else null
	if not end or end.type != BattleEvent.Type.BATTLE_END:
		return null
	var loser := BattleSim.DEFENDER if end.winner == BattleSim.ATTACKER else BattleSim.ATTACKER
	if BattleStats.hp_left(units, loser) > 0.0:
		return null
	for i in range(events.size() - 1, -1, -1):
		var event := events[i]
		if event.type != BattleEvent.Type.DEATH or units[event.target].is_beast():
			continue
		if units[event.target].side == loser:
			return event
	return null


## Plays over `overlay` (a full-rect layer) at `card` for a battle `winner` side. Returns the
## seconds playback should wait.
func play(overlay: Control, card: Control, winner: int) -> float:
	name = "FinishingBlow"
	var player_won := winner == BattleSim.ATTACKER
	var calm := GameState.save.reduce_effects
	_calm = calm
	_tint = Palette.GOLD if player_won else Color("e05a5a")
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	overlay.add_child(self)
	_center = card.global_position - overlay.global_position + card.size * card.scale / 2.0
	var stamp := Screen.heading("FINISH!" if player_won else "FALLEN", 72, _tint)
	stamp.name = "Stamp"
	stamp.label_settings = Palette.title_settings(72, _tint)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.set_anchors_and_offsets_preset(PRESET_CENTER)
	stamp.grow_horizontal = GROW_DIRECTION_BOTH
	stamp.grow_vertical = GROW_DIRECTION_BOTH
	stamp.pivot_offset = Vector2(160, 45)
	stamp.rotation = -0.08
	add_child(stamp)
	var tween := create_tween()
	if calm:
		stamp.modulate.a = 0.0
		tween.tween_property(stamp, "modulate:a", 1.0, 0.2)
		tween.tween_interval(DURATION * 0.5)
		tween.tween_callback(queue_free)
		return DURATION * 0.6
	stamp.scale = Vector2(2.4, 2.4)
	stamp.modulate.a = 0.0
	var pop := create_tween().set_parallel()
	pop.tween_property(stamp, "scale", Vector2.ONE, 0.22).set_delay(0.18)
	pop.tween_property(stamp, "modulate:a", 1.0, 0.12).set_delay(0.18)
	_shatter(card)
	tween.tween_method(_advance, 0.0, 1.0, DURATION)
	tween.tween_callback(queue_free)
	return DURATION


func _advance(value: float) -> void:
	_t = value
	queue_redraw()


func _draw() -> void:
	if _calm:
		return
	var fade := 1.0 - smoothstep(0.7, 1.0, _t)
	# A dim veil, then a white flash that fades in the first fifth.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45 * fade))
	var flash := 1.0 - smoothstep(0.0, 0.2, _t)
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.55 * flash))
	var reach := size.length()
	var grow := ease(clampf(_t / 0.25, 0.0, 1.0), 0.3)
	for i in RAYS:
		var angle := TAU * i / RAYS + _t * 0.4
		var spread := 0.05 if i % 2 else 0.025
		var inner := 70.0 + 30.0 * (i % 3)
		var outer := inner + reach * grow
		var points := PackedVector2Array(
			[
				_center + Vector2.from_angle(angle - spread) * inner,
				_center + Vector2.from_angle(angle) * outer,
				_center + Vector2.from_angle(angle + spread) * inner,
			]
		)
		draw_colored_polygon(points, Color(_tint, 0.35 * fade))
	draw_circle(_center, 46.0 + 120.0 * grow, Color(_tint, 0.18 * fade), false, 6.0, true)


## Triangle shards of the card's colour fly out and fall.
func _shatter(card: Control) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var half := card.size * card.scale / 2.0
	for i in SHARDS:
		var shard := Polygon2D.new()
		var r := rng.randf_range(8.0, 18.0)
		shard.polygon = PackedVector2Array(
			[Vector2(-r, -r * 0.6), Vector2(r, -r * 0.2), Vector2(rng.randf_range(-r, r), r)]
		)
		shard.color = _tint.lerp(Color.WHITE, rng.randf_range(0.0, 0.5))
		shard.position = (
			_center
			+ Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y)) * 0.6
		)
		add_child(shard)
		var away := (shard.position - _center).normalized() * rng.randf_range(120.0, 260.0)
		var tween := shard.create_tween().set_parallel()
		tween.tween_property(shard, "position", shard.position + away + Vector2(0, 140), DURATION)
		tween.tween_property(shard, "rotation", rng.randf_range(-6.0, 6.0), DURATION)
		tween.tween_property(shard, "modulate:a", 0.0, DURATION).set_ease(Tween.EASE_IN)
