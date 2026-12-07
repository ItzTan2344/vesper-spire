extends GdUnitTestSuite
## Summon screen banner switching (Update 039). GameState is pointed at a test save.

const TEST_PATH := "user://test_summon_banners.json"


func before_test() -> void:
	GameState.save_path = TEST_PATH
	GameState.new_game()


func after_test() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()


func _button(node: Node, prefix: String) -> Button:
	for candidate: Button in node.find_children("*", "Button", true, false):
		if candidate.text.begins_with(prefix):
			return candidate
	return null


func _labels(node: Node) -> String:
	var texts := PackedStringArray()
	for found: Label in node.find_children("*", "Label", true, false):
		texts.append(found.text)
	return "\n".join(texts)


func test_summon_banner_tabs_switch_to_the_featured_banner() -> void:
	var runner := scene_runner("res://scenes/summon/summon.tscn")
	var featured: BannerData = GameState.catalog.banners[1]
	assert_object(runner.scene().find_child("FocusPicker", true, false)).is_not_null()
	_button(runner.scene(), featured.display_name).pressed.emit()
	assert_object(runner.scene().find_child("FocusPicker", true, false)).is_null()
	assert_str(_labels(runner.scene())).contains("Astral Conclave ×8 rate-up")
	GameState.save.crystals = featured.cost
	runner.scene().call("refresh")
	_button(runner.scene(), "Summon ×1").pressed.emit()
	assert_int(GameState.save.history.get(String(featured.id), []).size()).is_equal(1)
