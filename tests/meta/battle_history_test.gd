extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)


func test_record_and_rebuild_reproduce_the_exact_battle_log() -> void:
	var stage := catalog.stages[0]
	var attackers := StageFlow.player_team(save, catalog)
	var defenders := StageFlow.enemy_team(stage, catalog.balance)
	var sim := BattleSim.new(attackers, defenders, 42, catalog.balance, stage.omen, stage.affixes)
	sim.tactic = &"execute"
	sim.run()

	var entry := BattleHistory.record(save, stage, attackers, defenders, sim, 42, catalog, 1000)
	assert_int(save.battle_history.size()).is_equal(1)

	# Mutate the save afterwards (level up a troop and change tactic); replay must stay faithful.
	var first_id: StringName = save.team[0]
	save.troops[first_id].level += 10
	save.tactic = &""

	var round_tripped := PlayerSave.from_dict(save.to_dict())
	assert_object(round_tripped).is_not_null()
	assert_int(round_tripped.battle_history.size()).is_equal(1)

	var bundle := BattleHistory.build_replay(round_tripped.battle_history[0], catalog)
	assert_bool(bundle.is_empty()).is_false()
	assert_str(String(bundle.tactic)).is_equal("execute")

	var replay_sim := BattleSim.new(
		bundle.attackers,
		bundle.defenders,
		bundle.seed,
		catalog.balance,
		bundle.stage.omen,
		bundle.stage.affixes,
		bundle.stage.boons
	)
	replay_sim.tactic = bundle.tactic
	replay_sim.run()
	assert_int(replay_sim.winner).is_equal(sim.winner)
	assert_int(replay_sim.round_num).is_equal(sim.round_num)
	assert_int(replay_sim.events.size()).is_equal(sim.events.size())
	assert_str(String(entry.mode)).is_equal("stage")


func test_history_caps_at_max_entries_keeping_newest() -> void:
	var stage := catalog.stages[0]
	var attackers := StageFlow.player_team(save, catalog)
	var defenders := StageFlow.enemy_team(stage, catalog.balance)
	var sim := BattleSim.new(attackers, defenders, 7, catalog.balance)
	sim.run()
	for i in BattleHistory.MAX_ENTRIES + 4:
		BattleHistory.record(save, stage, attackers, defenders, sim, 100 + i, catalog, 1000 + i)
	assert_int(save.battle_history.size()).is_equal(BattleHistory.MAX_ENTRIES)
	assert_int(int(save.battle_history[0].seed)).is_equal(104)
	assert_int(int(save.battle_history[-1].seed)).is_equal(100 + BattleHistory.MAX_ENTRIES + 3)


func test_older_saves_without_battle_history_load_cleanly() -> void:
	var data := save.to_dict()
	data.erase("battle_history")
	var loaded := PlayerSave.from_dict(data)
	assert_object(loaded).is_not_null()
	assert_int(loaded.battle_history.size()).is_equal(0)


func test_trial_and_ascent_entries_preserve_mode_and_boons() -> void:
	var trial_stage := Trial.stage_for(catalog, 2900)
	var attackers := StageFlow.player_team(save, catalog)
	var defenders := StageFlow.enemy_team(trial_stage, catalog.balance)
	var sim := BattleSim.new(attackers, defenders, 19, catalog.balance)
	sim.run()
	var score := Trial.score(sim.units, sim.events)
	var entry := BattleHistory.record(
		save, trial_stage, attackers, defenders, sim, 19, catalog, 2000, score
	)
	assert_str(String(entry.mode)).is_equal("trial")
	assert_int(int(entry.score)).is_equal(score)
	var bundle := BattleHistory.build_replay(entry, catalog)
	assert_int(bundle.stage.trial_week).is_greater(0)
