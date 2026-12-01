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
