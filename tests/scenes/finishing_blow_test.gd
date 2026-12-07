extends GdUnitTestSuite
## The finishing blow on the knockout that ends a battle (Update 040). Uses a test save.

const F := preload("res://tests/battle/troop_factory.gd")
const TEST_PATH := "user://test_finishing_blow.json"


func before_test() -> void:
	GameState.save_path = TEST_PATH
	GameState.new_game()


func after_test() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()
	Engine.time_scale = 1.0


func _sim(attacker_atk: int, defender_hp: int) -> BattleSim:
	var attackers: Array[TroopData] = [F.troop(&"hero", 120, attacker_atk), null, null, null]
	var defenders: Array[TroopData] = [
		F.troop(&"foe_a", 90, 10, defender_hp), F.troop(&"foe_b", 80, 10, defender_hp), null, null
	]
	var sim := BattleSim.new(attackers, defenders, 1)
	sim.run()
	return sim


func test_final_death_is_the_last_knockout_of_a_wipe() -> void:
	var sim := _sim(400, 300)
	assert_int(sim.winner).is_equal(BattleSim.ATTACKER)
	var final := FinishingBlow.final_death(sim.units, sim.events)
	assert_object(final).is_not_null()
	var deaths := sim.events.filter(
		func(e: BattleEvent) -> bool: return e.type == BattleEvent.Type.DEATH
	)
	assert_object(final).is_same(deaths[-1])


func test_no_finishing_blow_when_the_round_cap_ends_the_battle() -> void:
	var sim := _sim(1, 100000)
	assert_int(sim.winner).is_equal(BattleSim.DEFENDER)
	assert_object(FinishingBlow.final_death(sim.units, sim.events)).is_null()


func test_play_stamps_the_outcome_and_reduce_effects_keeps_it_calm() -> void:
	var overlay := Control.new()
	overlay.size = Vector2(1280, 720)
	add_child(overlay)
	var card := Control.new()
	card.size = Vector2(150, 210)
	overlay.add_child(card)
	var wait := FinishingBlow.new().play(overlay, card, BattleSim.ATTACKER)
	assert_float(wait).is_equal(FinishingBlow.DURATION)
	var blow: Node = overlay.find_child("FinishingBlow", false, false)
	assert_str((blow.find_child("Stamp", false, false) as Label).text).is_equal("FINISH!")
	assert_int(blow.find_children("*", "Polygon2D", false, false).size()).is_equal(
		FinishingBlow.SHARDS
	)
	blow.free()
	GameState.save.reduce_effects = true
	FinishingBlow.new().play(overlay, card, BattleSim.DEFENDER)
	blow = overlay.find_child("FinishingBlow", false, false)
	assert_str((blow.find_child("Stamp", false, false) as Label).text).is_equal("FALLEN")
	assert_array(blow.find_children("*", "Polygon2D", false, false)).is_empty()
	overlay.free()
