extends GdUnitTestSuite
## The Stages screen's win-chance chip. GameState is pointed at a test save, never the real one.

const TEST_PATH := "user://test_stages_odds.json"


func before_test() -> void:
	GameState.save_path = TEST_PATH
	GameState.new_game()


func after_test() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()


func _odds_chips(screen: Node) -> Array[String]:
	var result: Array[String] = []
	for found: Label in screen.find_children("*", "Label", true, false):
		if found.text.begins_with("Win ~"):
			result.append(found.text)
	return result


func test_only_the_next_stage_shows_a_win_chance() -> void:
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var chips := _odds_chips(runner.scene())
	assert_int(chips.size()).is_equal(1)
	assert_bool(chips[0].ends_with("%")).is_true()
	var first: StageData = GameState.catalog.stages[0]
	StageFlow.resolve(GameState.save, first, true, GameState.catalog, GameState.rng)
	GameState.commit()
	# Stage 1 is cleared, so the chip moves to stage 2 and there is still just one.
	assert_int(_odds_chips(runner.scene()).size()).is_equal(1)


func test_no_win_chance_without_a_team() -> void:
	for slot in PlayerSave.TEAM_SIZE:
		GameState.save.team[slot] = &""
	GameState.commit()
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	assert_int(_odds_chips(runner.scene()).size()).is_equal(0)


func test_gear_drop_filter_matches_the_catalog_across_chapters() -> void:
	var screen: Node = scene_runner("res://scenes/stages/stages.tscn").scene()
	var picker: OptionButton = screen.find_child("GearDropFilter", true, false)
	assert_object(picker).is_not_null()
	if not picker:
		return
	var catalog := GameState.catalog
	var gear := catalog.stages[0].gear_drops[0]
	var sources := catalog.gear_sources(gear.id)
	for i in picker.item_count:
		if picker.get_item_metadata(i) == gear:
			picker.select(i)
			picker.item_selected.emit(i)
			break
	assert_object(picker.get_selected_metadata()).is_same(gear)
	var list: VBoxContainer = screen.get("_list")
	for chapter_index in catalog.chapters.size():
		screen.call("select_chapter", chapter_index)
		var expected := catalog.chapters[chapter_index].stages.filter(
			func(stage: StageData) -> bool: return sources.has(stage)
		)
		var rows := list.find_children("*", "PanelContainer", false, false)
		assert_int(rows.size()).is_equal(expected.size())
		for index in mini(rows.size(), expected.size()):
			var number: Label = rows[index].find_children("*", "Label", true, false)[0]
			assert_str(number.text).is_equal(expected[index].display_name.get_slice(" ", 0))
		if expected.is_empty():
			assert_object(list.find_child("NoGearSources", false, false)).is_not_null()
	picker.select(0)
	picker.item_selected.emit(0)
	assert_int(list.get_child_count()).is_equal(catalog.chapters.back().stages.size())


func _preview_labels(screen: Node) -> String:
	var texts := PackedStringArray()
	for found: Label in screen.get("_preview").find_children("*", "Label", true, false):
		texts.append(found.text)
	return "\n".join(texts)


func test_preview_shows_element_matchups_for_the_team() -> void:
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var screen: Node = runner.scene()
	var stage: StageData = GameState.catalog.stages[0]
	screen.call("preview", stage)
	var save := GameState.save
	var team := StageFlow.player_team(save, GameState.catalog)
	var good := 0
	var bad := 0
	var expected: Array[String] = []
	for enemy in StageFlow.enemy_team(stage, GameState.catalog.balance):
		if not enemy:
			continue
		var versus := StageFlow.matchup(team, enemy, GameState.catalog.balance)
		good += versus.strong.size()
		bad += versus.threatened.size()
		for troop: TroopData in versus.strong:
			expected.append(troop.display_name)
	var text := _preview_labels(screen)
	assert_str(text).contains("Matchups: %d good · %d bad" % [good, bad])
	for troop_name in expected:
		assert_str(text).contains(troop_name)
	if good:
		assert_str(text).contains("Strong vs it: ")


func test_preview_has_no_matchup_summary_without_a_team() -> void:
	for slot in PlayerSave.TEAM_SIZE:
		GameState.save.team[slot] = &""
	GameState.commit()
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	runner.scene().call("preview", GameState.catalog.stages[0])
	assert_str(_preview_labels(runner.scene())).not_contains("Matchups:")


func test_linked_drop_source_opens_its_chapter_and_respects_unlocks() -> void:
	var target: StageData = GameState.catalog.chapters[1].stages.back()
	GameState.pending_stage_preview = target
	var screen: Node = scene_runner("res://scenes/stages/stages.tscn").scene()
	var preview: AcceptDialog = screen.get("_preview")
	assert_bool(preview.visible).is_true()
	assert_str(preview.title).ends_with(target.display_name)
	assert_int(screen.get("chapter_index")).is_equal(1)
	assert_object(GameState.pending_stage_preview).is_null()
	var start_buttons := preview.find_children("*", "Button", true, false).filter(
		func(candidate: Button) -> bool: return candidate.text == "Start Fight"
	)
	assert_int(start_buttons.size()).is_equal(1)
	assert_bool(start_buttons[0].disabled).is_true()
