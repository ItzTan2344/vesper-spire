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


func test_comparison_shows_both_troops_with_equipped_gear() -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var blade := save.add_gear(&"weapon_t1")
	Upgrades.equip(save, &"mist_initiate", blade, catalog)
	var level_one_atk: int = catalog.troops[&"mist_initiate"].base_stats.atk
	var blade_atk: int = catalog.gear[&"weapon_t1"].stats.atk
	var source_atk: int = catalog.troops[&"cinder_ghoul"].base_stats.atk
	var screen: Node = scene_runner(TROOPS_SCENE).scene()
	screen.select(&"cinder_ghoul")
	var compare := _button(screen, "Compare stats")
	assert_object(compare).is_not_null()
	if not compare:
		return
	compare.pressed.emit()
	var dialog: AcceptDialog = screen.find_child("TroopComparison", true, false)
	assert_bool(dialog.visible).is_true()
	var picker: OptionButton = dialog.find_child("CompareWith", true, false)
	var mist_index := -1
	for index in picker.item_count:
		if picker.get_item_metadata(index) == &"mist_initiate":
			mist_index = index
	assert_int(mist_index).is_greater_equal(0)
	if mist_index < 0:
		return
	picker.select(mist_index)
	picker.item_selected.emit(mist_index)
	var comparison := _labels(dialog)
	assert_str(comparison).contains("Hollowborn Cinder Ghoul")
	assert_str(comparison).contains("Veil Mist Initiate")
	assert_str(comparison).contains("ATK\n%d\n%d" % [source_atk, level_one_atk + blade_atk])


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
