extends GdUnitTestSuite
## Stage medal display tests. GameState is pointed at a test save, never the real one.

const H := preload("res://tests/scenes/scene_helpers.gd")
const TEST_PATH := "user://test_medals.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	GameState.pending_stage = null
	H.restore_save(TEST_PATH)


func test_a_campaign_win_records_and_shows_its_medals() -> void:
	for owned: PlayerSave.OwnedTroop in GameState.save.troops.values():
		owned.level = 60
	var stage := GameState.catalog.stages[0]
	GameState.pending_stage = stage
	var battle: BattleScreen = scene_runner("res://scenes/battle/battle.tscn").scene()
	battle.skip()
	assert_int(battle.sim.winner).is_equal(BattleSim.ATTACKER)
	assert_int(Medals.total(GameState.save)).is_greater(0)
	assert_object(battle.find_child("MedalChips", true, false)).is_not_null()
	var stages := scene_runner("res://scenes/stages/stages.tscn").scene()
	assert_object(stages.find_child("MedalPips", true, false)).is_not_null()
	stages.call("preview", stage)
	assert_object(stages.get("_preview").find_child("MedalChecklist", true, false)).is_not_null()
