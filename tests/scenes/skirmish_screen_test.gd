extends GdUnitTestSuite
## Practice Skirmish sandbox tab inside Rival Duels.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_skirmish.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	GameState.pending_replay = {}
	GameState.replay_return_screen = ""
	GameState.pending_duel_tab = -1
	H.restore_save(TEST_PATH)
	Engine.time_scale = 1.0


func test_practice_tab_runs_simulation_and_launches_zero_stakes_fight() -> void:
	# Practice tab works even while Daily Rivals are still locked.
	var runner := scene_runner("res://scenes/duel/duel.tscn")
	(runner.find_child("PracticeTab", true, false) as Button).pressed.emit()
	var panel: Node = runner.find_child("SkirmishPanel", true, false)
	assert_object(panel).is_not_null()

	var sim_btn: Button = panel.find_child("SimButton", true, false)
	sim_btn.pressed.emit()
	var sim_lbl: Label = panel.find_child("SimResult", true, false)
	assert_str(sim_lbl.text).contains("Win rate:")

	var fight_btn: Button = panel.find_child("FightSkirmish", true, false)
	fight_btn.pressed.emit()
	assert_bool(GameState.pending_replay.is_empty()).is_false()
	assert_str(String(GameState.pending_replay.mode)).is_equal("skirmish")
	var entry := GameState.pending_replay
	GameState.pending_replay = {}
	await runner.simulate_frames(2)

	var wins_before := GameState.save.battles_won
	var used_before := GameState.save.duel_used
	GameState.pending_replay = entry
	var battle_runner := scene_runner("res://scenes/battle/battle.tscn")
	var battle: BattleScreen = battle_runner.scene()
	assert_str(battle.get_node("%StageLabel").text).contains("SKIRMISH")
	await battle_runner.simulate_frames(2)
	battle.skip()
	assert_int(GameState.save.battles_won).is_equal(wins_before)
	assert_int(GameState.save.duel_used).is_equal(used_before)
	await battle_runner.simulate_frames(2)
