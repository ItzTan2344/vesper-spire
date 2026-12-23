extends GdUnitTestSuite
## Battle orders: they land before a chosen turn and never change what came before it.

const F := preload("res://tests/battle/troop_factory.gd")

var catalog := Catalog.load_default()


func _sim(orders: Array[Dictionary] = [], battle_seed := 5) -> BattleSim:
	var allies: Array[TroopData] = [F.troop(&"a", 120, 100, 3000), F.troop(&"b", 110, 100, 3000)]
	allies[0].skill_1 = F.skill(&"nuke", 4, 2.0)
	var foes: Array[TroopData] = [
		F.troop(&"tank", 90, 60, 3000), null, null, F.troop(&"mage", 80, 60, 900)
	]
	var sim := BattleSim.new(allies, foes, battle_seed)
	sim.orders = orders
	sim.run()
	return sim


func _given(id: StringName, turn: int, target := -1) -> Array[Dictionary]:
	return [{"turn": turn, "order": catalog.order(id), "target": target}]


func _index_of(sim: BattleSim, type: BattleEvent.Type) -> int:
	for i in sim.events.size():
		if sim.events[i].type == type:
			return i
	return -1


func test_every_order_keeps_the_events_before_it() -> void:
	var plain := _sim()
	for order in catalog.orders:
		var sim := _sim(_given(order.id, 6, 3 if order.needs_target() else -1))
		var at := _index_of(sim, BattleEvent.Type.ORDER_GIVEN)
		assert_int(at).is_greater(0)
		for i in at:
			assert_str(str(sim.events[i])).is_equal(str(plain.events[i]))
		assert_int(sim.events[at + 1].type).is_not_equal(BattleEvent.Type.ORDER_GIVEN)


func test_focus_fire_reaches_past_the_front_until_it_runs_out() -> void:
	var sim := _sim(_given(&"focus_fire", 1, 3))
	var focused := catalog.order(&"focus_fire")
	for event in sim.events:
		if event.type != BattleEvent.Type.SKILL_USED or event.actor > 1:
			continue
		var on_focus := event.round_num <= focused.focus_rounds and sim.units[3].troop.id == &"mage"
		if not on_focus:
			break
		assert_array(event.targets).is_equal([3])
	# Nothing shields the back row once the front has fallen, so the penalty goes away.
	sim.focus = sim.units[3]
	sim._focus_mult = 0.5
	sim.units[2].hp = 1
	assert_float(sim._focus_mult_now()).is_equal(0.5)
	sim.units[2].hp = 0
	assert_float(sim._focus_mult_now()).is_equal(1.0)


func test_hold_the_line_and_press_on_help_only_the_player() -> void:
	var held := _sim(_given(&"hold_the_line", 1))
	var buffed: Array[int] = []
	for event in held.events:
		if event.type == BattleEvent.Type.STATUS_APPLIED:
			buffed.append(event.target)
	assert_array(buffed).is_equal([0, 1])

	# The nuke has a 4-turn cooldown, so its second cast comes one round sooner.
	assert_int(_second_nuke(_sim(_given(&"press_on", 5)))).is_equal(_second_nuke(_sim()) - 1)


func _second_nuke(sim: BattleSim) -> int:
	var seen := 0
	for event in sim.events:
		if event.type == BattleEvent.Type.SKILL_USED and event.skill_id == &"nuke":
			seen += 1
			if seen == 2:
				return event.round_num
	return -1
