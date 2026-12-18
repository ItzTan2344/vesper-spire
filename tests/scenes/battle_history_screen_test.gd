extends GdUnitTestSuite
## Battle History tab in Index and rewatching a recorded fight without mutating the save.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_battle_history.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	GameState.pending_replay = {}
	GameState.replay_return_screen = ""
	GameState.pending_index_tab = -1
	H.restore_save(TEST_PATH)
	Engine.time_scale = 1.0


func test_finishing_a_stage_records_history_and_replays_without_mutating_save() -> void:
	GameState.pending_stage = GameState.catalog.stages[0]
	var runner := scene_runner("res://scenes/battle/battle.tscn")
	var battle: BattleScreen = runner.scene()
	battle.battle_seed = 11
	battle.start()
	await runner.simulate_frames(2)
	battle.skip()
	assert_int(GameState.save.battle_history.size()).is_equal(1)
	var wins_before := GameState.save.battles_won
	var losses_before := GameState.save.battles_lost
	var gold_before := GameState.save.gold

	# Rewatch from the Index History tab.
	GameState.pending_index_tab = 6
	var index_runner := scene_runner("res://scenes/index/index.tscn")
	var watch_btn: Button = index_runner.find_child("Watch_0", true, false)
	assert_object(watch_btn).is_not_null()
	watch_btn.pressed.emit()
	assert_bool(GameState.pending_replay.is_empty()).is_false()
	var saved_replay := GameState.pending_replay
	GameState.pending_replay = {}
	await index_runner.simulate_frames(2)

	GameState.pending_replay = saved_replay
	var replay_runner := scene_runner("res://scenes/battle/battle.tscn")
	var replay: BattleScreen = replay_runner.scene()
	assert_str(replay.get_node("%StageLabel").text).contains("REPLAY")
	assert_str(replay.get_node("%RetreatButton").text).is_equal("Exit")
	await replay_runner.simulate_frames(2)
	replay.skip()
	assert_int(GameState.save.battle_history.size()).is_equal(1)
	assert_int(GameState.save.battles_won).is_equal(wins_before)
	assert_int(GameState.save.battles_lost).is_equal(losses_before)
	assert_int(GameState.save.gold).is_equal(gold_before)
	assert_bool(replay.get_node("%RewardsCard").visible).is_false()
	await replay_runner.simulate_frames(2)


func test_ascent_defeat_records_boons_before_the_run_ends() -> void:
	var save := GameState.save
	Ascent.start(save, 11)
	var boon := String(GameState.catalog.boons[0].id)
	save.ascent_boons.append(boon)
	GameState.pending_stage = Ascent.stage(save, GameState.catalog)
	var runner := scene_runner("res://scenes/battle/battle.tscn")
	var battle: BattleScreen = runner.scene()
	battle.start()
	battle._show_result(BattleSim.DEFENDER)
	assert_bool(Ascent.is_running(save)).is_false()
	assert_array(save.battle_history.back().boons).contains_exactly([boon])
