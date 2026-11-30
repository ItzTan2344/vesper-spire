extends GdUnitTestSuite
## Hub screen tests. GameState is pointed at a test save, never the real one.

const TEST_PATH := "user://test_hub.json"


func before_test() -> void:
	GameState.save_path = TEST_PATH
	GameState.new_game()


func after_test() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()


func _tile(node: Node, text: String) -> Button:
	for candidate: Button in node.find_children("*", "Button", true, false):
		if candidate.text == text:
			return candidate
	return null


func test_hub_badges_show_ready_actions() -> void:
	GameState.save.crystals = GameState.catalog.banner.cost * 2
	GameState.commit()
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	var summon := _tile(runner.scene(), "Summon")
	assert_object(summon.find_child("Badge", true, false)).is_not_null()
	assert_str(summon.tooltip_text).contains("2 pulls affordable")
	assert_object(_tile(runner.scene(), "Index").find_child("Badge", true, false)).is_null()


func test_hub_without_crystals_has_no_summon_badge() -> void:
	GameState.save.crystals = 0
	GameState.commit()
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	assert_object(_tile(runner.scene(), "Summon").find_child("Badge", true, false)).is_null()
