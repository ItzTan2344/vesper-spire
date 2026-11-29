extends GdUnitTestSuite

const F := preload("res://tests/battle/troop_factory.gd")


func _tied_battle(battle_seed: int) -> BattleSim:
	var attackers := F.team([F.troop(&"a0", 100, 1, 99999), F.troop(&"a1", 100, 1, 99999)])
	var defenders := F.team([F.troop(&"d0", 100, 1, 99999), F.troop(&"d1", 100, 1, 99999)])
	return BattleSim.new(attackers, defenders, battle_seed)


func test_faster_troops_act_first() -> void:
	var attackers := F.team([F.troop(&"slow", 50), F.troop(&"fastest", 200)])
	var defenders := F.team([F.troop(&"fast", 120), F.troop(&"mid", 80)])
	var events := BattleSim.new(attackers, defenders, 1).run()
	assert_array(F.turn_actors(events, 1)).is_equal([1, 2, 3, 0])


func test_same_seed_gives_same_tie_order() -> void:
	var first := F.turn_actors(_tied_battle(42).run())
	var second := F.turn_actors(_tied_battle(42).run())
	assert_array(first).is_equal(second)


func test_tie_order_depends_on_seed() -> void:
	var first_actors := {}
	for battle_seed in 50:
		first_actors[F.turn_actors(_tied_battle(battle_seed).run(), 1)[0]] = true
	assert_array(first_actors.keys()).contains_exactly_in_any_order([0, 1, 2, 3])


func test_ties_are_rerolled_every_round() -> void:
	var events := _tied_battle(7).run()
	var orders := {}
	for round_num in range(1, 6):
		orders[F.turn_actors(events, round_num)] = true
	assert_int(orders.size()).is_greater(1)


func test_dead_troops_do_not_act() -> void:
	var attackers := F.team([F.troop(&"killer", 200, 5000)])
	var defenders := F.team([F.troop(&"victim", 100, 100, 100), F.troop(&"tank", 50, 1, 99999)])
	var events := BattleSim.new(attackers, defenders, 1).run()
	assert_bool(F.turn_actors(events).has(1)).is_false()
