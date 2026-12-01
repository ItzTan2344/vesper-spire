extends GdUnitTestSuite

const TEST_PATH := "user://test_design_polish.json"


func before_test() -> void:
	GameState.save_path = TEST_PATH
	GameState.new_game()


func after_test() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()


func test_summon_spotlight_shows_featured_and_inspect_dialog() -> void:
	var runner := scene_runner("res://scenes/summon/summon.tscn")
	var screen: Node = runner.scene()
	var spotlight: Control = screen.find_child("SummonSpotlight", true, false)
	assert_object(spotlight).is_not_null()
	assert_str(_labels(spotlight)).contains("Featured Legendaries")
	var grid: GridContainer = spotlight.find_child("SpotlightGrid", true, false)
	assert_int(grid.get_child_count()).is_greater(0)

	screen.set_focus_family(&"veil_clan")
	spotlight = screen.find_child("SummonSpotlight", true, false)
	assert_str(_labels(spotlight)).contains("Veil Clan Spotlight")
	var first_card: TroopCard = spotlight.find_children("*", "TroopCard", true, false)[0]
	assert_str(String(first_card.troop.family)).is_equal("veil_clan")
	first_card.pressed.emit()
	var preview: AcceptDialog = screen.find_child("TroopPreview", true, false)
	assert_bool(preview.visible).is_true()
	assert_object(preview.find_child("HeroShowcase", true, false)).is_not_null()
	preview.hide()

	_button(screen, "Summon ×1").pressed.emit()
	assert_object(screen.find_child("SummonSpotlight", true, false)).is_null()
	_button(screen, "Featured troops").pressed.emit()
	assert_object(screen.find_child("SummonSpotlight", true, false)).is_not_null()


func test_hub_shows_chapter_skyline_and_campaign_card() -> void:
	var save := GameState.save
	for i in 4:
		save.cleared[GameState.catalog.stages[i].id] = true
	GameState.commit()
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	var screen: Node = runner.scene()
	var backdrop: ColorRect = screen.get("_backdrop")
	var mat: ShaderMaterial = backdrop.material
	assert_float(mat.get_shader_parameter("ridge_height")).is_greater(0.0)
	var card: Control = screen.find_child("CampaignCard", true, false)
	assert_object(card).is_not_null()
	assert_str(_labels(card)).contains("NEXT BATTLE")
	assert_str(_labels(card)).contains(GameState.catalog.stages[4].display_name)
	var bar: ProgressBar = card.find_child("ChapterProgress", true, false)
	assert_float(bar.value).is_equal(4.0)


func test_stages_chapter_banner_and_preview_portraits() -> void:
	var save := GameState.save
	for i in 3:
		save.cleared[GameState.catalog.stages[i].id] = true
	GameState.commit()
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var screen: Node = runner.scene()
	var banner: Control = screen.find_child("ChapterBanner", true, false)
	assert_object(banner).is_not_null()
	assert_str(_labels(banner)).contains(GameState.catalog.chapters[0].display_name)
	var bar: ProgressBar = banner.find_child("ChapterBannerProgress", true, false)
	assert_float(bar.value).is_equal(3.0)

	screen.select_chapter(1)
	banner = screen.find_child("ChapterBanner", true, false)
	var ch2 := GameState.catalog.chapters[1]
	assert_str(_labels(banner)).contains(ch2.display_name)
	var mat: ShaderMaterial = screen.get("_backdrop").material
	(
		assert_bool(
			(mat.get_shader_parameter("glow_color") as Color).is_equal_approx(ch2.arena_glow)
		)
		. is_true()
	)

	var stage := GameState.catalog.stages[4]
	screen.preview(stage)
	var preview: AcceptDialog = screen.get("_preview")
	var portraits := preview.find_children("EnemyPortrait", "PanelContainer", true, false)
	var expected := stage.enemies.filter(func(e: TroopData) -> bool: return e != null).size()
	assert_int(portraits.size()).is_equal(expected)
	preview.hide()


func test_index_status_cards_and_records_dashboard() -> void:
	var runner := scene_runner("res://scenes/index/index.tscn")
	var screen: Node = runner.scene()
	screen.show_tab(3)
	var badges := screen.find_children("StatusBadge", "PanelContainer", true, false)
	assert_int(badges.size()).is_equal(SkillText.STATUS_INFO.size())
	assert_str(_labels(screen)).contains("Buffs")
	assert_str(_labels(screen)).contains("Debuffs & Control")

	screen.show_tab(4)
	assert_object(screen.find_child("RecordsProgress", true, false)).is_not_null()
	var grid: GridContainer = screen.find_child("RecordsGrid", true, false)
	assert_object(grid).is_not_null()
	assert_int(grid.columns).is_equal(3)
	assert_int(grid.get_child_count()).is_equal(
		Records.rows(GameState.save, GameState.catalog).size()
	)


func _button(node: Node, caption: String) -> Button:
	for candidate: Button in node.find_children("*", "Button", true, false):
		if candidate.text == caption:
			return candidate
	return null


func _labels(node: Node) -> String:
	var texts := PackedStringArray()
	for found: Label in node.find_children("*", "Label", true, false):
		texts.append(found.text)
	return "\n".join(texts)
