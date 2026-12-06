extends GdUnitTestSuite
## Scene tests for Update 019 Phase 3 UX/QoL features.

const TEST_PATH := "user://test_phase3_ux.json"


func before_test() -> void:
	GameState.save_path = TEST_PATH
	GameState.new_game()


func after_test() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()
	Engine.time_scale = 1.0


func _button(node: Node, prefix: String) -> Button:
	for candidate in node.find_children("*", "Button", true, false):
		var btn := candidate as Button
		if btn and btn.text.begins_with(prefix):
			return btn
	return null


func _chip_texts(root: Node) -> Array[String]:
	var texts: Array[String] = []
	for chip in root.find_children("*", "PanelContainer", true, false):
		if chip.has_meta(&"label"):
			texts.append((chip.get_meta(&"label") as Label).text)
	return texts


func _labels(node: Node) -> String:
	var texts := PackedStringArray()
	for found: Label in node.find_children("*", "Label", true, false):
		texts.append(found.text)
	return "\n".join(texts)


func test_stages_chapter_tabs_preview_and_repeat_gear_names() -> void:
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var screen: Node = runner.scene()
	var tabs: HBoxContainer = screen.find_child("ChapterTabs", true, false)
	assert_int(tabs.get_child_count()).is_equal(GameState.catalog.chapters.size())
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
	assert_str(_labels(preview_dlg)).contains("Enemy Formation")
	var gear_name := stage_with_gear.gear_drops[0].display_name
	assert_str(_labels(preview_dlg)).contains(gear_name)
	preview_dlg.hide()

	var totals := StageReward.new()
	totals.gold = 50
	totals.gear.append(stage_with_gear.gear_drops[0].id)
	totals.gear.append(stage_with_gear.gear_drops[0].id)
	screen.call("_show_results", stage_with_gear, totals, 2, false)
	var results_dlg: AcceptDialog = screen.get("_results")
	var chips := _chip_texts(results_dlg)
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
	_button(screen, "×5").pressed.emit()
	assert_int(GameState.save.troops[&"cinder_ghoul"].level).is_equal(6)
	_button(screen, "Max").pressed.emit()
	var cap := Upgrades.level_cap(GameState.save.troops[&"cinder_ghoul"], GameState.catalog.balance)
	assert_int(GameState.save.troops[&"cinder_ghoul"].level).is_equal(cap)
	var cards := screen.find_children("*", "TroopCard", true, false)
	var has_badge := cards.any(
		func(c: TroopCard) -> bool: return (c.get("_team_badge") as Control).visible
	)
	assert_bool(has_badge).is_true()
	screen.set_family_filter(&"hollowborn")
	assert_int(screen.find_children("*", "TroopCard", true, false).size()).is_equal(1)
	screen.clear_filters()
	assert_int(screen.find_children("*", "TroopCard", true, false).size()).is_equal(
		GameState.save.troops.size()
	)


func test_team_presets_ui_save_and_load() -> void:
	var runner := scene_runner("res://scenes/team/team.tscn")
	var screen: Node = runner.scene()
	var original := GameState.save.team.duplicate()
	assert_bool(_button(screen, "Preset 1").disabled).is_true()
	_button(screen, "Save 1").pressed.emit()
	assert_bool(_button(screen, "Preset 1").disabled).is_false()
	GameState.save.team.fill(&"")
	GameState.commit()
	_button(screen, "Preset 1").pressed.emit()
	assert_array(GameState.save.team).is_equal(original)


func test_team_swaps_two_occupied_slots_and_saves_both_moves() -> void:
	var screen: Node = scene_runner("res://scenes/team/team.tscn").scene()
	var picker: OptionButton = screen.find_children("*", "OptionButton", true, false)[3]
	var original := GameState.save.team.duplicate()
	var option := -1
	for index in picker.item_count:
		if picker.get_item_text(index) == "Swap with Middle A":
			option = index
			break
	assert_int(option).is_greater_equal(0)
	if option < 0:
		return
	picker.select(option)
	picker.item_selected.emit(option)
	var expected := [original[1], original[0], original[2], original[3]]
	assert_array(GameState.save.team).is_equal(expected)
	assert_bool(GameState.load_game()).is_true()
	assert_array(GameState.save.team).is_equal(expected)


func test_team_search_keeps_occupant_and_swaps_and_can_assign_a_match() -> void:
	var screen: Node = scene_runner("res://scenes/team/team.tscn").scene()
	var search := screen.find_child("RosterSearch", true, false) as LineEdit
	assert_object(search).is_not_null()
	if not search:
		return
	var front: OptionButton = screen.find_children("*", "OptionButton", true, false)[3]
	var original := GameState.save.team.duplicate()
	search.text = "  mIsT "
	search.text_changed.emit(search.text)
	assert_str(front.get_item_metadata(front.selected)).is_equal(original[0])
	assert_str(front.get_item_text(3)).is_equal("Swap with Middle A")
	assert_int(front.item_count).is_equal(5)
	front.item_selected.emit(2)
	assert_str(GameState.save.team[0]).is_equal(original[1])
	assert_str(GameState.save.team[1]).is_empty()


func test_stage_victory_shows_rewards_card_and_navigation_buttons() -> void:
	for owned: PlayerSave.OwnedTroop in GameState.save.troops.values():
		owned.level = 15
	GameState.pending_stage = GameState.catalog.stages[0]
	var runner := scene_runner("res://scenes/battle/battle.tscn")
	var battle: BattleScreen = runner.scene()
	battle.set_speed(40.0)
	await assert_signal(battle).wait_until(60000).is_emitted("playback_finished")
	assert_bool(battle.get("_rewards_card").visible).is_true()
	assert_bool(_button(battle, "Next Stage").visible).is_true()
	assert_bool(_button(battle, "Retry").visible).is_true()
	assert_bool(_button(battle, "Troops").visible).is_true()
	assert_bool(_button(battle, "Team").visible).is_true()


func test_team_screen_switches_the_battle_tactic() -> void:
	var runner := scene_runner("res://scenes/team/team.tscn")
	await runner.simulate_frames(2)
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
