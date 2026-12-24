extends GdUnitTestSuite
## Scene tests for Update 019 Phase 3 UX/QoL features.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_phase3_ux.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)
	Engine.time_scale = 1.0


func test_stages_chapter_preview_and_repeat_gear_names() -> void:
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var screen: Node = runner.scene()
	assert_int(screen.get("chapter_index")).is_equal(0)
	screen.select_chapter(1)
	assert_int(screen.get("chapter_index")).is_equal(1)

	var stage_with_gear: StageData = null
	for st in GameState.catalog.stages:
		if not st.gear_drops.is_empty():
			stage_with_gear = st
			break
	assert_object(stage_with_gear).is_not_null()
	screen.preview(stage_with_gear)
	var preview_dlg: AcceptDialog = screen.get("_preview")
	assert_bool(preview_dlg.visible).is_true()
	assert_str(H.labels(preview_dlg)).contains("Enemy Formation")
	var gear_name := stage_with_gear.gear_drops[0].display_name
	assert_str(H.labels(preview_dlg)).contains(gear_name)
	preview_dlg.hide()

	var totals := StageReward.new()
	totals.gold = 50
	totals.gear.append(stage_with_gear.gear_drops[0].id)
	totals.gear.append(stage_with_gear.gear_drops[0].id)
	screen.call("_show_results", stage_with_gear, totals, 2, false)
	var results_dlg: AcceptDialog = screen.get("_results")
	var chips := H.chip_texts(results_dlg)
	var found_named := false
	for text in chips:
		if text.contains(gear_name) and text.contains("×2"):
			found_named = true
	assert_bool(found_named).is_true()


func test_troops_multi_level_filters_and_team_badge() -> void:
	GameState.save.gold = 50000
	GameState.save.xp_potions = 50000
	var runner := scene_runner("res://scenes/troops/troops.tscn")
	var screen: Node = runner.scene()
	screen.select(&"cinder_ghoul")
	H.button_starting(screen, "+5").pressed.emit()
	assert_int(GameState.save.troops[&"cinder_ghoul"].level).is_equal(6)
	H.button_starting(screen, "Max").pressed.emit()
	var cap := Upgrades.level_cap(GameState.save.troops[&"cinder_ghoul"], GameState.catalog.balance)
	assert_int(GameState.save.troops[&"cinder_ghoul"].level).is_equal(cap)
	await runner.simulate_frames(10)
	var cards := screen.find_children("*", "TroopCard", true, false)
	var has_badge := cards.any(
		func(c: TroopCard) -> bool: return (c.get("_team_badge") as Control).visible
	)
	assert_bool(has_badge).is_true()
	screen.set_family_filter(&"hollowborn")
	assert_int(screen.find_children("*", "TroopCard", true, false).size()).is_equal(1)
	screen.clear_filters()
	await runner.simulate_frames(10)
	assert_int(screen.find_children("*", "TroopCard", true, false).size()).is_equal(
		GameState.save.troops.size()
	)


func test_team_presets_ui_save_and_load() -> void:
	var runner := scene_runner("res://scenes/team/team.tscn")
	var screen: Node = runner.scene()
	var original := GameState.save.team.duplicate()
	assert_bool((screen.find_child("Preset1", true, false) as Button).disabled).is_true()
	var saver: MenuButton = screen.find_child("SavePreset", true, false)
	saver.get_popup().id_pressed.emit(0)
	assert_bool((screen.find_child("Preset1", true, false) as Button).disabled).is_false()
	GameState.save.team.fill(&"")
	GameState.commit()
	(screen.find_child("Preset1", true, false) as Button).pressed.emit()
	assert_array(GameState.save.team).is_equal(original)


func test_team_swaps_two_occupied_slots_and_saves_both_moves() -> void:
	var screen: Node = scene_runner("res://scenes/team/team.tscn").scene()
	var original := GameState.save.team.duplicate()
	(screen.find_child("Slot0", true, false) as TroopCard).pressed.emit()
	(screen.find_child("Slot1", true, false) as TroopCard).pressed.emit()
	var expected := [original[1], original[0], original[2], original[3]]
	assert_array(GameState.save.team).is_equal(expected)
	assert_bool(GameState.load_game()).is_true()
	assert_array(GameState.save.team).is_equal(expected)


func test_team_formation_stands_like_the_battle_diamond() -> void:
	for id: StringName in GameState.catalog.troops:
		Upgrades.add_troop(GameState.save, id, GameState.catalog.balance)
	GameState.save.team.assign(GameState.save.troops.keys().slice(0, 4))
	GameState.commit()
	var screen: Node = scene_runner("res://scenes/team/team.tscn").scene()
	await get_tree().process_frame
	var centers: Array[Vector2] = []
	var stat_offsets: Array[Vector2] = []
	for slot in 4:
		var card := screen.find_child("Slot%d" % slot, true, false) as TroopCard
		# Four-digit stats from late in the game still fit.
		card.call("_set_stats", 8888, 8888, 888)
		assert_vector(card.get_combined_minimum_size()).is_equal(TroopCard.SIDEWAYS_SIZE)
		assert_vector(card.size).is_equal(TroopCard.SIDEWAYS_SIZE)
		centers.append(card.get_global_rect().get_center())
		for value: Label in (card.get("_stat_labels") as Dictionary).values():
			var icon := value.get_parent().get_child(0) as Control
			stat_offsets.append(icon.global_position - card.global_position)
	for a in 4:
		for b in 4:
			var shown := (centers[a] - centers[b]).sign()
			var from: Vector2 = ArenaLayout.SLOT_CENTERS[b]
			var fought := from.direction_to(ArenaLayout.SLOT_CENTERS[a]).sign()
			assert_vector(shown).is_equal(fought)
	# Every card shows its three stats in the same places.
	for i in stat_offsets.size():
		assert_vector(stat_offsets[i]).is_equal_approx(stat_offsets[i % 3], Vector2(0.5, 0.5))


func test_team_family_bonus_filters_roster_and_hover_shows_skills() -> void:
	var screen: Node = scene_runner("res://scenes/team/team.tscn").scene()
	var ghoul := screen.find_child("Pick_cinder_ghoul", true, false) as Button
	var mist := screen.find_child("Pick_mist_initiate", true, false) as Button
	(screen.find_child("Family_hollowborn", true, false) as Button).pressed.emit()
	assert_bool(ghoul.visible).is_true()
	assert_bool(mist.visible).is_false()
	# With its last member off the team, the family stays listed so the filter can be turned off.
	GameState.save.team[GameState.save.team.find(&"cinder_ghoul")] = &""
	GameState.commit()
	(screen.find_child("Family_hollowborn", true, false) as Button).pressed.emit()
	assert_bool(mist.visible).is_true()
	# An empty team lists no families, so it drops the filter.
	(screen.find_child("Family_veil_clan", true, false) as Button).pressed.emit()
	assert_bool(ghoul.visible).is_false()
	GameState.save.team.fill(&"")
	GameState.commit()
	assert_bool(ghoul.visible).is_true()

	mist.mouse_entered.emit()
	var troop: TroopData = GameState.catalog.troops[&"mist_initiate"]
	for skill: SkillData in [troop.skill_1, troop.skill_2, troop.passive]:
		if skill:
			assert_str(mist.tooltip_text).contains(skill.display_name)
	for line in mist.tooltip_text.split("\n"):
		assert_int(line.length()).is_less_equal(80)


func test_team_troop_without_a_chosen_slot_fills_the_first_open_one() -> void:
	GameState.save.team[1] = &""
	GameState.save.team[2] = &""
	GameState.commit()
	var screen: Node = scene_runner("res://scenes/team/team.tscn").scene()
	var spare: StringName
	for id: StringName in GameState.save.troops:
		if id not in GameState.save.team:
			spare = id
			break
	(screen.find_child("Pick_%s" % spare, true, false) as Button).pressed.emit()
	assert_str(GameState.save.team[1]).is_equal(spare)
	assert_str(GameState.save.team[2]).is_empty()


func test_team_search_filters_roster_and_swaps_deployed_troops() -> void:
	var screen: Node = scene_runner("res://scenes/team/team.tscn").scene()
	var original := GameState.save.team.duplicate()
	(screen.find_child("Slot0", true, false) as TroopCard).pressed.emit()
	var search := screen.find_child("RosterSearch", true, false) as LineEdit
	var front := screen.find_child("Pick_cinder_ghoul", true, false) as Button
	var mist := screen.find_child("Pick_mist_initiate", true, false) as Button
	assert_bool(front.visible).is_true()
	assert_bool(front.disabled).is_true()
	search.text_changed.emit("  mIsT ")
	assert_bool(front.visible).is_false()
	assert_bool(mist.visible).is_true()
	assert_bool(mist.disabled).is_false()
	mist.pressed.emit()
	assert_array(GameState.save.team).is_equal([original[1], original[0], original[2], original[3]])


func test_team_reuses_filtered_rows_and_cards_during_selection() -> void:
	var screen := scene_runner("res://scenes/team/team.tscn").scene()
	var card := screen.find_child("Slot0", true, false) as TroopCard
	var mist := screen.find_child("Pick_mist_initiate", true, false) as Button
	var search := screen.find_child("RosterSearch", true, false) as LineEdit
	search.text = "mist"
	search.text_changed.emit(search.text)
	card.pressed.emit()
	assert_bool(card.selected).is_true()
	assert_bool(mist.disabled).is_false()
	H.button_starting(screen, "Cancel").pressed.emit()
	assert_bool(card.selected).is_false()
	assert_bool(mist.disabled).is_true()
	assert_object(screen.find_child("Slot0", true, false)).is_same(card)
	card.pressed.emit()
	mist.pressed.emit()
	assert_object(screen.find_child("Pick_mist_initiate", true, false)).is_same(mist)
	assert_bool(mist.disabled).is_true()
	assert_str(search.text).is_equal("mist")
	assert_bool((screen.find_child("Pick_cinder_ghoul", true, false) as Button).visible).is_false()


func test_stage_victory_shows_rewards_card_and_navigation_buttons() -> void:
	for owned: PlayerSave.OwnedTroop in GameState.save.troops.values():
		owned.level = 15
	GameState.pending_stage = GameState.catalog.stages[0]
	var runner := scene_runner("res://scenes/battle/battle.tscn")
	var battle: BattleScreen = runner.scene()
	battle.set_speed(40.0)
	await assert_signal(battle).wait_until(60000).is_emitted("playback_finished")
	assert_bool(battle.get_node("%RewardsCard").visible).is_true()
	assert_bool(H.button_starting(battle, "Next Stage").visible).is_true()
	assert_bool(H.button_starting(battle, "Retry").visible).is_true()
	assert_bool(H.button_starting(battle, "Troops").visible).is_true()
	assert_bool(H.button_starting(battle, "Team").visible).is_true()


func test_team_screen_switches_the_battle_tactic() -> void:
	var runner := scene_runner("res://scenes/team/team.tscn")
	await runner.simulate_frames(2)
	var execute: Button = runner.scene().find_child("Tactic_execute", true, false)
	var penalty := roundi(100 * (1.0 - GameState.catalog.balance.tactic_execute_mult))
	assert_str(execute.tooltip_text).contains("%d%% less" % penalty)
	var raid: Button = runner.scene().find_child("Tactic_raid", true, false)
	assert_object(raid).is_not_null()
	raid.pressed.emit()
	await runner.simulate_frames(2)
	assert_str(GameState.save.tactic).is_equal(&"raid")
	(
		assert_str(
			(runner.scene().find_child("Tactic_raid", true, false) as Button).theme_type_variation
		)
		. is_equal(&"AccentButton")
	)
