extends GdUnitTestSuite
## The Spire's Trial tab and a Trial fight on the battle screen. Uses a test save.

const TEST_PATH := "user://test_trial.json"


func before_test() -> void:
	GameState.save_path = TEST_PATH
	GameState.new_game()
	GameState.save.cleared[GameState.catalog.spire.unlock_stage.id] = true
	GameState.commit()


func after_test() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()
	Engine.time_scale = 1.0


func test_trial_tab_shows_the_boss_scores_and_challenge() -> void:
	GameState.save.trial_record = 1234
	var runner := scene_runner("res://scenes/spire/spire.tscn")
	(runner.find_child("TrialTab", true, false) as Button).pressed.emit()
	var panel: Node = runner.find_child("TrialPanel", true, false)
	assert_object(panel).is_not_null()
	var record: Label = panel.find_child("Record", true, false).find_child("Value", true, false)
	assert_str(record.text).is_equal("1,234")
	var best: Label = panel.find_child("BestThisWeek", true, false).find_child("Value", true, false)
	assert_str(best.text).is_equal("—")
	assert_object(panel.find_child("Weaknesses", true, false)).is_not_null()
	var challenge: Button = panel.find_child("Challenge", true, false)
	assert_bool(challenge.disabled).is_false()
	challenge.pressed.emit()
	assert_int(GameState.pending_stage.trial_week).is_equal(Ascent.week_now())
	GameState.pending_stage = null
	await runner.simulate_frames(2)


func test_a_trial_fight_records_its_score_and_shows_no_rewards() -> void:
	GameState.pending_stage = Trial.stage_for(GameState.catalog)
	var runner := scene_runner("res://scenes/battle/battle.tscn")
	var battle: BattleScreen = runner.scene()
	battle.battle_seed = 5
	battle.start()
	await runner.simulate_frames(3)
	battle.skip()
	var points := Trial.score(battle.sim.units, battle.sim.events)
	assert_int(GameState.save.trial_best).is_equal(points)
	assert_int(GameState.save.trial_record).is_equal(points)
	assert_int(GameState.save.battles_lost).is_equal(0)
	assert_str(battle.get_node("%ResultTitle").text).is_equal("Trial Over")
	assert_str(battle.get_node("%ResultDetail").text).contains("New all-time record!")
	await runner.simulate_frames(3)
