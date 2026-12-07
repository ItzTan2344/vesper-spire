class_name BattleScreen
extends Control
## Battle screen. Runs a BattleSim up front, then plays its event log back with animations.
## Playback speed uses Engine.time_scale, so every tween and timer speeds up together.

signal playback_finished

const AttackEffect := preload("res://scenes/battle/attack_effect.gd")
const SkillBanner := preload("res://scenes/battle/skill_banner.gd")
const CARD_SIZE := TroopCard.SIZE
const ALLY_GLOW := Color("4fa8ff")
const ENEMY_GLOW := Color("ff5a5a")
const BURN_COLOR := Color("ff7a3d")
const STRONG_COLOR := Color("ff9f43")
const WEAK_COLOR := Color("aab7b8")
const CRIT_COLOR := Color("f4d03f")
const HEAL_COLOR := Color("58d68d")
const STATUS_COLOR := Color("af7ac5")
const STAGES := "res://scenes/stages/stages.tscn"
const SPIRE := "res://scenes/spire/spire.tscn"
const DUEL := "res://scenes/duel/duel.tscn"
const BATTLE := "res://scenes/battle/battle.tscn"
const TROOPS := "res://scenes/troops/troops.tscn"
const TEAM := "res://scenes/team/team.tscn"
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

## Teams by slot: Front, Middle A, Middle B, Back.
@export var attackers: Array[TroopData] = []
@export var defenders: Array[TroopData] = []
## 0 = a new random seed every battle.
@export var battle_seed := 0

var sim: BattleSim
## Set when the battle comes from the Stages screen. Rewards are applied when it ends.
var stage: StageData

var _cards := {}
var _active: TroopCard
var _playback_id := 0
var _shake_tween: Tween
var _hit_stop_timer: SceneTreeTimer
var _marker: GameIcon
var _marker_tween: Tween
var _floor: Control
var _fx_overlay: Control
## The knockout that ends the battle, played as a finishing blow (null if none).
var _finisher: BattleEvent
var _last_cast_active := false
var _last_cast_element := &""
var _skill_shake_pending := false
var _turn_bar: HBoxContainer
var _turn_chips := {}
var _active_turn_id := -1
var _acted_units := {}
var _dead_units := {}
var _playback_cooldowns := {}
var _omen_banner: PanelContainer
var _ally_synergy_label: Label
var _enemy_synergy_label: Label
var _next_stage_button: Button
var _retry_button: Button
var _troops_button: Button
var _team_button: Button
var _log_panel: CombatLogPanel
## Events of the current battle that playback has reached. Skip shows the rest at once.
var _shown_events := 0
var _skip_button: Button

@onready var _arena: Control = %Arena
@onready var _round_label: Label = %RoundLabel
@onready var _speed_buttons: Array[Button] = [%Speed1, %Speed2, %Speed3]
@onready var _pause_button: Button = %PauseButton
@onready var _retreat_button: Button = %RetreatButton
@onready var _results: Control = %Results
@onready var _result_title: Label = %ResultTitle
@onready var _result_detail: Label = %ResultDetail
@onready var _again_button: Button = %AgainButton
@onready var _reward_row: HBoxContainer = %RewardRow
@onready var _rewards_card: PanelContainer = %RewardsCard
@onready var _reward_extras: VBoxContainer = %RewardExtras
@onready var _result_actions: HBoxContainer = %ResultActions
@onready var _result_panel: PanelContainer = %Panel
@onready var _stage_label: Label = %StageLabel
@onready var _report_rows: VBoxContainer = %ReportRows


func _init() -> void:
	# Added before the scene's own children, so the backdrop sits behind all of them.
	add_child(Screen.backdrop(Color("4a3a8c"), 1.0))


func _ready() -> void:
	for i in _speed_buttons.size():
		_speed_buttons[i].pressed.connect(set_speed.bind(PlayerSave.BATTLE_SPEEDS[i]))
	_pause_button.toggled.connect(
		func(paused: bool) -> void: _pause_button.text = "Resume" if paused else "Pause"
	)
	_retreat_button.pressed.connect(retreat)
	_again_button.pressed.connect(_on_again)
	set_speed(PlayerSave.BATTLE_SPEEDS[0])
	_style_hud()
	_build_results_layout()
	_fx_overlay = Control.new()
	_fx_overlay.name = "FxOverlay"
	_fx_overlay.z_index = 20
	_fx_overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_fx_overlay.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fx_overlay)
	move_child(_fx_overlay, _arena.get_index() + 1)
	_turn_bar = HBoxContainer.new()
	_turn_bar.name = "TurnBar"
	_turn_bar.add_theme_constant_override("separation", 5)
	_turn_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_turn_bar.set_anchors_and_offsets_preset(PRESET_CENTER_TOP, PRESET_MODE_MINSIZE)
	_turn_bar.grow_horizontal = GROW_DIRECTION_BOTH
	_turn_bar.position.y = 66
	add_child(_turn_bar)
	move_child(_turn_bar, _results.get_index())
	_build_readability_hud()
	_build_log()
	resized.connect(_on_resized)
	if GameState.pending_stage:
		stage = GameState.pending_stage
		GameState.pending_stage = null
		attackers = StageFlow.player_team(GameState.save, GameState.catalog)
		defenders = StageFlow.enemy_team(stage, GameState.catalog.balance)
		_again_button.text = "Continue"
		set_speed(GameState.save.battle_speed)
		_stage_label.text = stage.display_name
		if stage.omen:
			_stage_label.text += "   ·   Omen: %s" % stage.omen.display_name
			_stage_label.tooltip_text = SkillText.omen(stage.omen)
			_stage_label.mouse_filter = MOUSE_FILTER_PASS
		var chapter := GameState.catalog.chapter_of(stage)
		if chapter:
			apply_arena(chapter)
		if stage.is_boss:
			get_child(0).material.set_shader_parameter("glow_color", Color("8c2f3a"))
	start()


## Paints the backdrop with a chapter's sky, floor and skyline.
func apply_arena(chapter: ChapterData) -> void:
	var mat: ShaderMaterial = get_child(0).material
	mat.set_shader_parameter("top_color", chapter.arena_top)
	mat.set_shader_parameter("bottom_color", chapter.arena_bottom)
	mat.set_shader_parameter("glow_color", chapter.arena_glow)
	mat.set_shader_parameter("floor_color", chapter.arena_floor)
	mat.set_shader_parameter("ridge_color", chapter.arena_ridge)
	mat.set_shader_parameter("ridge_height", chapter.arena_ridge_height)
	mat.set_shader_parameter("ridge_sharpness", chapter.arena_ridge_sharpness)
	mat.set_shader_parameter("ridge_scale", chapter.arena_ridge_scale)


func _exit_tree() -> void:
	_playback_id += 1
	Engine.time_scale = 1.0


func set_speed(value: float) -> void:
	Engine.time_scale = value
	for i in _speed_buttons.size():
		_speed_buttons[i].set_pressed_no_signal(is_equal_approx(PlayerSave.BATTLE_SPEEDS[i], value))


func start() -> void:
	_playback_id += 1
	var playback_id := _playback_id
	if _hit_stop_timer:
		_hit_stop_timer.timeout.disconnect(_end_hit_stop)
		_end_hit_stop()
	if _shake_tween:
		_shake_tween.kill()
		_shake_tween = null
	_arena.position = Vector2.ZERO
	Screen.clear(_arena)
	if _fx_overlay:
		Screen.clear(_fx_overlay)
	_cards.clear()
	_turn_chips.clear()
	_active_turn_id = -1
	_acted_units.clear()
	_dead_units.clear()
	_playback_cooldowns.clear()
	_active = null
	_last_cast_active = false
	_last_cast_element = &""
	_skill_shake_pending = false
	_results.hide()
	_log_panel.clear()
	_shown_events = 0
	_pause_button.button_pressed = false
	_pause_button.disabled = false
	_skip_button.disabled = false
	Screen.clear(_reward_row)
	_retreat_button.disabled = false
	_floor = ArenaLayout.make_floor(self, ALLY_GLOW, ENEMY_GLOW)
	_arena.add_child(_floor)
	_marker = GameIcon.make(&"down", 22, Palette.GOLD)
	_marker.hide()

	sim = BattleSim.new(
		attackers,
		defenders,
		battle_seed if battle_seed else randi(),
		null,
		stage.omen if stage else null,
		stage.affixes if stage else ([] as Array[AffixData]),
		stage.boons if stage else ([] as Array[FamilyBonus])
	)
	sim.tactic = GameState.save.tactic
	var events := sim.run()
	_finisher = FinishingBlow.final_death(sim.units, events)
	_round_label.text = "Round 0 / %d" % sim.balance.round_cap
	Screen.clear(_turn_bar)
	for unit in sim.units:
		var card := TroopCard.new()
		_arena.add_child(card)
		card.setup(unit)
		if unit.affix:
			card.set_elite(unit.affix)
		card.position = _slot_center(unit) - CARD_SIZE / 2
		card.home_position = card.position
		_cards[unit.id] = card
		_playback_cooldowns[unit.id] = [0, 0]
	_refresh_readability_hud()
	_arena.add_child(_marker)

	for event in events:
		while playback_id == _playback_id and _pause_button.button_pressed:
			await get_tree().process_frame
		if playback_id != _playback_id:
			return
		var wait := _show(event)
		if wait > 0.0:
			await get_tree().create_timer(wait).timeout


## Jumps to the end: stops playback, logs the remaining events, shows every card's final
## state and the results. The outcome is the one the sim already decided.
func skip() -> void:
	if _results.visible or sim == null:
		return
	_playback_id += 1
	if _hit_stop_timer:
		_hit_stop_timer.timeout.disconnect(_end_hit_stop)
		_end_hit_stop()
	for event in sim.events.slice(_shown_events):
		_log_panel.add(sim, event)
	_shown_events = sim.events.size()
	_round_label.text = "Round %d / %d" % [sim.round_num, sim.balance.round_cap]
	for unit in sim.units:
		var card: TroopCard = _cards[unit.id]
		card.set_hp(unit.hp)
		card.clear_statuses()
		if not unit.is_alive() and not _dead_units.has(unit.id):
			_dead_units[unit.id] = true
			card.die()
			_style_turn_chip(unit.id)
	_show_result(sim.winner)


func retreat() -> void:
	if _results.visible:
		return
	_playback_id += 1
	_finish(false, "Retreated", "Retreating counts as a loss.")


func _slot_center(unit: BattleUnit) -> Vector2:
	return ArenaLayout.slot_center(size, unit.side, unit.slot)


func _on_resized() -> void:
	if sim != null:
		for unit in sim.units:
			var card: TroopCard = _cards.get(unit.id)
			if not card:
				continue
			var new_home := _slot_center(unit) - CARD_SIZE / 2
			var delta := new_home - card.home_position
			card.home_position = new_home
			card.position += delta
	if is_instance_valid(_active) and is_instance_valid(_marker) and _marker.visible:
		_position_marker(_active)
	if is_instance_valid(_floor):
		_floor.queue_redraw()


## Applies one event's visuals and returns how long to wait before the next event.
func _show(event: BattleEvent) -> float:
	_shown_events += 1
	_log_panel.add(sim, event)
	var wait := 0.0
	match event.type:
		BattleEvent.Type.ROUND_START:
			_round_label.text = "Round %d / %d" % [event.round_num, sim.balance.round_cap]
			_refresh_turn_bar(event.round_num)
			_round_callout(event.round_num)
			wait = 0.4
		BattleEvent.Type.TURN_START:
			_last_cast_active = false
			_skill_shake_pending = false
			_set_active(_cards[event.actor])
			_set_turn_bar_active(event.actor)
			wait = 0.15
		BattleEvent.Type.SKILL_USED:
			wait = _show_skill(event)
		BattleEvent.Type.DAMAGE:
			wait = 0.12 + _show_damage(event)
		BattleEvent.Type.HEAL:
			var healed: TroopCard = _cards[event.target]
			healed.set_hp(mini(healed.max_hp, healed.hp + event.amount))
			healed.play_support_glow(HEAL_COLOR)
			_float_text(healed, "+%d" % event.amount, HEAL_COLOR, 24)
			_burst(healed, &"heal")
			Sfx.play(&"heal", 0.05)
			wait = 0.12
		BattleEvent.Type.DODGE:
			_cards[event.target].play_dodge_step()
			_float_text(_cards[event.target], "Miss", WEAK_COLOR, 22)
			Sfx.play(&"miss", 0.1)
			wait = 0.12
		BattleEvent.Type.STATUS_APPLIED:
			var status_name := SkillText.status_name(event.status)
			_float_text(_cards[event.target], status_name, STATUS_COLOR, 20)
			_cards[event.target].add_status(event.status)
			if EffectData.status_sign(event.status) > 0:
				_cards[event.target].play_support_glow(Palette.GOOD)
			Sfx.play(&"status", 0.05)
			wait = 0.12
		BattleEvent.Type.STATUS_RESISTED:
			_float_text(_cards[event.target], "Resist", WEAK_COLOR, 20)
			Sfx.play(&"resist")
			wait = 0.12
		BattleEvent.Type.STATUS_EXPIRED:
			_cards[event.target].remove_status(event.status)
		BattleEvent.Type.TURN_SKIPPED:
			_float_text(_cards[event.actor], "Stunned", STATUS_COLOR, 20)
			wait = 0.3
		BattleEvent.Type.PASSIVE_TRIGGERED:
			var passive := sim.units[event.actor].troop.passive
			_last_cast_active = false  # omen/affix hits must not reuse the last cast's recoil
			_last_cast_element = &""
			if sim.omen and sim.omen.passive and event.skill_id == sim.omen.passive.id:
				# Omen passives can fire every turn, so they get a quick tag, not a cast.
				_float_text(_cards[event.actor], sim.omen.display_name, Palette.OMEN, 16)
				return 0.12
			var affix := sim.units[event.actor].affix
			if affix and affix.passive and event.skill_id == affix.passive.id:
				_float_text(_cards[event.actor], affix.display_name, Palette.ELITE, 16)
				return 0.12
			_last_cast_element = sim.units[event.actor].troop.element
			_skill_shake_pending = false
			_callout(_cards[event.actor], passive.display_name, Palette.GOLD)
			_show_passive_echo(event, passive.trigger)
			wait = _animate_cast(event, false)
		BattleEvent.Type.DEATH:
			_cards[event.target].die()
			_dead_units[event.target] = true
			_style_turn_chip(event.target)
			_burst(_cards[event.target], &"burst")
			Sfx.play(&"death", 0.05)
			_shake(SHAKE_DEATH)
			wait = 0.3
			if event == _finisher:
				wait = FinishingBlow.new().play(_fx_overlay, _cards[event.target], sim.winner)
		BattleEvent.Type.BATTLE_END:
			_show_result(event.winner)
	return wait


func _show_skill(event: BattleEvent) -> float:
	var unit := sim.units[event.actor]
	var card: TroopCard = _cards[event.actor]
	var basic := event.basic
	var skill := unit.troop.basic
	var cast_idx := -1
	var active_skills: Array[SkillData] = [unit.troop.skill_1, unit.troop.skill_2]
	for i in active_skills.size():
		var candidate := active_skills[i]
		if not basic and candidate and candidate.id == event.skill_id:
			skill = candidate
			cast_idx = i
	if _playback_cooldowns.has(unit.id):
		var cds: Array = _playback_cooldowns[unit.id]
		if cast_idx >= 0 and skill.cooldown > 0:
			cds[cast_idx] = maxi(1, skill.cooldown - unit.cooldown_reduction)
		for i in cds.size():
			cds[i] = maxi(0, cds[i] - 1)
		card.set_cooldowns(cds[0], cds[1])
	_last_cast_active = not basic
	_last_cast_element = unit.troop.element
	_skill_shake_pending = not basic
	if not basic:
		Sfx.play(&"skill", 0.05)
		if GameState.save.reduce_effects:
			_callout(card, skill.display_name, Palette.element(unit.troop.element))
		else:
			var cast := AttackEffect.cast_time(AttackEffect.delivery_for(skill))
			var signature := SignatureCutIn.is_signature(unit, skill)
			if signature:
				cast *= SIGNATURE_STRETCH
			_show_skill_banner(unit, skill.display_name, cast, signature)
	return _animate_cast(event, basic)


## Links a passive to whatever set it off, with a glyph for its trigger.
func _show_passive_echo(event: BattleEvent, trigger: SkillData.Trigger) -> void:
	if not GameState.save.reduce_effects:
		var owner := sim.units[event.actor]
		var source := sim.units[event.target] if event.target >= 0 else owner
		var echo := PassiveEcho.make(trigger, owner.troop.element, _slot_center(source))
		echo.destination = _slot_center(owner)
		_arena.add_child(echo)


func _show_skill_banner(
	unit: BattleUnit, skill_name: String, duration: float, signature := false
) -> void:
	if not _fx_overlay:
		return
	Screen.clear(_fx_overlay)
	var banner: Control = SignatureCutIn.new() if signature else SkillBanner.new()
	_fx_overlay.add_child(banner)
	banner.play(unit.troop, skill_name, unit.side == BattleSim.ATTACKER, duration)


func _animate_cast(event: BattleEvent, basic: bool) -> float:
	var active_skill := event.type == BattleEvent.Type.SKILL_USED and not basic
	var caster := sim.units[event.actor]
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
	var home := _slot_center(caster) - CARD_SIZE / 2
	var multi := event.targets.size() > 1
	for id in event.targets:
		var target := sim.units[id]
		var effect := AttackEffect.new()
		effect.active_skill = active_skill
		effect.show_cast_seal = active_skill and id == event.targets[0]
		effect.multi_target = multi
		effect.delivery = delivery
		effect.target_index = event.targets.find(id)
		effect.origin = home + CARD_SIZE / 2
		effect.destination = _slot_center(target)
		if target.side == caster.side:
			effect.shape = AttackEffect.Shape.WARD
		elif basic:
			effect.shape = AttackEffect.Shape.SLASH
		else:
			effect.shape = AttackEffect.Shape.BOLT
		_arena.add_child(effect)
		effect.play(caster.troop.element, duration)
	var aim := home.direction_to(_slot_center(sim.units[event.targets[0]]) - CARD_SIZE / 2)
	if aim == Vector2.ZERO:
		aim = Vector2.RIGHT if caster.side == BattleSim.ATTACKER else Vector2.LEFT
	if basic:
		card.play_lunge(aim, duration)
	else:
		var pulse_color := Palette.element(caster.troop.element) if active_skill else Palette.GOLD
		card.play_cast_surge(pulse_color, aim, duration, active_skill)
	return duration


## Returns the extra wait from hit-stop (crits only).
func _show_damage(event: BattleEvent) -> float:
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
	else:
		var knock := _knock_direction(event.actor, event.target)
		card.play_hit_recoil(knock, event.crit or _last_cast_active, hit_tint)
	var text := str(event.amount) + ("!" if event.crit else "")
	_float_text(card, text, color, 34 if event.crit else 26)
	if not event.crit:
		var spark_tint := (
			hit_tint.lightened(0.25)
			if _last_cast_active or event.status == EffectData.Status.BURN
			else Color.WHITE
		)
		_burst(card, &"hit", spark_tint)
		Sfx.play(&"hit", 0.1)
		if _skill_shake_pending and event.status != EffectData.Status.BURN:
			_skill_shake_pending = false
			_shake(SHAKE_SKILL)
		return 0.0
	_skill_shake_pending = false
	_burst(card, &"crit")
	Sfx.play(&"crit", 0.05)
	_shake(SHAKE_CRIT)
	return _hit_stop()


func _knock_direction(actor_id: int, target_id: int) -> Vector2:
	if actor_id >= 0 and actor_id < sim.units.size() and actor_id != target_id:
		var dir := _slot_center(sim.units[actor_id]).direction_to(
			_slot_center(sim.units[target_id])
		)
		if dir != Vector2.ZERO:
			return dir
	return Vector2.RIGHT if sim.units[target_id].side == BattleSim.DEFENDER else Vector2.LEFT


func _show_result(winner: int) -> void:
	var stats := BattleStats.new(sim.units, sim.events)
	var mvp := BattleReport.mvp_text(sim.units, stats)
	Screen.clear(_report_rows)
	BattleReport.fill(_report_rows, sim.units, stats, BattleSim.ATTACKER)
	if stage and stage.trial_week:
		var detail := BattleReport.trial_text(GameState.save, Trial.score(sim.units, sim.events))
		_finish(
			true, "Colossus Felled!" if winner == BattleSim.ATTACKER else "Trial Over", detail + mvp
		)
		return
	if winner == BattleSim.ATTACKER:
		_finish(true, "Victory!", "Won in round %d.%s" % [sim.round_num, mvp])
		return
	var survivors := sim.units.filter(
		func(u: BattleUnit) -> bool: return u.side == BattleSim.ATTACKER and u.is_alive()
	)
	var detail := "Round limit reached." if survivors else "Your team was wiped out."
	# Rounded up, so a nearly beaten enemy team never reads as 0%.
	var enemy_hp := ceili(BattleStats.hp_left(sim.units, BattleSim.DEFENDER) * 100.0)
	detail += "\nEnemies had %d%% HP left." % enemy_hp
	_finish(false, "Defeat", detail + mvp)


func _on_again() -> void:
	if stage:
		GameState.change_screen(
			(
				DUEL
				if stage.duel_slot
				else (SPIRE if stage.spire_floor or stage.trial_week else STAGES)
			)
		)
	else:
		start()


func _next_unlocked_stage() -> StageData:
	return StageFlow.next_stage(GameState.save, stage, GameState.catalog) if stage else null


func _on_next_stage() -> void:
	var next := _next_unlocked_stage()
	if next:
		GameState.pending_stage = next
		GameState.change_screen(BATTLE)


func _on_retry() -> void:
	if stage:
		attackers = StageFlow.player_team(GameState.save, GameState.catalog)
		defenders = StageFlow.enemy_team(stage, GameState.catalog.balance)
	start()


## The Log buttons toggle a panel on the right that fills during playback. It sits above
## the results overlay, so it can be read after the battle too.
func _build_log() -> void:
	var log_button := Screen.button("Log", toggle_log)
	log_button.custom_minimum_size.x = 70
	$TopBar.add_child(log_button)
	$TopBar.move_child(log_button, _retreat_button.get_index())
	_skip_button = Screen.button("Skip", skip)
	_skip_button.custom_minimum_size.x = 70
	_skip_button.tooltip_text = "Jump to the result. The outcome doesn't change."
	$TopBar.add_child(_skip_button)
	$TopBar.move_child(_skip_button, _retreat_button.get_index())
	_result_btn(_result_actions, "Log", toggle_log, 80).show()
	_log_panel = CombatLogPanel.new()
	_log_panel.z_index = _fx_overlay.z_index + 1
	_log_panel.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	_log_panel.offset_left = -400
	_log_panel.offset_right = -16
	_log_panel.offset_top = 70
	_log_panel.offset_bottom = -16
	_log_panel.hide()
	add_child(_log_panel)


func toggle_log() -> void:
	_log_panel.visible = not _log_panel.visible


func _build_results_layout() -> void:
	(%ReportHeading as Label).label_settings = Palette.title_settings(20, Palette.GOLD)
	(%RewardsHeading as Label).label_settings = Palette.title_settings(20, Palette.GOLD)
	_rewards_card.add_theme_stylebox_override(
		"panel", Palette.panel_style(Color(Palette.PANEL, 0.92), Palette.LINE, 12, Palette.GOLD)
	)
	_next_stage_button = _result_btn(_result_actions, "Next Stage", _on_next_stage, 150, true)
	_retry_button = _result_btn(_result_actions, "Retry", _on_retry, 116)
	_result_actions.move_child(_again_button, _result_actions.get_child_count() - 1)
	_troops_button = _result_btn(
		_result_actions, "Troops", GameState.change_screen.bind(TROOPS), 110
	)
	_team_button = _result_btn(_result_actions, "Team", GameState.change_screen.bind(TEAM), 104)


func _result_btn(
	parent: HBoxContainer, text: String, cb: Callable, width: int, accent := false
) -> Button:
	var btn := Screen.accent_button(text, cb) if accent else Screen.button(text, cb)
	btn.custom_minimum_size = Vector2(width, 48)
	btn.hide()
	parent.add_child(btn)
	return btn


func _finish(won: bool, title: String, detail: String) -> void:
	Screen.clear(_reward_row)
	if _reward_extras:
		Screen.clear(_reward_extras)
	var show_rewards := false
	if stage:
		var gained := StageFlow.resolve_fight(
			GameState.save, stage, won, GameState.catalog, GameState.rng
		)
		GameState.commit()
		if won and not stage.trial_week:
			BattleRewards.fill(_reward_row, _reward_extras, gained)
			show_rewards = true
	if _rewards_card:
		_rewards_card.visible = show_rewards
	_result_panel.custom_minimum_size.x = 760 if show_rewards else 560
	var next_stage := _next_unlocked_stage() if (stage and won) else null
	if _next_stage_button:
		_next_stage_button.visible = next_stage != null
		if next_stage:
			_next_stage_button.tooltip_text = next_stage.display_name
			_next_stage_button.text = "Next Floor" if stage.spire_floor else "Next Stage"
	if _retry_button:
		_retry_button.visible = stage != null and stage.can_retry(won)
		_retry_button.theme_type_variation = &"AccentButton" if (stage and not won) else &""
	if _troops_button:
		_troops_button.visible = stage != null
	if _team_button:
		_team_button.visible = stage != null
	if stage:
		_again_button.theme_type_variation = (
			&"AccentButton" if (won and next_stage == null) else &""
		)
	else:
		_again_button.theme_type_variation = &"AccentButton"
	Sfx.play(&"victory" if won else &"defeat")
	if _fx_overlay:
		Screen.clear(_fx_overlay)
	_set_active(null)
	_retreat_button.disabled = true
	_pause_button.button_pressed = false
	_pause_button.disabled = true
	_skip_button.disabled = true
	(%ResultBanner as ResultBanner).show_result(title, won)
	var tint := Palette.GOLD if won else Color("e8a0a0")
	_result_title.label_settings = Palette.title_settings(64, tint)
	_result_panel.add_theme_stylebox_override(
		"panel", Palette.panel_style(Color(Palette.PANEL, 0.97), Palette.LINE, 16, tint)
	)
	_result_detail.text = detail
	_results.show()
	_results.modulate.a = 0.0
	_result_panel.pivot_offset = _result_panel.size / 2
	_result_panel.scale = Vector2(0.85, 0.85)
	var tween := _results.create_tween().set_parallel()
	tween.tween_property(_results, "modulate:a", 1.0, 0.25)
	(
		tween
		. tween_property(_result_panel, "scale", Vector2.ONE, 0.35)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	playback_finished.emit()


func _refresh_turn_bar(round_num: int) -> void:
	Screen.clear(_turn_bar)
	_turn_chips.clear()
	_active_turn_id = -1
	_acted_units.clear()
	_turn_bar.add_child(Screen.label("Round %d:" % round_num, 18, Palette.TEXT))
	for event in sim.events:
		if event.round_num == round_num and event.type == BattleEvent.Type.TURN_START:
			var unit := sim.units[event.actor]
			var chip := _turn_chip(unit)
			_turn_bar.add_child(chip)
			_turn_chips[unit.id] = chip
			_style_turn_chip(unit.id)


func _turn_chip(unit: BattleUnit) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.name = "Turn%d" % unit.id
	chip.custom_minimum_size = Vector2(50, 44)
	chip.pivot_offset = Vector2(25, 22)
	chip.mouse_filter = MOUSE_FILTER_PASS
	chip.tooltip_text = "%s (SPD %d)" % [unit.troop.display_name, roundi(unit.get_spd(false))]
	var box := Screen.portrait(unit.troop)
	chip.add_child(box)
	var elem := GameIcon.make(unit.troop.element, 14)
	elem.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	elem.position = Vector2(-16, -16)
	elem.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(elem)
	return chip


func _set_turn_bar_active(unit_id: int) -> void:
	var prev := _active_turn_id
	_active_turn_id = unit_id
	if prev != -1 and prev != unit_id:
		_acted_units[prev] = true
		_style_turn_chip(prev)
	_style_turn_chip(unit_id)


func _style_turn_chip(unit_id: int) -> void:
	var chip: PanelContainer = _turn_chips.get(unit_id)
	if not is_instance_valid(chip):
		return
	var unit := sim.units[unit_id]
	var is_active := unit_id == _active_turn_id
	var border := (
		Palette.GOLD
		if is_active
		else (ALLY_GLOW if unit.side == BattleSim.ATTACKER else ENEMY_GLOW)
	)
	var style := Palette.panel_style(Color(Palette.PANEL, 0.95), border, 8)
	style.set_border_width_all(3 if is_active else 2)
	style.set_content_margin_all(2)
	chip.add_theme_stylebox_override("panel", style)
	if _dead_units.has(unit_id):
		chip.modulate = Color(0.42, 0.36, 0.44, 0.35)
		chip.scale = Vector2(0.92, 0.92)
	elif is_active:
		chip.modulate = Color.WHITE
		chip.scale = Vector2(1.12, 1.12)
	elif _acted_units.has(unit_id):
		chip.modulate = Color(0.58, 0.58, 0.65, 0.45)
		chip.scale = Vector2(0.95, 0.95)
	else:
		chip.modulate = Color.WHITE
		chip.scale = Vector2.ONE


func _build_readability_hud() -> void:
	_omen_banner = PanelContainer.new()
	_omen_banner.name = "OmenBanner"
	_omen_banner.mouse_filter = MOUSE_FILTER_IGNORE
	_omen_banner.set_anchors_and_offsets_preset(PRESET_CENTER_TOP, PRESET_MODE_MINSIZE)
	_omen_banner.grow_horizontal = GROW_DIRECTION_BOTH
	_omen_banner.position.y = 114
	var omen_style := Palette.panel_style(Color(Palette.PANEL, 0.88), Palette.OMEN, 10)
	omen_style.set_border_width_all(1)
	omen_style.set_content_margin_all(4)
	omen_style.content_margin_left = 12
	omen_style.content_margin_right = 12
	_omen_banner.add_theme_stylebox_override("panel", omen_style)
	var omen_lbl := Screen.label("", 14, Palette.TEXT)
	omen_lbl.name = "OmenText"
	_omen_banner.add_child(omen_lbl)
	_omen_banner.hide()
	add_child(_omen_banner)
	move_child(_omen_banner, _results.get_index())
	_ally_synergy_label = ArenaLayout.make_synergy_label(
		"AllySynergyLabel", false, ALLY_GLOW.lightened(0.4), HORIZONTAL_ALIGNMENT_LEFT
	)
	add_child(_ally_synergy_label)
	move_child(_ally_synergy_label, _results.get_index())
	_enemy_synergy_label = ArenaLayout.make_synergy_label(
		"EnemySynergyLabel", true, ENEMY_GLOW.lightened(0.4), HORIZONTAL_ALIGNMENT_RIGHT
	)
	add_child(_enemy_synergy_label)
	move_child(_enemy_synergy_label, _results.get_index())


func _refresh_readability_hud() -> void:
	if _omen_banner:
		var active_omen := sim.omen if sim else null
		_omen_banner.visible = active_omen != null
		if active_omen:
			var omen_lbl: Label = _omen_banner.get_node("OmenText")
			omen_lbl.text = (
				"Omen · %s: %s" % [active_omen.display_name, SkillText.omen(active_omen)]
			)
	if _ally_synergy_label:
		_ally_synergy_label.text = _synergy_summary(BattleSim.ATTACKER)
	if _enemy_synergy_label:
		_enemy_synergy_label.text = _synergy_summary(BattleSim.DEFENDER)


func _synergy_summary(side: int) -> String:
	if not sim:
		return ""
	var parts := PackedStringArray()
	for family in sim.balance.families:
		var count := 0
		for unit in sim.units:
			if unit.side == side and unit.troop.family == family.id:
				count += 1
		var active := family.active_bonuses(count)
		if active.is_empty():
			continue
		var bonus_texts := PackedStringArray()
		for b in active:
			bonus_texts.append(SkillText.family_bonus(b))
		parts.append("%s (%d): %s" % [family.display_name, count, ", ".join(bonus_texts)])
	return "  ·  ".join(parts)


func _set_active(card: TroopCard) -> void:
	if _active:
		_active.set_active(false)
	_active = card
	if _marker_tween:
		_marker_tween.kill()
		_marker_tween = null
	if not is_instance_valid(_marker):
		return
	_marker.visible = card != null
	if card:
		card.set_active(true)
		_position_marker(card)


func _position_marker(card: TroopCard) -> void:
	if _marker_tween:
		_marker_tween.kill()
		_marker_tween = null
	var top := card.position + Vector2(CARD_SIZE.x / 2 - 11, -40)
	_marker.position = top
	_marker.move_to_front()
	_marker_tween = _marker.create_tween().set_loops()
	_marker_tween.tween_property(_marker, "position:y", top.y + 6, 0.3)
	_marker_tween.tween_property(_marker, "position:y", top.y, 0.3)


func _float_text(card: TroopCard, text: String, color: Color, font_size: int) -> void:
	var label := Label.new()
	label.z_index = 10
	label.text = text
	var settings := Palette.text_settings(font_size, color, Palette.HEAVY_FONT)
	settings.outline_size = 7
	settings.outline_color = Color(0.03, 0.02, 0.06, 0.95)
	settings.shadow_size = 4
	settings.shadow_color = Color(0, 0, 0, 0.5)
	label.label_settings = settings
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


## A pill with a skill or passive name above the card.
func _callout(card: TroopCard, text: String, accent: Color) -> void:
	var style := Palette.panel_style(Color(0.04, 0.04, 0.09, 0.92), accent, 14)
	style.set_border_width_all(2)
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", style)
	pill.mouse_filter = MOUSE_FILTER_IGNORE
	var text_label := Label.new()
	text_label.text = text
	text_label.label_settings = Palette.text_settings(17, Palette.TEXT, Palette.HEAVY_FONT)
	pill.add_child(text_label)
	_arena.add_child(pill)
	var pill_size := pill.get_combined_minimum_size()
	pill.size = pill_size
	pill.pivot_offset = pill_size / 2
	pill.position = card.position + Vector2((CARD_SIZE.x - pill_size.x) / 2, -pill_size.y - 6)
	pill.scale = Vector2(0.6, 0.6)
	pill.modulate.a = 0.0
	var tween := pill.create_tween().set_parallel()
	tween.tween_property(pill, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK)
	tween.tween_property(pill, "modulate:a", 1.0, 0.1)
	tween.chain().tween_interval(0.55)
	tween.chain().tween_property(pill, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(pill.queue_free)


## A big "ROUND N" that swells and fades in the middle of the arena.
func _round_callout(round_num: int) -> void:
	var label := Label.new()
	label.text = "ROUND %d" % round_num
	label.label_settings = Palette.title_settings(54, Color(Palette.GOLD, 0.9))
	label.mouse_filter = MOUSE_FILTER_IGNORE
	_arena.add_child(label)
	var label_size := label.get_combined_minimum_size()
	label.size = label_size
	label.pivot_offset = label_size / 2
	label.position = Vector2((size.x - label_size.x) / 2, 84)
	label.modulate.a = 0.0
	label.scale = Vector2(0.8, 0.8)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "modulate:a", 1.0, 0.12)
	tween.tween_property(label, "scale", Vector2.ONE, 0.4).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(label, "modulate:a", 0.0, 0.25)
	tween.chain().tween_callback(label.queue_free)


func _style_hud() -> void:
	_round_label.label_settings = Palette.title_settings(24, Palette.TEXT)
	_stage_label.label_settings = Palette.title_settings(28)
	var ally_label: Label = %YourTeamLabel
	ally_label.label_settings = Palette.text_settings(
		16, ALLY_GLOW.lightened(0.3), Palette.HEAVY_FONT
	)
	var enemy_label: Label = %EnemyLabel
	enemy_label.label_settings = Palette.text_settings(
		16, ENEMY_GLOW.lightened(0.3), Palette.HEAVY_FONT
	)
	_result_detail.add_theme_font_size_override("font_size", 19)


func _burst(card: TroopCard, effect: StringName, tint := Color.WHITE) -> void:
	var particles: CPUParticles2D = VFX[effect].instantiate()
	particles.position = card.position + CARD_SIZE / 2
	particles.modulate = tint
	_arena.add_child(particles)
	particles.finished.connect(particles.queue_free)
	particles.emitting = true


func _shake(strength: float) -> void:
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
func _hit_stop() -> float:
	if GameState.save.reduce_effects:
		return 0.0
	_arena.process_mode = PROCESS_MODE_DISABLED
	_hit_stop_timer = get_tree().create_timer(HIT_STOP)
	_hit_stop_timer.timeout.connect(_end_hit_stop)
	return HIT_STOP


func _end_hit_stop() -> void:
	_hit_stop_timer = null
	_arena.process_mode = PROCESS_MODE_INHERIT
