extends GdUnitTestSuite

const BATTLE_SCENE := "res://scenes/battle/battle.tscn"


func after_test() -> void:
	Engine.time_scale = 1.0


func test_battle_plays_to_the_end() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	battle.set_speed(40.0)
	await assert_signal(battle).wait_until(60000).is_emitted("playback_finished")
	assert_bool(battle.get_node("%Results").visible).is_true()
	assert_array(["Victory!", "Defeat"]).contains([battle.get_node("%ResultTitle").text])
	# The results name the player's MVP from the battle's stats.
	var mvp := BattleStats.new(battle.sim.units, battle.sim.events).mvp(BattleSim.ATTACKER)
	if mvp != -1:
		var mvp_name := battle.sim.units[mvp].troop.display_name
		assert_str(battle.get_node("%ResultDetail").text).contains("MVP: %s (" % mvp_name)
	# And a visual row per player troop: portrait, damage bar on a shared scale, MVP badge,
	# with the full stat line as its tooltip.
	var stats := BattleStats.new(battle.sim.units, battle.sim.events)
	var rows: Array[Node] = battle.get_node("%ReportRows").get_children()
	var lines := stats.report(BattleSim.ATTACKER)
	assert_int(rows.size()).is_equal(lines.size())
	var best := 1
	for unit in battle.sim.units:
		if unit.side == BattleSim.ATTACKER:
			best = maxi(best, maxi(stats.damage[unit.id], stats.healing[unit.id]))
	for i in rows.size():
		var row: Control = rows[i]
		assert_str(row.tooltip_text).is_equal(lines[i])
		var id := int(String(row.name).trim_prefix("Report"))
		var bar: ProgressBar = row.find_child("DmgBar", true, false)
		assert_int(int(bar.value)).is_equal(stats.damage[id])
		assert_int(int(bar.max_value)).is_equal(best)
		var has_mvp := row.find_children("*", "Label", true, false).any(
			func(l: Label) -> bool: return l.text == "MVP"
		)
		assert_bool(has_mvp).is_equal(id == mvp)
	# Every card's HP matches the sim's final state, so the whole log was played.
	for unit in battle.sim.units:
		var card: TroopCard = battle.get("_cards")[unit.id]
		assert_int(card.hp).is_equal(unit.hp)


func test_defeat_shows_how_much_enemy_hp_was_left() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	battle.set_speed(40.0)
	await assert_signal(battle).wait_until(60000).is_emitted("playback_finished")
	var left := ceili(BattleStats.hp_left(battle.sim.units, BattleSim.DEFENDER) * 100.0)
	battle.call("_show_result", BattleSim.DEFENDER)
	assert_str(battle.get_node("%ResultTitle").text).is_equal("Defeat")
	assert_str(battle.get_node("%ResultDetail").text).contains("Enemies had %d%% HP left." % left)


func test_retreat_stops_playback() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	battle.set_speed(40.0)
	await runner.simulate_frames(5)
	battle.retreat()
	await runner.simulate_frames(200)
	assert_str(battle.get_node("%ResultTitle").text).is_equal("Retreated")
	assert_bool(battle.get_node("%RetreatButton").disabled).is_true()


func test_speed_buttons_set_time_scale() -> void:
	var battle: BattleScreen = auto_free(load(BATTLE_SCENE).instantiate())
	add_child(battle)
	battle.get_node("%Speed3").pressed.emit()
	assert_float(Engine.time_scale).is_equal(3.0)
	assert_bool(battle.get_node("%Speed3").button_pressed).is_true()
	assert_bool(battle.get_node("%Speed1").button_pressed).is_false()
	battle.get_parent().remove_child(battle)
	assert_float(Engine.time_scale).is_equal(1.0)


func test_playback_stops_when_battle_leaves_the_tree() -> void:
	var battle: BattleScreen = auto_free(load(BATTLE_SCENE).instantiate())
	add_child(battle)
	remove_child(battle)
	await get_tree().create_timer(0.5).timeout
	assert_object(battle.get("_active")).is_null()


func test_play_again_discards_the_previous_fights_effects() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	var arena: Control = battle.get_node("%Arena")
	var event := BattleEvent.new(BattleEvent.Type.DAMAGE, 1)
	event.target = 0
	event.amount = 1
	event.crit = true
	var reduce := GameState.save.reduce_effects
	GameState.save.reduce_effects = false
	battle.call("_show", event)
	GameState.save.reduce_effects = reduce
	var floating_text: Label = arena.get_children().filter(func(n: Node) -> bool: return n is Label)[0]
	battle.retreat()
	battle.get_node("%AgainButton").pressed.emit()
	assert_bool(floating_text.is_inside_tree()).is_false()
	assert_int(arena.process_mode).is_equal(Node.PROCESS_MODE_INHERIT)


func test_plays_m4_events() -> void:
	const F := preload("res://tests/battle/troop_factory.gd")
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	var caster := F.troop(&"caster", 100, 300)
	caster.basic = (
		F
		. custom_skill(
			&"scorch",
			[
				F.effect(EffectData.Type.DAMAGE),
				F.status(EffectData.Status.BURN, 2, 0.2),
				F.status(EffectData.Status.STUN, 1, 0.0, 0.5),
			]
		)
	)
	var defenders: Array[TroopData] = []
	for i in 4:
		var ninja := F.troop(StringName("ninja_%d" % i), 50, 10, 800)
		ninja.family = &"veil_clan"  # 4 members: dodge.
		ninja.passive = F.passive(
			&"mend", SkillData.Trigger.ON_HIT, [F.effect(EffectData.Type.HEAL, 1.0)]
		)
		defenders.append(ninja)
	battle.attackers = F.team([caster])
	battle.defenders = defenders
	battle.battle_seed = 3
	battle.set_speed(40.0)
	battle.start()
	await assert_signal(battle).wait_until(60000).is_emitted("playback_finished")
	var seen := {}
	for event in battle.sim.events:
		seen[event.type] = true
	for type in [
		BattleEvent.Type.HEAL,
		BattleEvent.Type.DODGE,
		BattleEvent.Type.STATUS_APPLIED,
		BattleEvent.Type.STATUS_RESISTED,
		BattleEvent.Type.TURN_SKIPPED,
		BattleEvent.Type.PASSIVE_TRIGGERED,
	]:
		assert_bool(seen.has(type)).override_failure_message(str(type)).is_true()
	for unit in battle.sim.units:
		var card: TroopCard = battle.get("_cards")[unit.id]
		assert_int(card.hp).is_equal(unit.hp)


func test_turn_bar_keeps_each_round_in_log_order() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	var bar: HBoxContainer = battle.get_node("TurnBar")
	assert_int(bar.get_index()).is_less(battle.get_node("%Results").get_index())
	for round_num in [1, 2]:
		var expected: Array[String] = []
		for event in battle.sim.events:
			if event.round_num != round_num:
				continue
			if event.type == BattleEvent.Type.ROUND_START:
				battle.call("_show", event)
			if event.type == BattleEvent.Type.TURN_START:
				expected.append("Turn%d" % event.actor)
				battle.call("_show", event)
		assert_str(bar.get_child(0).text).is_equal("Round %d:" % round_num)
		var chips: Array[String] = []
		for chip in bar.get_children().slice(1):
			chips.append(str(chip.name))
		assert_array(chips).is_equal(expected)


func test_card_shows_framed_art_and_falls_back_without_it() -> void:
	var troop: TroopData = Catalog.load_default().troops[&"ihara"]
	var card: TroopCard = auto_free(TroopCard.new())
	add_child(card)
	card.setup_troop(troop, troop.base_stats, 1, 1, 5)
	assert_bool(card.get("_has_art")).is_true()
	assert_bool(card.get("_monogram").visible).is_false()
	var bare: TroopData = troop.duplicate()
	bare.art = null
	var card2: TroopCard = auto_free(TroopCard.new())
	add_child(card2)
	card2.setup_troop(bare, bare.base_stats, 1, 1, 5)
	assert_bool(card2.get("_has_art")).is_false()
	assert_bool(card2.get("_monogram").visible).is_true()


## Update 013: cards show at most 6 star slots; stars past 6 recolor slots from the left.
func test_star_tiers_recolor_slots_from_the_left() -> void:
	(
		assert_array(range(6).map(func(i: int) -> int: return GameIcon.star_tier(3, i)))
		. is_equal([1, 1, 1, 0, 0, 0])
	)
	(
		assert_array(range(6).map(func(i: int) -> int: return GameIcon.star_tier(7, i)))
		. is_equal([2, 1, 1, 1, 1, 1])
	)
	(
		assert_array(range(6).map(func(i: int) -> int: return GameIcon.star_tier(12, i)))
		. is_equal([2, 2, 2, 2, 2, 2])
	)
	var troop: TroopData = Catalog.load_default().troops[&"ihara"]
	var card: TroopCard = auto_free(TroopCard.new())
	add_child(card)
	card.setup_troop(troop, troop.base_stats, 80, 7, 7)
	var stars: Array = card.get("_stars").get_children()
	assert_int(stars.size()).is_equal(GameIcon.STAR_SLOTS)
	assert_object(stars[0].color_2).is_equal(Palette.STAR_TIERS[1][1])
	assert_float(stars[1].color_2.a).is_equal(Palette.STAR_TIERS[0][1].a)
	assert_object(stars[1].color).is_equal(Palette.STAR_TIERS[0][0])


func test_cast_marks_each_logged_target_and_respects_reduce_effects() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	var arena: Control = battle.get_node("%Arena")
	var event := BattleEvent.new(BattleEvent.Type.SKILL_USED, 1)
	event.actor = 0
	event.targets.assign([0, 4, 5])
	var reduce := GameState.save.reduce_effects
	GameState.save.reduce_effects = false
	var before := arena.get_child_count()
	battle.call("_animate_cast", event, false)
	assert_int(arena.get_child_count()).is_equal(before + 3)
	assert_int(arena.get_child(before).get("shape")).is_equal(BattleScreen.AttackEffect.Shape.WARD)
	assert_int(arena.get_child(before + 1).get("shape")).is_equal(
		BattleScreen.AttackEffect.Shape.BOLT
	)
	assert_bool(arena.get_child(before).get("show_cast_seal")).is_true()
	assert_bool(arena.get_child(before + 1).get("show_cast_seal")).is_false()
	event.type = BattleEvent.Type.PASSIVE_TRIGGERED
	battle.call("_animate_cast", event, false)
	assert_bool(arena.get_child(-1).get("active_skill")).is_false()
	event.type = BattleEvent.Type.SKILL_USED
	battle.call("_animate_cast", event, true)
	assert_bool(arena.get_child(-1).get("active_skill")).is_false()
	before = arena.get_child_count()
	GameState.save.reduce_effects = true
	battle.call("_animate_cast", event, true)
	assert_int(arena.get_child_count()).is_equal(before)
	GameState.save.reduce_effects = reduce


func test_active_skill_banner_and_reduce_effects_fallback() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	battle.retreat()
	var fx_overlay: Control = battle.get_node("FxOverlay")
	var arena: Control = battle.get_node("%Arena")
	var unit: BattleUnit = battle.sim.units[0]
	var reduce := GameState.save.reduce_effects

	# Active skill shows the cut-in banner in FxOverlay when Reduce Effects is off.
	GameState.save.reduce_effects = false
	var event := BattleEvent.new(BattleEvent.Type.SKILL_USED, 1)
	event.actor = unit.id
	event.skill_id = unit.troop.skill_1.id
	event.targets.assign([4])
	battle.call("_show_skill", event)
	assert_int(fx_overlay.get_child_count()).is_equal(1)

	# Basic attacks do not show a cut-in banner.
	Screen.clear(fx_overlay)
	event.skill_id = unit.troop.basic.id
	event.basic = true
	battle.call("_show_skill", event)
	assert_int(fx_overlay.get_child_count()).is_equal(0)

	# With Reduce Effects on, active skills skip the banner and use the calm arena callout pill.
	var arena_before := arena.get_child_count()
	GameState.save.reduce_effects = true
	event.skill_id = unit.troop.skill_1.id
	event.basic = false
	battle.call("_show_skill", event)
	assert_int(fx_overlay.get_child_count()).is_equal(0)
	assert_int(arena.get_child_count()).is_equal(arena_before + 1)
	GameState.save.reduce_effects = reduce


func test_hit_recoil_respects_reduce_effects_and_returns_home() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	battle.retreat()
	var card: TroopCard = battle.get("_cards")[4]
	var home := card.home_position
	var reduce := GameState.save.reduce_effects

	GameState.save.reduce_effects = true
	card.play_hit_recoil(Vector2.RIGHT, true, Palette.GOLD)
	assert_object(card.get("_motion_tween")).is_null()
	assert_vector(card.position).is_equal(home)
	assert_float(card.rotation).is_equal(0.0)

	GameState.save.reduce_effects = false
	card.play_hit_recoil(Vector2.RIGHT, true, Palette.GOLD)
	var recoil: Tween = card.get("_motion_tween")
	recoil.pause()
	recoil.custom_step(0.04)
	assert_float(card.position.x).is_greater(home.x)
	recoil.custom_step(0.3)
	assert_float(card.position.distance_to(home)).is_less(1.0)
	assert_float(absf(card.rotation)).is_less(0.01)
	GameState.save.reduce_effects = reduce


func test_battle_readability_turn_bar_cooldowns_and_synergy_hud() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	var bar: HBoxContainer = battle.get_node("TurnBar")
	var round_event := BattleEvent.new(BattleEvent.Type.ROUND_START, 1)
	battle.call("_show", round_event)
	var turns: Array[BattleEvent] = []
	for ev in battle.sim.events:
		if ev.round_num == 1 and ev.type == BattleEvent.Type.TURN_START:
			turns.append(ev)
	battle.call("_show", turns[0])
	var first_chip: PanelContainer = bar.get_node("Turn%d" % turns[0].actor)
	assert_float(first_chip.modulate.a).is_equal(1.0)
	battle.call("_show", turns[1])
	assert_float(first_chip.modulate.a).is_less(0.6)

	var actor_id := turns[0].actor
	var unit: BattleUnit = battle.sim.units[actor_id]
	var card: TroopCard = battle.get("_cards")[actor_id]
	var cast := BattleEvent.new(BattleEvent.Type.SKILL_USED, 1)
	cast.actor = actor_id
	cast.skill_id = unit.troop.skill_1.id
	cast.basic = false
	battle.call("_show_skill", cast)
	var expected_cd := maxi(0, maxi(1, unit.troop.skill_1.cooldown - unit.cooldown_reduction) - 1)
	assert_int(battle.get("_playback_cooldowns")[actor_id][0]).is_equal(expected_cd)
	assert_bool(card.get("_cooldown_row").visible).is_true()

	var enemy_synergy: Label = battle.get_node("EnemySynergyLabel")
	assert_str(enemy_synergy.text).contains("Crown Academy")


func test_combat_log_fills_during_playback_and_toggles() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	battle.set_speed(40.0)
	await assert_signal(battle).wait_until(60000).is_emitted("playback_finished")
	var text: String = (battle.find_child("LogPanel", true, false) as CombatLogPanel).text()
	assert_str(text).contains("— Round 1 —")
	assert_str(text).contains("Victory." if battle.sim.winner == BattleSim.ATTACKER else "Defeat.")
	var panel: Control = battle.find_child("LogPanel", true, false)
	assert_bool(panel.visible).is_false()
	battle.toggle_log()
	assert_bool(panel.visible).is_true()
	# Above the results overlay, so it can be read after the battle.
	assert_int(panel.get_index()).is_greater(battle.get_node("%Results").get_index())
	# Playing again starts a fresh log: nothing from the finished battle is left.
	battle.start()
	var fresh := (battle.find_child("LogPanel", true, false) as CombatLogPanel).text()
	assert_int(fresh.count("— Round 1 —")).is_less_equal(1)
	assert_str(fresh).not_contains("Victory.")
	assert_str(fresh).not_contains("Defeat.")


func test_pause_and_speed_controls_clear_round_banner_at_1280() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	var battle: BattleScreen = load(BATTLE_SCENE).instantiate()
	viewport.add_child(battle)
	add_child(auto_free(viewport))
	var stage_label: Label = battle.get_node("%StageLabel")
	stage_label.text = "SKIRMISH  ·  2-7 The Drowned Exchange   ·   Omen: Undertow"
	_top_bar_button(battle, "Pause").button_pressed = true
	await get_tree().process_frame
	await get_tree().process_frame
	var banner: Control = battle.get_node("RoundBanner")
	assert_bool(stage_label.get_global_rect().intersects(banner.get_global_rect())).is_false()
	for caption: String in ["1x", "2x", "3x", "Resume"]:
		var control := _top_bar_button(battle, caption)
		var bounds := control.get_global_rect()
		var banner_bounds := banner.get_global_rect()
		(
			assert_bool(bounds.intersects(banner_bounds))
			. override_failure_message(
				"%s at %s overlaps round banner at %s" % [caption, bounds, banner_bounds]
			)
			. is_false()
		)
	# Icon controls keep a readable name, and the strip stays small over the scenery.
	var retreat := _top_bar_button(battle, "Retreat")
	assert_str(retreat.get_tooltip()).is_equal("Retreat. Counts as a loss.")
	assert_float((battle.get_node("%Controls") as Control).size.x).is_less(300.0)


func test_pause_holds_playback_until_resumed() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	var pause := _top_bar_button(battle, "Pause")
	assert_object(pause).is_not_null()
	if not pause:
		return
	battle.set_speed(40.0)
	pause.button_pressed = true
	var at_event: int = battle.get("_shown_events")
	await runner.simulate_frames(30)
	assert_int(battle.get("_shown_events")).is_equal(at_event)
	assert_str(pause.text).is_equal("Resume")
	battle.toggle_log()
	assert_bool(battle.find_child("LogPanel", true, false).visible).is_true()
	pause.button_pressed = false
	await runner.simulate_frames(30)
	assert_int(battle.get("_shown_events")).is_greater(at_event)
	battle.retreat()
	assert_bool(pause.disabled).is_true()
	battle.start()
	assert_bool(pause.disabled).is_false()
	assert_bool(pause.button_pressed).is_false()


func test_skip_jumps_to_the_sims_result_once() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	battle.battle_seed = 7
	battle.start()
	var finished := [0]
	battle.playback_finished.connect(func() -> void: finished[0] += 1)
	await runner.simulate_frames(3)
	_top_bar_button(battle, "Pause").button_pressed = true
	battle.toggle_log()
	var panel: CombatLogPanel = battle.find_child("LogPanel", true, false)
	var search: LineEdit = panel.find_child("LogSearch", true, false)
	var rounds := panel.find_child("LogRound", true, false) as OptionButton
	assert_object(search).is_not_null()
	assert_object(rounds).is_not_null()
	if not search or not rounds:
		return
	assert_int(rounds.get_item_index(3)).is_equal(-1)
	var won := battle.sim.winner == BattleSim.ATTACKER
	var result_text := "Victory." if won else "Defeat."
	search.text = "  %s  " % result_text.to_upper()
	search.text_changed.emit(search.text)
	assert_str(panel.text()).is_empty()
	battle.skip()
	assert_bool(battle.get_node("%Results").visible).is_true()
	assert_str(panel.text().strip_edges()).is_equal(result_text)
	assert_str(battle.get_node("%RoundLabel").text).starts_with("Round %d /" % battle.sim.round_num)
	assert_str(battle.get_node("%ResultTitle").text).is_equal("Victory!" if won else "Defeat")
	# The banner behind the title follows the outcome; only a victory animates its rays.
	var banner := battle.get_node("%ResultBanner") as ResultBanner
	assert_bool(banner.won).is_equal(won)
	assert_bool(banner.is_processing()).is_equal(won and not GameState.save.reduce_effects)
	for unit in battle.sim.units:
		assert_int((battle.get("_cards")[unit.id] as TroopCard).hp).is_equal(unit.hp)
	search.text = ""
	search.text_changed.emit(search.text)
	assert_str(panel.text()).contains(result_text)
	assert_str(panel.text()).contains("— Round 1 —")
	# Playback does not carry on underneath the results and finish a second time.
	battle.set_speed(40.0)
	await runner.simulate_frames(300)
	assert_int(finished[0]).is_equal(1)
	assert_bool(_top_bar_button(battle, "Skip").disabled).is_true()
	var round_two := rounds.get_item_index(3)
	assert_int(round_two).is_greater_equal(1)
	if round_two < 1:
		return
	rounds.select(round_two)
	rounds.item_selected.emit(round_two)
	assert_str(panel.text()).contains("— Round 2 —")
	assert_str(panel.text()).not_contains("— Round 1 —")
	search.text = "round"
	search.text_changed.emit(search.text)
	assert_str(panel.text().strip_edges()).is_equal("— Round 2 —")
	battle.start()
	assert_int(rounds.selected).is_equal(0)
	assert_int(rounds.get_item_index(3)).is_equal(-1)


func test_skip_does_nothing_once_results_show() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	await runner.simulate_frames(3)
	battle.retreat()
	battle.skip()
	assert_str(battle.get_node("%ResultTitle").text).is_equal("Retreated")


func _top_bar_button(battle: BattleScreen, text: String) -> Button:
	for child: Button in battle.get_node("TopBar").find_children("*", "Button", true, false):
		if child.text == text:
			return child
	return null
