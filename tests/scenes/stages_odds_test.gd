extends GdUnitTestSuite
## The Stages screen's win-chance chip. GameState is pointed at a test save, never the real one.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_stages_odds.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)


func _odds_chips(screen: Node) -> Array[String]:
	var result: Array[String] = []
	for found: Label in screen.find_children("*", "Label", true, false):
		if found.text.begins_with("Win chance"):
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
	var road: RoadMap = screen.get("_road")
	var bright := func() -> Array:
		return (
			road
			. get_children()
			. filter(func(medal: StageMedal) -> bool: return medal.modulate == Color.WHITE)
			. map(func(medal: StageMedal) -> StageData: return medal.stage)
		)
	for chapter_index in catalog.chapters.size():
		screen.call("select_chapter", chapter_index)
		var expected := catalog.chapters[chapter_index].stages.filter(
			func(stage: StageData) -> bool: return sources.has(stage)
		)
		assert_array(bright.call()).is_equal(expected)
		assert_bool(screen.find_child("NoGearSources", true, false).visible).is_equal(
			expected.is_empty()
		)
	picker.select(0)
	picker.item_selected.emit(0)
	assert_array(bright.call()).is_equal(catalog.chapters.back().stages)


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


func test_first_boss_stage_shows_identity_and_recruitable_troop_preview() -> void:
	var screen: Node = scene_runner("res://scenes/stages/stages.tscn").scene()
	var chapel: StageData = GameState.catalog.stages[3]
	screen.pick_stage(chapel)
	assert_str(H.labels(screen.get("_panel"))).contains("Boss, joins on first clear")
	assert_str(String(chapel.boss_troop.id)).is_equal("pale_saint")
	screen.call("preview", chapel)
	var preview_dlg: AcceptDialog = screen.get("_preview")
	var spotlight: Control = preview_dlg.find_child("BossSpotlight", true, false)
	assert_object(spotlight).is_not_null()
	var card: TroopCard = spotlight.find_child("BossRecruitCard", true, false)
	assert_object(card).is_not_null()
	assert_object(card.troop).is_same(chapel.boss_troop)
	assert_str(H.labels(spotlight)).contains("Recruit on first clear")

	var inspect_btn: Button = spotlight.find_child("InspectBossTroop", true, false)
	assert_object(inspect_btn).is_not_null()
	inspect_btn.pressed.emit()
	var troop_dlg: AcceptDialog = screen.find_child("BossTroopPreview", true, false)
	assert_bool(troop_dlg.visible).is_true()
	assert_bool(preview_dlg.visible).is_false()
	assert_object(troop_dlg.find_child("HeroShowcase", true, false)).is_not_null()
	assert_str(H.labels(troop_dlg)).contains("Bleach Rite")
	troop_dlg.get_ok_button().pressed.emit()
	await get_tree().process_frame
	assert_bool(preview_dlg.visible).is_true()
	preview_dlg.hide()


func test_a_cleared_boss_stage_shows_the_shard_wins_left_and_no_crystals() -> void:
	var save := GameState.save
	var chapel: StageData = GameState.catalog.stages[3]
	for i in 4:
		save.cleared[GameState.catalog.stages[i].id] = true
	save.daily_shard_wins[String(chapel.id)] = 2
	var screen: Node = scene_runner("res://scenes/stages/stages.tscn").scene()
	screen.pick_stage(chapel)
	var limit: int = GameState.catalog.balance.shard_wins_per_day
	var expected := "Shards today: %d of %d wins left" % [limit - 2, limit]
	assert_str(H.labels(screen.get("_panel"))).contains(expected)
	screen.call("preview", chapel)
	var preview_dlg: AcceptDialog = screen.get("_preview")
	assert_str(H.labels(preview_dlg)).contains(expected)
	assert_str(H.labels(preview_dlg)).not_contains("Crystals")
	preview_dlg.hide()


func test_campaign_recruits_show_shard_progress_and_open_the_source() -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var bosses := catalog.stages.filter(
		func(stage: StageData) -> bool: return stage.boss_troop != null
	)
	var first: StageData = bosses.front()
	var later: StageData = bosses.back()
	Upgrades.add_troop(save, first.boss_troop.id, catalog.balance)
	save.troops[first.boss_troop.id].boss_shards = 2
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var screen: Node = runner.scene()
	H.button(screen, "Campaign Recruits").pressed.emit()
	await runner.simulate_frames(3)
	var recruits: AcceptDialog = screen.find_child("CampaignRecruits", true, false)
	assert_bool(recruits.visible).is_true()
	var first_row := recruits.find_child(String(first.id), true, false)
	var last_row := recruits.find_child(String(later.id), true, false)
	assert_str(H.labels(first_row)).contains(first.boss_troop.display_name)
	assert_str(H.labels(first_row)).contains("2/%d shards" % catalog.balance.boss_shards_per_dupe)
	assert_str(H.labels(last_row)).contains("Locked")
	var scroll: ScrollContainer = recruits.find_children("*", "ScrollContainer", false, false)[0]
	scroll.scroll_vertical = 100
	assert_int(scroll.scroll_vertical).is_equal(100)
	H.button(last_row, "Preview Stage").pressed.emit()
	assert_bool(recruits.visible).is_false()
	assert_object(screen.get("_preview_stage")).is_same(later)
	assert_bool(H.button(screen.get("_preview"), "Start Fight").disabled).is_true()
	var preview: AcceptDialog = screen.get("_preview")
	assert_str(preview.ok_button_text).is_equal("Back to Recruits")
	preview.get_ok_button().pressed.emit()
	await runner.simulate_frames(3)
	assert_bool(recruits.visible).is_true()
	assert_int(scroll.scroll_vertical).is_equal(100)
	recruits.hide()
	screen.preview(first)
	assert_str(preview.ok_button_text).is_equal("Close")
	preview.get_ok_button().pressed.emit()
	await runner.simulate_frames(3)
	assert_bool(recruits.visible).is_false()
