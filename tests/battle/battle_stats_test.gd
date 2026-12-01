extends GdUnitTestSuite

const F := preload("res://tests/battle/troop_factory.gd")


## Units 0 and 1 attack, 2 and 3 defend.
func _units() -> Array[BattleUnit]:
	var units: Array[BattleUnit] = []
	for i in 4:
		var side := BattleSim.ATTACKER if i < 2 else BattleSim.DEFENDER
		units.append(BattleUnit.new(i, side, i % 2, F.troop(StringName("u%d" % i))))
	return units


func _event(type: BattleEvent.Type, actor: int, target: int, amount := 0) -> BattleEvent:
	var event := BattleEvent.new(type, 1)
	event.actor = actor
	event.target = target
	event.amount = amount
	return event


func _log(events: Array) -> Array[BattleEvent]:
	var result: Array[BattleEvent] = []
	result.assign(events)
	return result


func test_totals_damage_healing_and_taken() -> void:
	var events := _log(
		[
			_event(BattleEvent.Type.DAMAGE, 0, 2, 120),
			_event(BattleEvent.Type.DAMAGE, 0, 3, 30),
			_event(BattleEvent.Type.DAMAGE, 2, 1, 50),
			_event(BattleEvent.Type.HEAL, 1, 1, 40),
		]
	)
	var stats := BattleStats.new(_units(), events)
	assert_int(stats.damage[0]).is_equal(150)
	assert_int(stats.damage[2]).is_equal(50)
	assert_int(stats.taken[1]).is_equal(50)
	assert_int(stats.taken[2]).is_equal(120)
	assert_int(stats.healing[1]).is_equal(40)
	assert_int(stats.damage[1]).is_equal(0)


func test_friendly_damage_is_not_counted_as_dealt() -> void:
	var stats := BattleStats.new(_units(), _log([_event(BattleEvent.Type.DAMAGE, 0, 1, 70)]))
	assert_int(stats.damage[0]).is_equal(0)
	assert_int(stats.taken[1]).is_equal(70)


func test_ko_goes_to_the_last_hit_including_burn() -> void:
	var events := _log(
		[
			_event(BattleEvent.Type.DAMAGE, 1, 2, 10),
			_event(BattleEvent.Type.DAMAGE, 0, 2, 90),
			_event(BattleEvent.Type.DEATH, -1, 2),
			_event(BattleEvent.Type.DAMAGE, 1, 3, 5),
			_event(BattleEvent.Type.DEATH, -1, 3),
		]
	)
	var stats := BattleStats.new(_units(), events)
	assert_int(stats.kos[0]).is_equal(1)
	assert_int(stats.kos[1]).is_equal(1)


func test_self_inflicted_fatal_damage_does_not_credit_an_earlier_enemy_hit() -> void:
	var events := _log(
		[
			_event(BattleEvent.Type.DAMAGE, 0, 2, 10),
			_event(BattleEvent.Type.DAMAGE, 2, 2, 90),
			_event(BattleEvent.Type.DEATH, -1, 2),
		]
	)
	var stats := BattleStats.new(_units(), events)
	assert_int(stats.kos[0]).is_equal(0)
	assert_int(stats.kos[2]).is_equal(0)


func test_mvp_is_top_damage_plus_healing_on_a_side() -> void:
	var events := _log(
		[
			_event(BattleEvent.Type.DAMAGE, 0, 2, 100),
			_event(BattleEvent.Type.HEAL, 1, 0, 60),
			_event(BattleEvent.Type.DAMAGE, 1, 2, 50),
			_event(BattleEvent.Type.DAMAGE, 3, 0, 500),
		]
	)
	var stats := BattleStats.new(_units(), events)
	assert_int(stats.mvp(BattleSim.ATTACKER)).is_equal(1)
	assert_int(stats.mvp(BattleSim.DEFENDER)).is_equal(3)


func test_no_mvp_when_a_side_did_nothing() -> void:
	var stats := BattleStats.new(_units(), _log([]))
	assert_int(stats.mvp(BattleSim.ATTACKER)).is_equal(-1)


func test_matches_a_real_battle_log() -> void:
	var attackers := F.team([F.troop(&"a0", 120, 150, 900), F.troop(&"a1", 90, 110, 900)])
	var defenders := F.team([F.troop(&"d0", 100, 130, 900), F.troop(&"d1", 80, 100, 900)])
	var sim := BattleSim.new(attackers, defenders, 7)
	var events := sim.run()
	var stats := BattleStats.new(sim.units, events)
	var dealt := 0
	var deaths := 0
	for event in events:
		if event.type == BattleEvent.Type.DAMAGE:
			dealt += event.amount
		elif event.type == BattleEvent.Type.DEATH:
			deaths += 1
	var total := 0
	var total_kos := 0
	for unit in sim.units:
		total += stats.damage[unit.id]
		total_kos += stats.kos[unit.id]
	assert_int(total).is_equal(dealt)
	assert_int(total_kos).is_equal(deaths)
	assert_int(stats.mvp(sim.winner)).is_not_equal(-1)


func _named_units() -> Array[BattleUnit]:
	var units := _units()
	for i in units.size():
		units[i].troop.display_name = ["Ash", "Bryn", "Cole", "Dara"][i]
	return units


func test_report_has_one_line_per_unit_on_the_side_in_order() -> void:
	var events := _log(
		[
			_event(BattleEvent.Type.DAMAGE, 0, 2, 120),
			_event(BattleEvent.Type.DEATH, -1, 2),
			_event(BattleEvent.Type.DAMAGE, 2, 1, 50),
			_event(BattleEvent.Type.HEAL, 1, 1, 40),
		]
	)
	var lines := BattleStats.new(_named_units(), events).report(BattleSim.ATTACKER)
	assert_array(lines).is_equal(
		["Ash: 120 damage · 1 KO", "Bryn: 40 healed · took 50"] as PackedStringArray
	)


func test_report_marks_fallen_units_and_idle_ones() -> void:
	var units := _named_units()
	units[1].hp = 0
	var events := _log([_event(BattleEvent.Type.DAMAGE, 2, 1, 1000)])
	var lines := BattleStats.new(units, events).report(BattleSim.ATTACKER)
	assert_str(lines[0]).is_equal("Ash: did nothing")
	assert_str(lines[1]).is_equal("Bryn: took 1000 · down")


func test_report_pluralizes_kos() -> void:
	var events := _log(
		[
			_event(BattleEvent.Type.DAMAGE, 0, 2, 5),
			_event(BattleEvent.Type.DEATH, -1, 2),
			_event(BattleEvent.Type.DAMAGE, 0, 3, 5),
			_event(BattleEvent.Type.DEATH, -1, 3),
		]
	)
	var lines := BattleStats.new(_named_units(), events).report(BattleSim.ATTACKER)
	assert_str(lines[0]).is_equal("Ash: 10 damage · 2 KOs")


func test_hp_left_is_the_sides_remaining_share_of_max_hp() -> void:
	var units := _units()
	units[2].hp = 0
	units[3].hp = roundi(units[3].max_hp * 0.5)
	assert_float(BattleStats.hp_left(units, BattleSim.DEFENDER)).is_equal_approx(0.25, 0.0001)
	assert_float(BattleStats.hp_left(units, BattleSim.ATTACKER)).is_equal_approx(1.0, 0.0001)


func test_hp_left_is_zero_for_an_empty_side() -> void:
	var units: Array[BattleUnit] = []
	assert_float(BattleStats.hp_left(units, BattleSim.DEFENDER)).is_equal(0.0)
