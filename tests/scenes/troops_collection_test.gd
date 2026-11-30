extends GdUnitTestSuite

const TEST_PATH := "user://test_troops_collection.json"
const TROOPS_SCENE := "res://scenes/troops/troops.tscn"


func before_test() -> void:
	GameState.save_path = TEST_PATH
	GameState.new_game()


func after_test() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()


func test_favorites_filter_uses_saved_marks() -> void:
	var runner := scene_runner(TROOPS_SCENE)
	var screen: Node = runner.scene()
	screen.select(&"mist_initiate")
	var mark := _button(screen, "Add to favorites")
	assert_object(mark).is_not_null()
	if not mark:
		return
	mark.pressed.emit()
	assert_bool(GameState.load_game()).is_true()
	_button(screen, "Favorites only").pressed.emit()
	assert_str(_labels(screen.get("_list_scroll"))).contains("Mist Initiate")
	assert_str(_labels(screen.get("_list_scroll"))).not_contains("Cinder Ghoul")
	screen.set_element_filter(&"fire")
	assert_str(_labels(screen.get("_list_scroll"))).contains("No troops match")
	screen.set_element_filter(&"")
	_button(screen, "Remove favorite").pressed.emit()
	assert_str(_labels(screen.get("_list_scroll"))).contains("No troops match")
	_button(screen, "Reset").pressed.emit()
	assert_str(_labels(screen.get("_list_scroll"))).contains("Cinder Ghoul")
	assert_bool(GameState.load_game()).is_true()
	screen.refresh()
	assert_object(_button(screen, "Add to favorites")).is_not_null()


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
