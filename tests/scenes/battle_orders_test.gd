extends GdUnitTestSuite
## Giving orders during battle playback, and keeping them in the replay.

const H := preload("res://tests/scenes/scene_helpers.gd")
const TEST_PATH := "user://test_battle_orders.json"
const BATTLE := "res://scenes/battle/battle.tscn"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)
	Engine.time_scale = 1.0


func _log(sim: BattleSim) -> Array:
	return sim.events.map(func(event: BattleEvent) -> String: return str(event))


func test_orders_reshape_the_rest_of_the_battle_and_replay_faithfully() -> void:
	GameState.pending_stage = GameState.catalog.stages[3]
	var runner := scene_runner(BATTLE)
	var battle: BattleScreen = runner.scene()
	var bar: OrderBar = battle.find_child("OrderBar", true, false)
	await runner.simulate_frames(5)
	assert_int(bar.left).is_equal(GameState.catalog.balance.orders_per_battle)
	var before := _log(battle.sim)
	var shown := battle._shown_events

	# Focus Fire waits for an enemy, holds playback, and ignores the player's own troops.
	runner.simulate_key_pressed(KEY_1)
	await runner.simulate_frames(2)
	assert_str(bar.choosing.id).is_equal("focus_fire")
	assert_bool(battle._is_held()).is_true()
	battle._cards[0].pressed.emit()
	assert_object(bar.choosing).is_not_null()
	var foe: BattleUnit = battle.sim.units[-1]
	assert_bool(battle._cards[foe.id].selected).is_true()
	battle._cards[foe.id].pressed.emit()
	assert_object(bar.choosing).is_null()
	assert_int(bar.left).is_equal(1)
	assert_int(battle.sim.orders.size()).is_equal(1)
	assert_array(_log(battle.sim).slice(0, shown)).is_equal(before.slice(0, shown))
	assert_array(_log(battle.sim)).is_not_equal(before)

	# The second order is the last one. A third is refused.
	H.button(bar, "Hold the Line").pressed.emit()
	assert_int(bar.left).is_equal(0)
	assert_bool(H.button(bar, "Press On").disabled).is_true()
	bar.pick(GameState.catalog.order(&"press_on"))
	assert_int(battle.sim.orders.size()).is_equal(2)

	battle.skip()
	assert_bool(bar.visible).is_false()
	var played := _log(battle.sim)
	var saved := PlayerSave.from_dict(JSON.parse_string(JSON.stringify(GameState.save.to_dict())))
	var bundle := BattleHistory.build_replay(saved.battle_history[-1], GameState.catalog)
	assert_int(bundle.orders.size()).is_equal(2)
	await runner.simulate_frames(2)

	GameState.pending_replay = saved.battle_history[-1]
	var replay: BattleScreen = scene_runner(BATTLE).scene()
	assert_bool((replay.find_child("OrderBar", true, false) as Control).visible).is_false()
	assert_array(_log(replay.sim)).is_equal(played)
	replay.skip()


func test_a_falling_enemy_cannot_be_focused() -> void:
	GameState.pending_stage = GameState.catalog.stages[0]
	var runner := scene_runner(BATTLE)
	var battle: BattleScreen = runner.scene()
	battle.battle_seed = 3
	battle.start()
	await runner.simulate_frames(2)
	var foe := battle.sim.units.size() - 1
	battle._turn_bar.mark_dead(foe)
	battle.give_order(GameState.catalog.order(&"focus_fire"), foe)
	assert_array(battle.sim.orders).is_empty()
	battle.skip()


func test_entries_with_broken_orders_are_dropped() -> void:
	GameState.pending_stage = GameState.catalog.stages[0]
	var runner := scene_runner(BATTLE)
	(runner.scene() as BattleScreen).skip()
	var entry: Dictionary = GameState.save.battle_history[-1]
	assert_bool(BattleHistory.is_valid_entry(entry)).is_true()
	for broken: Variant in ["x", [1], [[1, "focus_fire"]], [[1, "focus_fire", 99]]]:
		entry.orders = broken
		assert_bool(BattleHistory.is_valid_entry(entry)).is_false()
	entry.erase("orders")
	assert_bool(BattleHistory.is_valid_entry(entry)).is_true()
	entry.orders = [[1, "focus_fire", -1]]
	assert_dict(BattleHistory.build_replay(entry, GameState.catalog)).is_empty()
