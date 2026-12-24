class_name BattleScreen
extends Control
## Battle screen. Runs a BattleSim up front, then plays its event log back with animations.
## Playback speed uses Engine.time_scale, so every tween and timer speeds up together.

signal playback_finished

const CARD_SIZE := TroopCard.SIZE
const ALLY_GLOW := Color("4fa8ff")
const ENEMY_GLOW := Color("ff5a5a")
const STAGES := "res://scenes/stages/stages.tscn"
const SPIRE := "res://scenes/spire/spire.tscn"
const DUEL := "res://scenes/duel/duel.tscn"

## Teams by slot: Front, Middle A, Middle B, Back.
@export var attackers: Array[TroopData] = []
@export var defenders: Array[TroopData] = []
## 0 = a new random seed every battle.
@export var battle_seed := 0

var sim: BattleSim
## Set when the battle comes from the Stages screen. Rewards are applied when it ends.
var stage: StageData
var menu: BattleMenu
var run_seed := 0
## The saved battle being replayed, or empty in a live fight.
var replay_bundle := {}

var _cards := {}
var _playback_units: Array[BattleUnit] = []
var _playback_id := 0
var _floor: Control
var _fx_overlay: Control
var _fx: BattleFx
## The knockout that ends the battle, played as a finishing blow (null if none).
var _finisher: BattleEvent
var _turn_bar: BattleTurnBar
var _playback_cooldowns := {}
var _omen_banner: PanelContainer
var _domain_fx := DomainFx.new()
var _shown_domain: DomainData
var _shown_domain_side := -1
var _ally_synergy_label: Label
var _enemy_synergy_label: Label
var _log_panel: CombatLogPanel
var _inspector: UnitInspector
var _orders: OrderBar
var _focus_mark: FocusMark
var _focus_until := 0
## Turns playback has reached. An order lands before the next one.
var _shown_turns := 0
## Events of the current battle that playback has reached. Skip shows the rest at once.
var _shown_events := 0

@onready var _arena: Control = %Arena
@onready var _round_label: Label = %RoundLabel
@onready var _speed_buttons: Array[Button] = [%Speed1, %Speed2, %Speed3]
@onready var _pause_button: Button = %PauseButton
@onready var _skip_button: Button = %SkipButton
@onready var _top_log_button: Button = %LogButton
@onready var _menu_button: Button = %MenuButton
@onready var _results: BattleResults = %Results


func _init() -> void:
	# Added before the scene's own children, so the backdrop sits behind all of them.
	add_child(ArenaLayout.make_backdrop())


func _ready() -> void:
	for i in _speed_buttons.size():
		_speed_buttons[i].pressed.connect(set_speed.bind(PlayerSave.BATTLE_SPEEDS[i]))
	_pause_button.toggled.connect(
		func(paused: bool) -> void: _pause_button.text = "Resume" if paused else "Pause"
	)
	_skip_button.pressed.connect(skip)
	_top_log_button.pressed.connect(toggle_log)
	set_speed(PlayerSave.BATTLE_SPEEDS[0])
	ArenaLayout.style_hud(self, ALLY_GLOW, ENEMY_GLOW)
	_results.opened.connect(_on_results_opened)
	_fx_overlay = Control.new()
	_fx_overlay.name = "FxOverlay"
	_fx_overlay.z_index = 20
	_fx_overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_fx_overlay.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fx_overlay)
	move_child(_fx_overlay, _arena.get_index() + 1)
	_fx = BattleFx.new(self, _arena, _fx_overlay, _cards)
	_turn_bar = BattleTurnBar.new()
	add_child(_turn_bar)
	move_child(_turn_bar, _results.get_index())
	_build_readability_hud()
	_domain_fx.setup(self, get_child(0) as ColorRect, _results)
	# Above the results overlay, so the log can be read after the battle too.
	_log_panel = CombatLogPanel.attach(self, _fx_overlay.z_index + 1, _results, _results.panel)
	_inspector = UnitInspector.attach(self, _fx_overlay.z_index + 2)
	_turn_bar.unit_clicked.connect(_on_unit_clicked)
	menu = BattleMenu.attach(self, _fx_overlay.z_index + 3, _results, _log_panel, _inspector)
	menu.effects_toggled.connect(_refresh_card_effects)
	_menu_button.pressed.connect(menu.open)
	_orders = OrderBar.attach(self, _fx_overlay.z_index + 1, GameState.catalog.orders)
	_orders.ordered.connect(give_order)
	move_child(_orders, _results.get_index())
	resized.connect(_on_resized)
	replay_bundle = BattleReplay.setup_from_state(self)
	if stage:
		_domain_fx.capture_arena_base()
	Sfx.play_music(&"boss" if stage and stage.is_boss else &"battle")
	start()


## Paints the backdrop with a chapter's sky, floor and skyline.
func apply_arena(chapter: ChapterData) -> void:
	ArenaLayout.apply_arena(get_child(0) as ColorRect, chapter)
	_domain_fx.capture_arena_base()


func _exit_tree() -> void:
	_playback_id += 1
	Engine.time_scale = 1.0


func _refresh_card_effects() -> void:
	for card: TroopCard in _cards.values():
		card.refresh_effects()


func set_speed(value: float) -> void:
	Engine.time_scale = value
	for i in _speed_buttons.size():
		_speed_buttons[i].set_pressed_no_signal(is_equal_approx(PlayerSave.BATTLE_SPEEDS[i], value))


func start() -> void:
	_playback_id += 1
	var playback_id := _playback_id
	_fx.reset()
	_cards.clear()
	_playback_cooldowns.clear()
	_results.reset()
	_log_panel.clear()
	_shown_events = 0
	_shown_turns = 0
	_shown_domain = null
	_shown_domain_side = -1
	_focus_mark = null
	_pause_button.button_pressed = false
	_pause_button.disabled = false
	_skip_button.disabled = false
	_top_log_button.show()
	_menu_button.disabled = false
	_floor = ArenaLayout.make_floor(self, ALLY_GLOW, ENEMY_GLOW)
	_arena.add_child(_floor)
	_domain_fx.attach_floor(_arena, _floor)
	_domain_fx.reset(stage != null and stage.omen != null)

	run_seed = battle_seed if battle_seed else randi()
	var saved_orders: Array[Dictionary] = []
	saved_orders.assign(replay_bundle.get("orders", []))
	_run_sim(saved_orders)
	_round_label.text = "Round 0 / %d" % sim.balance.round_cap
	_playback_units.clear()
	for original in sim.units:
		if not original.is_beast():
			_add_unit(original)
	_turn_bar.reset(_playback_units)
	_inspector.reset(_playback_units, _cards, _playback_cooldowns)
	_refresh_readability_hud()
	var can_order: bool = replay_bundle.is_empty() or replay_bundle.mode == "skirmish"
	_orders.reset(sim.balance.orders_per_battle if can_order else 0)

	# An order replaces `sim` during playback, so read its events by position every time.
	while _shown_events < sim.events.size():
		while playback_id == _playback_id and _is_held():
			await get_tree().process_frame
		if playback_id != _playback_id:
			return
		var wait := _show(sim.events[_shown_events])
		if wait > 0.0:
			await get_tree().create_timer(wait).timeout


## Puts a unit on the field: every troop at the start, each beast when it is called.
func _add_unit(original: BattleUnit) -> TroopCard:
	var unit := original.playback_copy()
	_playback_units.append(unit)
	var card := TroopCard.new()
	_arena.add_child(card)
	card.setup(unit)
	card.clickable = true
	card.pressed.connect(_on_unit_clicked.bind(unit.id))
	if unit.affix:
		card.set_elite(unit.affix)
	card.position = slot_center(unit) - CARD_SIZE / 2
	card.home_position = card.position
	_cards[unit.id] = card
	_playback_cooldowns[unit.id] = [0, 0]
	return card


func _show_beast(event: BattleEvent) -> float:
	var card := _add_unit(sim.units[event.target])
	_inspector.add_unit(_playback_units[-1])
	_show_domain_stats(_shown_domain, _shown_domain_side)
	if not GameState.save.reduce_effects:
		card.scale = Vector2.ZERO
		var grow := card.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		grow.tween_property(card, "scale", Vector2.ONE * card.base_scale, 0.3)
	_fx.burst(card, &"heal", Palette.element(card.troop.element))
	Sfx.play(&"beast", 0.03)
	return 0.35


func _is_held() -> bool:
	return (
		_pause_button.button_pressed
		or menu.visible
		or _orders.choosing != null
		or GameState.room_change.is_busy()
	)


func _run_sim(orders: Array[Dictionary]) -> void:
	sim = BattleSim.new(
		attackers,
		defenders,
		run_seed,
		null,
		stage.omen if stage else null,
		stage.affixes if stage else ([] as Array[AffixData]),
		stage.boons if stage else ([] as Array[FamilyBonus])
	)
	sim.tactic = replay_bundle.tactic if not replay_bundle.is_empty() else GameState.save.tactic
	sim.orders = orders
	_finisher = FinishingBlow.final_death(sim.units, sim.run())


## Reruns the battle with one more order, landing before the next turn. The same seed makes every
## event up to that turn identical, so playback carries on from where it is.
func give_order(order: OrderData, target: int) -> void:
	if _results.visible or _shown_events >= sim.events.size() or _falls_this_turn(target):
		return
	var given := {"turn": _shown_turns + 1, "order": order, "target": target}
	_run_sim(sim.orders + ([given] as Array[Dictionary]))
	_turn_bar.refresh_round(sim.events)
	_orders.spend(order)
	Sfx.play(&"click")


## True if `target` is already down, or dies before an order could land.
func _falls_this_turn(target: int) -> bool:
	if target == -1:
		return false
	if _turn_bar.is_dead(target):
		return true
	for i in range(_shown_events, sim.events.size()):
		if sim.events[i].type == BattleEvent.Type.TURN_START:
			return false
		if sim.events[i].type == BattleEvent.Type.DEATH and sim.events[i].target == target:
			return true
	return false


func _on_unit_clicked(unit_id: int) -> void:
	if not _orders.take_target(_playback_units[unit_id]):
		_inspector.toggle(unit_id)


## Lights up the living enemies while an order waits for one.
func mark_targets(on: bool) -> void:
	if on:
		_inspector.dismiss()
	for unit in _playback_units:
		if unit.side == BattleSim.DEFENDER and is_instance_valid(_cards.get(unit.id)):
			_cards[unit.id].selected = on and not _turn_bar.is_dead(unit.id)


func _show_order(event: BattleEvent) -> float:
	var order := GameState.catalog.order(event.skill_id)
	ArenaLayout.title_callout(_arena, size.x, order.display_name)
	Sfx.play(&"order")
	if order.needs_target():
		_focus_until = event.round_num + order.focus_rounds - 1
		_focus_mark = FocusMark.new()
		_cards[event.target].add_child(_focus_mark)
	for unit in _playback_units:
		if unit.side != BattleSim.ATTACKER or _turn_bar.is_dead(unit.id) or not order.cooldown_cut:
			continue
		var cds: Array = _playback_cooldowns[unit.id]
		for i in cds.size():
			cds[i] = maxi(0, cds[i] - order.cooldown_cut)
		_cards[unit.id].set_cooldowns(cds[0], cds[1])
		_cards[unit.id].play_support_glow(Palette.GOLD)
	return 0.5


func _clear_focus() -> void:
	if is_instance_valid(_focus_mark):
		_focus_mark.queue_free()
	_focus_mark = null


## Jumps to the end: stops playback, logs the remaining events, shows every card's final
## state and the results. The outcome is the one the sim already decided.
func skip() -> void:
	if _results.visible or sim == null:
		return
	_playback_id += 1
	_fx.cancel_hit_stop()
	for event in sim.events.slice(_shown_events):
		_log_panel.add(sim, event)
	_shown_events = sim.events.size()
	for unit in sim.units:
		if not _cards.has(unit.id):
			_add_unit(unit)
	_show_domain_stats(sim.active_domain, sim.domain_side)
	_round_label.text = "Round %d / %d" % [sim.round_num, sim.balance.round_cap]
	for unit in sim.units:
		var card: TroopCard = _cards[unit.id]
		card.set_hp(unit.hp)
		card.clear_statuses()
		if not unit.is_alive() and not _turn_bar.is_dead(unit.id):
			card.die()
			_turn_bar.mark_dead(unit.id)
	_results.show_result(sim.winner)


func _show_domain_stats(domain: DomainData, side: int) -> void:
	_shown_domain = domain
	_shown_domain_side = side
	BattleSim.apply_domain_bonuses(_playback_units, domain, side)
	for unit in _playback_units:
		_cards[unit.id].set_battle_stats(unit)


func retreat() -> void:
	if _results.visible:
		return
	_playback_id += 1
	if not replay_bundle.is_empty():
		BattleReplay.exit_replay()
		return
	_results.finish(false, "Retreated", "Retreating counts as a loss.")


func slot_center(unit: BattleUnit) -> Vector2:
	return ArenaLayout.slot_center(size, unit.side, unit.slot, unit.is_beast())


func _on_resized() -> void:
	if sim != null:
		for unit in sim.units:
			var card: TroopCard = _cards.get(unit.id)
			if not card:
				continue
			var new_home := slot_center(unit) - CARD_SIZE / 2
			var delta := new_home - card.home_position
			card.home_position = new_home
			card.position += delta
	_fx.refresh_marker()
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
			if event.round_num > 1:
				_domain_fx.tick_display_round()
			_turn_bar.begin_round(sim.events, event.round_num)
			if event.round_num > _focus_until:
				_clear_focus()
			ArenaLayout.round_callout(_arena, size.x, event.round_num)
			wait = 0.4
		BattleEvent.Type.TURN_START:
			_shown_turns += 1
			_fx.begin_turn(_cards[event.actor])
			_turn_bar.set_active(event.actor)
			wait = 0.15
		BattleEvent.Type.SKILL_USED:
			wait = _show_skill(event)
		BattleEvent.Type.DAMAGE:
			wait = 0.12 + _fx.show_damage(event)
		BattleEvent.Type.HEAL:
			_fx.show_heal(event)
			wait = 0.12
		BattleEvent.Type.DODGE:
			_cards[event.target].play_dodge_step()
			_fx.float_text(_cards[event.target], "Miss", BattleFx.WEAK_COLOR, 22)
			Sfx.play(&"miss", 0.1)
			wait = 0.12
		BattleEvent.Type.STATUS_APPLIED:
			var status_name := SkillText.status_name(event.status)
			_fx.float_text(_cards[event.target], status_name, StatusSeal.tint(event.status), 22)
			_cards[event.target].add_status(event.status)
			if EffectData.status_sign(event.status) > 0:
				_cards[event.target].play_support_glow(Palette.GOOD)
				Sfx.play(&"buff", 0.03)
			else:
				Sfx.play(&"debuff", 0.03)
			wait = 0.12
		BattleEvent.Type.STATUS_RESISTED:
			_fx.float_text(_cards[event.target], "Resist", BattleFx.WEAK_COLOR, 20)
			Sfx.play(&"resist")
			wait = 0.12
		BattleEvent.Type.STATUS_EXPIRED:
			_cards[event.target].remove_status(event.status)
		BattleEvent.Type.DOMAIN_DEPLOYED:
			var dom: DomainData = sim.domains.get(event.skill_id)
			if dom:
				_show_domain_stats(dom, sim.units[event.actor].side)
				Sfx.play(&"domain")
				_fx.shake(BattleFx.SHAKE_SKILL)
				wait = _domain_fx.on_deployed(
					dom, sim.units[event.actor], event.amount, event.status == 1, _fx_overlay
				)
		BattleEvent.Type.DOMAIN_EXPIRED:
			_show_domain_stats(null, -1)
			_domain_fx.on_expired()
		BattleEvent.Type.TURN_SKIPPED:
			_fx.float_text(
				_cards[event.actor], "Stunned", StatusSeal.tint(EffectData.Status.STUN), 22
			)
			wait = 0.3
		BattleEvent.Type.PASSIVE_TRIGGERED:
			wait = _fx.show_passive(event)
		BattleEvent.Type.DEATH:
			_cards[event.target].die()
			if is_instance_valid(_focus_mark) and _focus_mark.get_parent() == _cards[event.target]:
				_clear_focus()
			_turn_bar.mark_dead(event.target)
			_fx.burst(_cards[event.target], &"burst")
			Sfx.play(&"finish" if event == _finisher else &"death", 0.03)
			_fx.shake(BattleFx.SHAKE_DEATH)
			wait = 0.3
			if event == _finisher:
				wait = FinishingBlow.new().play(_fx_overlay, _cards[event.target], sim.winner)
		BattleEvent.Type.BEAST_SUMMONED:
			wait = _show_beast(event)
		BattleEvent.Type.ORDER_GIVEN:
			wait = _show_order(event)
		BattleEvent.Type.BATTLE_END:
			_results.show_result(event.winner)
	_inspector.on_event(event)
	return wait


func _show_skill(event: BattleEvent) -> float:
	var unit := sim.units[event.actor]
	var card: TroopCard = _cards[event.actor]
	var skill := unit.troop.basic
	var cast_idx := -1
	var active_skills: Array[SkillData] = [unit.troop.skill_1, unit.troop.skill_2]
	for i in active_skills.size():
		var candidate := active_skills[i]
		if not event.basic and candidate and candidate.id == event.skill_id:
			skill = candidate
			cast_idx = i
	if _playback_cooldowns.has(unit.id):
		var cds: Array = _playback_cooldowns[unit.id]
		if cast_idx >= 0 and skill.cooldown > 0:
			var reduction := _playback_units[unit.id].cooldown_reduction
			cds[cast_idx] = maxi(1, skill.cooldown - reduction)
		for i in cds.size():
			cds[i] = maxi(0, cds[i] - 1)
		card.set_cooldowns(cds[0], cds[1])
	return _fx.show_skill(event, skill)


func _on_results_opened() -> void:
	Screen.clear(_fx_overlay)
	_fx.set_active(null)
	_menu_button.disabled = true
	menu.hide()
	_pause_button.button_pressed = false
	_pause_button.disabled = true
	_skip_button.disabled = true
	_top_log_button.hide()
	_orders.close()
	_clear_focus()
	_inspector.dismiss()
	_log_panel.sync_results_position()
	playback_finished.emit()


func toggle_log() -> void:
	_log_panel.visible = not _log_panel.visible


func _build_readability_hud() -> void:
	_omen_banner = ArenaLayout.make_omen_banner()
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
		_ally_synergy_label.text = ArenaLayout.synergy_summary(sim, BattleSim.ATTACKER)
	if _enemy_synergy_label:
		_enemy_synergy_label.text = ArenaLayout.synergy_summary(sim, BattleSim.DEFENDER)
