class_name BattleFx
extends RefCounted
## Playback effects for BattleScreen: casts, hits, floating text, shake, hit-stop and the
## marker over the acting card. Changes what is drawn in the arena, never the battle itself.

const AttackEffect := preload("res://scenes/battle/attack_effect.gd")
const SkillBanner := preload("res://scenes/battle/skill_banner.gd")
const CARD_SIZE := TroopCard.SIZE
const BURN_COLOR := Color("ff7a3d")
const STRONG_COLOR := Color("ff9f43")
const WEAK_COLOR := Color("aab7b8")
const CRIT_COLOR := Color("f4d03f")
const HEAL_COLOR := Color("58d68d")
const VFX := {
	&"hit": preload("res://assets/vfx/hit.tscn"),
	&"crit": preload("res://assets/vfx/crit.tscn"),
	&"heal": preload("res://assets/vfx/heal.tscn"),
	&"burst": preload("res://assets/vfx/burst.tscn"),
}
const SHAKE_CRIT := 6.0
const SHAKE_DEATH := 4.0
const SHAKE_SKILL := 2.5
## Seconds the arena freezes on a crit. Battle speed scales it like everything else.
const HIT_STOP := 0.06
## A signature cast (Legendary Skill 2) runs this much longer, so its cut-in can land.
const SIGNATURE_STRETCH := 1.6
## Extra sound layer for each way a skill travels.
const TRAVEL_SOUNDS := {
	AttackEffect.Delivery.STORM: &"travel_storm",
	AttackEffect.Delivery.BARRAGE: &"travel_barrage",
	AttackEffect.Delivery.COLUMN: &"travel_column",
	AttackEffect.Delivery.EXECUTE: &"travel_execute",
}
## Seconds a cast sound swells before its projectile leaves.
const SOUND_WINDUP := 0.2

## The card whose turn it is, or null.
var active: TroopCard
var _screen: BattleScreen
var _arena: Control
var _overlay: Control
var _cards: Dictionary
var _shake_tween: Tween
var _hit_stop_timer: SceneTreeTimer
var _marker: GameIcon
var _marker_tween: Tween
var _last_cast_active := false
var _last_cast_element := &""
var _skill_shake_pending := false


func _init(screen: BattleScreen, arena: Control, overlay: Control, cards: Dictionary) -> void:
	_screen = screen
	_arena = arena
	_overlay = overlay
	_cards = cards


## Clears the arena and every running effect for a new battle.
func reset() -> void:
	cancel_hit_stop()
	if _shake_tween:
		_shake_tween.kill()
		_shake_tween = null
	_arena.position = Vector2.ZERO
	Screen.clear(_arena)
	Screen.clear(_overlay)
	active = null
	_last_cast_active = false
	_last_cast_element = &""
	_skill_shake_pending = false
	_marker = GameIcon.make(&"down", 22, Palette.GOLD)
	_marker.hide()
	_arena.add_child(_marker)


func begin_turn(card: TroopCard) -> void:
	_last_cast_active = false
	_skill_shake_pending = false
	set_active(card)


func set_active(card: TroopCard) -> void:
	if active:
		active.set_active(false)
	active = card
	if _marker_tween:
		_marker_tween.kill()
		_marker_tween = null
	if not is_instance_valid(_marker):
		return
	_marker.visible = card != null
	if card:
		card.set_active(true)
		_position_marker(card)


## Puts the marker back over the active card after the cards moved.
func refresh_marker() -> void:
	if is_instance_valid(active) and is_instance_valid(_marker) and _marker.visible:
		_position_marker(active)


## Plays a skill's banner and cast. Returns how long the cast takes.
func show_skill(event: BattleEvent, skill: SkillData) -> float:
	var unit := _screen.sim.units[event.actor]
	var card: TroopCard = _cards[event.actor]
	var basic := event.basic
	_last_cast_active = not basic
	_last_cast_element = unit.troop.element
	_skill_shake_pending = not basic
	_play_cast_sound(event, unit, skill)
	if not basic:
		if GameState.save.reduce_effects:
			ArenaLayout.callout(
				_arena, card, skill.display_name, Palette.element(unit.troop.element)
			)
		else:
			var cast := AttackEffect.cast_time(AttackEffect.delivery_for(skill))
			var signature := SignatureCutIn.is_signature(unit, skill)
			if signature:
				cast *= SIGNATURE_STRETCH
			_show_skill_banner(unit, skill.display_name, cast, signature)
	return animate_cast(event, basic)


func _play_cast_sound(event: BattleEvent, unit: BattleUnit, skill: SkillData) -> void:
	var on_ally := (
		not event.targets.is_empty() and _screen.sim.units[event.targets[0]].side == unit.side
	)
	if event.basic and not on_ally:
		Sfx.play(&"slash", 0.08)
		return
	var delivery := AttackEffect.delivery_for(skill)
	# Faster playback reaches the release sooner, so it skips part of the swell.
	var release := AttackEffect.cast_time(delivery) * AttackEffect.WINDUP_END / Engine.time_scale
	var skipped := maxf(0.0, SOUND_WINDUP - release)
	if on_ally:
		Sfx.play(&"cast_ward", 0.03, skipped)
		return
	if SignatureCutIn.is_signature(unit, skill):
		Sfx.play(&"signature")
	Sfx.play(StringName("cast_%s" % unit.troop.element), 0.03, skipped)
	if TRAVEL_SOUNDS.has(delivery):
		Sfx.play(TRAVEL_SOUNDS[delivery], 0.03, skipped)


func _play_impact() -> void:
	Sfx.play(StringName("impact_%s" % _last_cast_element), 0.03)


## Omen, affix and domain passives get a quick tag, the rest a full cast. Returns the wait.
func show_passive(event: BattleEvent) -> float:
	var passive := _screen.sim.units[event.actor].troop.passive
	_last_cast_active = false  # omen/affix hits must not reuse the last cast's recoil
	if (
		_screen.sim.omen
		and _screen.sim.omen.passive
		and event.skill_id == _screen.sim.omen.passive.id
	):
		# Omen passives can fire every turn, so they get a quick tag, not a cast.
		float_text(_cards[event.actor], _screen.sim.omen.display_name, Palette.OMEN, 16)
		return 0.12
	var affix := _screen.sim.units[event.actor].affix
	if affix and affix.passive and event.skill_id == affix.passive.id:
		float_text(_cards[event.actor], affix.display_name, Palette.ELITE, 16)
		return 0.12
	var dom := DomainFx.passive_domain(_screen.sim, event.skill_id)
	if dom:
		float_text(_cards[event.actor], dom.display_name, dom.color, 16)
		return 0.12
	_skill_shake_pending = false
	Sfx.play(&"passive", 0.03)
	ArenaLayout.callout(_arena, _cards[event.actor], passive.display_name, Palette.GOLD)
	show_passive_echo(event, passive.trigger)
	return animate_cast(event, false)


## Links a passive to whatever set it off, with a glyph for its trigger.
func show_passive_echo(event: BattleEvent, trigger: SkillData.Trigger) -> void:
	if not GameState.save.reduce_effects:
		var owner := _screen.sim.units[event.actor]
		var source := _screen.sim.units[event.target] if event.target >= 0 else owner
		var echo := PassiveEcho.make(trigger, owner.troop.element, _screen.slot_center(source))
		echo.destination = _screen.slot_center(owner)
		_arena.add_child(echo)


func animate_cast(event: BattleEvent, basic: bool) -> float:
	var active_skill := event.type == BattleEvent.Type.SKILL_USED and not basic
	var caster := _screen.sim.units[event.actor]
	var delivery := AttackEffect.Delivery.STRIKE
	var signature := false
	if active_skill:
		for skill: SkillData in [caster.troop.skill_1, caster.troop.skill_2]:
			if skill and skill.id == event.skill_id:
				delivery = AttackEffect.delivery_for(skill)
				signature = SignatureCutIn.is_signature(caster, skill)
	var duration := 0.24 if basic else 0.28
	if active_skill:
		duration = AttackEffect.cast_time(delivery)
		if signature and not GameState.save.reduce_effects:
			duration *= SIGNATURE_STRETCH
	if GameState.save.reduce_effects or event.targets.is_empty():
		return duration
	var card: TroopCard = _cards[event.actor]
	var home := _screen.slot_center(caster) - CARD_SIZE / 2
	var multi := event.targets.size() > 1
	for id in event.targets:
		var target := _screen.sim.units[id]
		var effect := AttackEffect.new()
		effect.active_skill = active_skill
		effect.show_cast_seal = active_skill and id == event.targets[0]
		effect.multi_target = multi
		effect.delivery = delivery
		effect.target_index = event.targets.find(id)
		effect.origin = home + CARD_SIZE / 2
		effect.destination = _screen.slot_center(target)
		if target.side == caster.side:
			effect.shape = AttackEffect.Shape.WARD
		elif basic:
			effect.shape = AttackEffect.Shape.SLASH
		else:
			effect.shape = AttackEffect.Shape.BOLT
		_arena.add_child(effect)
		effect.play(caster.troop.element, duration)
	var aim := home.direction_to(
		_screen.slot_center(_screen.sim.units[event.targets[0]]) - CARD_SIZE / 2
	)
	if aim == Vector2.ZERO:
		aim = Vector2.RIGHT if caster.side == BattleSim.ATTACKER else Vector2.LEFT
	if basic:
		card.play_lunge(aim, duration)
	else:
		var pulse_color := Palette.element(caster.troop.element) if active_skill else Palette.GOLD
		card.play_cast_surge(pulse_color, aim, duration, active_skill)
	return duration


## Returns the extra wait from hit-stop (crits only).
func show_damage(event: BattleEvent) -> float:
	var card: TroopCard = _cards[event.target]
	card.set_hp(maxi(0, card.hp - event.amount))
	var color := Color.WHITE
	if event.status == EffectData.Status.BURN:
		color = BURN_COLOR
	elif event.crit:
		color = CRIT_COLOR
	elif event.element_mult > 1.0:
		color = STRONG_COLOR
	elif event.element_mult < 1.0:
		color = WEAK_COLOR
	var hit_tint := Color.WHITE
	if event.status == EffectData.Status.BURN:
		hit_tint = BURN_COLOR
	elif event.crit:
		hit_tint = CRIT_COLOR
	elif _last_cast_active and _last_cast_element != &"":
		hit_tint = Palette.element(_last_cast_element)
	if event.status == EffectData.Status.BURN:
		card.play_hit_recoil(Vector2(0.0, 0.45), false, BURN_COLOR)
		card.aura.flare()
	else:
		var knock := _knock_direction(event.actor, event.target)
		card.play_hit_recoil(knock, event.crit or _last_cast_active, hit_tint)
	var text := str(event.amount) + ("!" if event.crit else "")
	float_text(card, text, color, 34 if event.crit else 26)
	if not event.crit:
		var spark_tint := (
			hit_tint.lightened(0.25)
			if _last_cast_active or event.status == EffectData.Status.BURN
			else Color.WHITE
		)
		burst(card, &"hit", spark_tint)
		if event.status == EffectData.Status.BURN:
			Sfx.play(&"burn", 0.06)
			return 0.0
		Sfx.play(&"hit", 0.06)
		if _skill_shake_pending:
			_skill_shake_pending = false
			_play_impact()
			shake(SHAKE_SKILL)
		return 0.0
	if _skill_shake_pending:
		_skill_shake_pending = false
		_play_impact()
	burst(card, &"crit")
	Sfx.play(&"crit", 0.03)
	shake(SHAKE_CRIT)
	return hit_stop()


func show_heal(event: BattleEvent) -> void:
	var healed: TroopCard = _cards[event.target]
	healed.set_hp(mini(healed.max_hp, healed.hp + event.amount))
	healed.play_support_glow(HEAL_COLOR)
	float_text(healed, "+%d" % event.amount, HEAL_COLOR, 24)
	burst(healed, &"heal")
	Sfx.play(&"heal", 0.02)


func float_text(card: TroopCard, text: String, color: Color, font_size: int) -> void:
	var label := Label.new()
	label.z_index = 10
	label.text = text
	var s: LabelSettings = Palette.text_settings(font_size, color, Palette.HEAVY_FONT).duplicate()
	s.outline_size = 7
	s.outline_color = Color(0.03, 0.02, 0.06, 0.95)
	s.shadow_size = 4
	s.shadow_color = Color(0, 0, 0, 0.5)
	label.label_settings = s
	_arena.add_child(label)
	var label_size := label.get_combined_minimum_size()
	label.pivot_offset = label_size / 2
	var jitter := randf_range(-14, 14)
	label.position = card.position + Vector2((CARD_SIZE.x - label_size.x) / 2 + jitter, 30)
	label.scale = Vector2(1.6, 1.6)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	tween.tween_property(label, "position:y", label.position.y - 56, 0.9).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.55)
	tween.chain().tween_callback(label.queue_free)


func burst(card: TroopCard, effect: StringName, tint := Color.WHITE) -> void:
	var particles: CPUParticles2D = VFX[effect].instantiate()
	particles.position = card.position + CARD_SIZE / 2
	particles.modulate = tint
	_arena.add_child(particles)
	particles.finished.connect(particles.queue_free)
	particles.emitting = true


func shake(strength: float) -> void:
	if GameState.save.reduce_effects:
		return
	if _shake_tween:
		_shake_tween.kill()
	_shake_tween = _arena.create_tween()
	for i in 4:
		var offset := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength
		_shake_tween.tween_property(_arena, "position", offset, 0.03)
	_shake_tween.tween_property(_arena, "position", Vector2.ZERO, 0.03)


## Freezes everything in the arena (tweens, particles, floating text) for HIT_STOP seconds.
## Returns how long playback should wait for it.
func hit_stop() -> float:
	if GameState.save.reduce_effects:
		return 0.0
	_arena.process_mode = Node.PROCESS_MODE_DISABLED
	_hit_stop_timer = _arena.get_tree().create_timer(HIT_STOP)
	_hit_stop_timer.timeout.connect(_end_hit_stop)
	return HIT_STOP


func cancel_hit_stop() -> void:
	if _hit_stop_timer:
		_hit_stop_timer.timeout.disconnect(_end_hit_stop)
		_end_hit_stop()


func _end_hit_stop() -> void:
	_hit_stop_timer = null
	_arena.process_mode = Node.PROCESS_MODE_INHERIT


func _show_skill_banner(
	unit: BattleUnit, skill_name: String, duration: float, signature := false
) -> void:
	Screen.clear(_overlay)
	var banner: Control = SignatureCutIn.new() if signature else SkillBanner.new()
	_overlay.add_child(banner)
	banner.play(unit.troop, skill_name, unit.side == BattleSim.ATTACKER, duration)


func _knock_direction(actor_id: int, target_id: int) -> Vector2:
	if actor_id >= 0 and actor_id < _screen.sim.units.size() and actor_id != target_id:
		var dir := _screen.slot_center(_screen.sim.units[actor_id]).direction_to(
			_screen.slot_center(_screen.sim.units[target_id])
		)
		if dir != Vector2.ZERO:
			return dir
	return (
		Vector2.RIGHT if _screen.sim.units[target_id].side == BattleSim.DEFENDER else Vector2.LEFT
	)


func _position_marker(card: TroopCard) -> void:
	if _marker_tween:
		_marker_tween.kill()
		_marker_tween = null
	var top := card.position + CARD_SIZE / 2 - Vector2(11, CARD_SIZE.y / 2 * card.base_scale + 40)
	_marker.position = top
	_marker.move_to_front()
	_marker_tween = _marker.create_tween().set_loops()
	_marker_tween.tween_property(_marker, "position:y", top.y + 6, 0.3)
	_marker_tween.tween_property(_marker, "position:y", top.y, 0.3)
