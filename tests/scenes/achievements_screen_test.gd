extends GdUnitTestSuite
## The Index Achievements tab and its Hub badge. GameState is pointed at a test save.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_achievements.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)


func test_index_opens_new_achievements_and_marks_them_seen() -> void:
	GameState.save.battles_won = 1
	var hub := scene_runner("res://scenes/hub/hub.tscn")
	assert_str(_tile(hub.scene(), "Index").tooltip_text).contains("new achievement")
	var runner := scene_runner("res://scenes/index/index.tscn")
	var screen: Node = runner.scene()
	assert_int(screen.get("tab")).is_equal(screen.ACHIEVEMENTS_TAB)
	var grid: GridContainer = screen.find_child("AchievementGrid", true, false)
	assert_int(grid.get_child_count()).is_equal(GameState.catalog.achievements.size())
	var first: Node = grid.find_child("Achievement_first_victory", true, false)
	assert_object(first.find_child("NewChip", true, false)).is_not_null()
	assert_array(GameState.save.achievements_seen).contains(["first_victory"])
	screen.show_tab(screen.ACHIEVEMENTS_TAB)
	first = screen.find_child("Achievement_first_victory", true, false)
	assert_object(first.find_child("NewChip", true, false)).is_null()


func test_every_medal_shows_on_exactly_one_spread() -> void:
	var screen: Node = scene_runner("res://scenes/index/index.tscn").scene()
	screen.show_tab(screen.ACHIEVEMENTS_TAB)
	var seen: Array[StringName] = []
	for spread in IndexAchievementsTab.spreads():
		for medal: Control in screen.find_child("AchievementGrid", true, false).get_children():
			if medal.visible:
				assert_array(seen).not_contains([medal.name])
				seen.append(medal.name)
		screen.turn_medals(1)
	assert_int(seen.size()).is_equal(GameState.catalog.achievements.size())


func test_index_starts_on_troops_without_new_achievements() -> void:
	var runner := scene_runner("res://scenes/index/index.tscn")
	assert_int(runner.scene().get("tab")).is_equal(0)


func _tile(node: Node, prefix: String) -> Button:
	for found: Button in node.find_children("*", "Button", true, false):
		if found.text.begins_with(prefix):
			return found
	return null
