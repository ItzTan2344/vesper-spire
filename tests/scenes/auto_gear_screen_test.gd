extends GdUnitTestSuite
## Auto-Gear and Undo on the Team screen. Uses a test save.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_auto_gear.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)


func test_auto_gear_equips_reports_gains_and_undoes() -> void:
	var save := GameState.save
	var front: StringName = save.team[0]
	var old := save.add_gear(&"weapon_t1")
	Upgrades.equip(save, front, old, GameState.catalog)
	var better := save.add_gear(&"weapon_t3")
	GameState.commit()
	var runner := scene_runner("res://scenes/team/team.tscn")
	var screen: Node = runner.scene()
	H.button_starting(screen, "Setup").pressed.emit()
	var undo: Button = screen.find_child("UndoGear", true, false)
	assert_bool(undo.disabled).is_true()
	(screen.find_child("AutoGear", true, false) as Button).pressed.emit()
	assert_str(save.gear_owner(better)).is_not_empty()
	var note: Label = screen.find_child("GearNote", true, false)
	assert_str(note.text).contains("ATK")
	screen.auto_gear()
	assert_bool((screen.find_child("UndoGear", true, false) as Button).disabled).is_false()
	(screen.find_child("UndoGear", true, false) as Button).pressed.emit()
	assert_str(save.gear_owner(old)).is_equal(front)
	assert_str(save.gear_owner(better)).is_empty()
	assert_bool((screen.find_child("UndoGear", true, false) as Button).disabled).is_true()


func test_auto_gear_says_so_when_nothing_changes() -> void:
	var runner := scene_runner("res://scenes/team/team.tscn")
	var screen: Node = runner.scene()
	H.button_starting(screen, "Setup").pressed.emit()
	(screen.find_child("AutoGear", true, false) as Button).pressed.emit()
	var note: Label = screen.find_child("GearNote", true, false)
	assert_str(note.text).contains("already")


func test_changing_the_team_drops_the_undo() -> void:
	GameState.save.add_gear(&"weapon_t2")
	GameState.commit()
	var runner := scene_runner("res://scenes/team/team.tscn")
	var screen: Node = runner.scene()
	H.button_starting(screen, "Setup").pressed.emit()
	screen.auto_gear()
	assert_bool((screen.find_child("UndoGear", true, false) as Button).disabled).is_false()
	screen.set_slot(1, &"")
	assert_bool((screen.find_child("UndoGear", true, false) as Button).disabled).is_true()
	assert_object(screen.find_child("GearNote", true, false)).is_null()
