extends GdUnitTestSuite
## Rival Duels screen tests. GameState is pointed at a test save, never the real one.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_duel.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)


func _unlock() -> void:
	var balance := GameState.catalog.balance
	for stage in GameState.catalog.stages.slice(0, balance.duel_unlock_cleared):
		GameState.save.cleared[stage.id] = true
	GameState.commit()


func test_locked_until_enough_stages_are_cleared() -> void:
	var runner := scene_runner("res://scenes/duel/duel.tscn")
	assert_object(runner.scene().find_child("Sealed", true, false)).is_not_null()
	assert_object(runner.scene().find_child("Rival1", true, false)).is_null()


func test_lists_five_rivals_and_fighting_spends_an_attempt() -> void:
	_unlock()
	var runner := scene_runner("res://scenes/duel/duel.tscn")
	for slot in range(1, Duel.SLOTS + 1):
		assert_object(runner.scene().find_child("Rival%d" % slot, true, false)).is_not_null()
	var attempts := GameState.catalog.balance.duel_attempts
	var button: Button = runner.scene().find_child("Fight1", true, false)
	assert_bool(button.disabled).is_false()
	runner.scene().fight(Duel.rival(GameState.save, GameState.catalog, GameState.save.duel_day, 1))
	assert_int(GameState.save.duel_used).is_equal(1)
	assert_int(Duel.attempts_left(GameState.save, GameState.catalog.balance)).is_equal(attempts - 1)
	assert_object(GameState.pending_stage).is_not_null()
	GameState.pending_stage = null


func test_one_candle_burns_for_each_duel_left() -> void:
	_unlock()
	GameState.save.duel_used = 2
	GameState.commit()
	var screen: Node = scene_runner("res://scenes/duel/duel.tscn").scene()
	var lit := 0
	for candle: Candle in screen.find_child("Candles", true, false).get_children():
		lit += int(candle.lit)
	assert_int(lit).is_equal(Duel.attempts_left(GameState.save, GameState.catalog.balance))


func test_the_rarest_troop_leads_the_banner() -> void:
	var team: Array[TroopData] = [null]
	for rarity: StringName in [&"rare", &"legendary", &"legendary", &"common"]:
		var troop := TroopData.new()
		troop.rarity = rarity
		team.append(troop)
	assert_object((load("res://scenes/duel/duel.gd") as GDScript).lead(team)).is_same(team[2])


func test_a_beaten_rival_is_closed_for_the_day() -> void:
	_unlock()
	var stage := Duel.rival(GameState.save, GameState.catalog, GameState.save.duel_day, 1)
	Duel.resolve(GameState.save, stage, true, GameState.catalog)
	GameState.commit()
	var runner := scene_runner("res://scenes/duel/duel.tscn")
	var button: Button = runner.scene().find_child("Fight1", true, false)
	assert_bool(button.disabled).is_true()
	assert_str(button.text).is_equal("Defeated")


func test_a_duel_in_the_battle_screen_pays_rating_and_offers_no_retry() -> void:
	_unlock()
	var stage := Duel.rival(GameState.save, GameState.catalog, GameState.save.duel_day, 1)
	stage.level = 1
	GameState.pending_stage = stage
	var runner := scene_runner("res://scenes/battle/battle.tscn")
	var battle: BattleScreen = runner.scene()
	battle.battle_seed = 7
	battle.start()
	await runner.simulate_frames(3)
	battle.skip()
	var won := battle.sim.winner == BattleSim.ATTACKER
	assert_int(GameState.save.duel_beaten.size()).is_equal(1 if won else 0)
	assert_bool(GameState.save.duel_rating > 0).is_equal(won)
	assert_bool(_visible_button(battle, "Retry")).is_false()
	await runner.simulate_frames(3)


func _visible_button(node: Node, text: String) -> bool:
	for candidate: Button in node.find_children("*", "Button", true, false):
		if candidate.text == text and candidate.is_visible_in_tree():
			return true
	return false
