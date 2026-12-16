extends GdUnitTestSuite

const H := preload("res://tests/scenes/scene_helpers.gd")
const REMATCH_SAVE := "user://test_rematch.json"
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"


func after_test() -> void:
	H.restore_save(REMATCH_SAVE)


func test_misty_ford_defeat_can_rematch_with_a_reviewed_team() -> void:
	H.use_test_save(REMATCH_SAVE)
	var save := GameState.save
	var catalog := GameState.catalog
	for id: StringName in [&"ash_canticle", &"ash_chanter", &"tide_broker"]:
		Upgrades.add_troop(save, id, catalog.balance)
	save.team = [&"ash_canticle", &"ash_chanter", &"tide_broker", &"mist_initiate"]
	var original := save.team.duplicate()
	var stage := catalog.stages[1]
	GameState.pending_stage = stage
	var battle: BattleScreen = auto_free(load(BATTLE_SCENE).instantiate())
	battle.battle_seed = 7
	add_child(battle)
	battle.skip()
	var first_fight := battle.sim
	assert_str(battle.get_node("%ResultTitle").text).is_equal("Defeat")
	assert_str(battle.get_node("%ResultDetail").text).contains("fell first in round")
	var suggest := H.button(battle, "Suggest Team")
	assert_bool(suggest.is_visible_in_tree()).is_true()
	suggest.pressed.emit()
	var dialog := battle.get_node("TeamSuggestion") as ConfirmationDialog
	assert_str(dialog.title).contains(stage.display_name)
	assert_str(dialog.dialog_text).contains("Estimated win chance")
	assert_str(dialog.dialog_text).contains("takes Front")
	assert_array(save.team).is_equal(original)
	dialog.get_cancel_button().pressed.emit()
	await get_tree().process_frame
	assert_array(save.team).is_equal(original)
	assert_bool(battle.sim == first_fight).is_true()

	suggest.pressed.emit()
	dialog = battle.get_node("TeamSuggestion") as ConfirmationDialog
	assert_bool(dialog.get_ok_button().disabled).is_false()
	dialog.get_ok_button().pressed.emit()
	await get_tree().process_frame
	assert_bool(battle.sim != first_fight).is_true()
	assert_bool(battle.stage == stage).is_true()
	assert_bool(battle.get_node("%Results").visible).is_false()
	assert_bool(save.team != original).is_true()
	assert_str(battle.sim.units[0].troop.id).is_equal(save.team[0])
	battle.retreat()
	assert_bool(suggest.visible).is_false()
