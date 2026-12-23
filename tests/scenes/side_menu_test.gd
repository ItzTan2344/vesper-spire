extends GdUnitTestSuite
## The side menu every menu screen except the Hub shows.

const H := preload("res://tests/scenes/scene_helpers.gd")
const TEST_PATH := "user://test_side_menu.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)


func _items(screen: Node) -> Dictionary:
	var items := {}
	for item: Button in screen.find_child("SideMenu", true, false).find_children(
		"*", "Button", true, false
	):
		items[item.text] = item
	return items


func test_menu_links_every_screen_and_marks_the_current_one() -> void:
	for link: Array in SideMenu.LINKS:
		var items := _items(scene_runner(link[1]).scene())
		assert_array(items.keys()).is_equal(
			["Home"] + SideMenu.LINKS.map(func(l: Array) -> String: return l[0])
		)
		for text: String in items:
			var item: Button = items[text]
			assert_bool(item.disabled).override_failure_message(link[0]).is_equal(text == link[0])


func test_dots_follow_what_is_ready() -> void:
	GameState.save.crystals = 0
	GameState.commit()
	var screen := scene_runner("res://scenes/settings/settings.tscn").scene()
	var summon: Button = _items(screen)["Summon"]
	assert_str(summon.tooltip_text).is_empty()
	GameState.save.crystals = GameState.catalog.banner.cost * 2
	GameState.commit()
	assert_str(summon.tooltip_text).contains("2 pulls affordable")


func test_hub_has_no_side_menu() -> void:
	var hub := scene_runner(SideMenu.HUB).scene()
	assert_object(hub.find_child("SideMenu", true, false)).is_null()
