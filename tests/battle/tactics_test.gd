extends GdUnitTestSuite

const F := preload("res://tests/battle/troop_factory.gd")

var _units: Array[BattleUnit] = []


## Unit 0 is the actor (side 0). Units 1-4 are enemies in slots Front, Mid A, Mid B, Back.
func before_test() -> void:
	_units = [BattleUnit.new(0, 0, 0, F.troop(&"me"))]
	for slot in 4:
		_units.append(BattleUnit.new(slot + 1, 1, slot, F.troop(&"foe")))


func _pick(tactic: StringName, battle_seed := 1) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = battle_seed
	var skill := F.skill(&"s")
	var result: Array[int] = []
	for unit in Targeting.pick(skill, _units[0], _units, rng, null, tactic):
		result.append(unit.id)
	return result


func test_vanguard_is_the_default_and_hits_the_front() -> void:
	assert_array(_pick(&"")).is_equal([1])


func test_execute_hits_the_lowest_hp_percentage() -> void:
	_units[3].hp = 300
	_units[2].hp = 600
	assert_array(_pick(&"execute")).is_equal([3])
	_units[3].hp = 0
	assert_array(_pick(&"execute")).is_equal([3 - 1])


func test_raid_hits_the_rearmost_living_row() -> void:
	for battle_seed in 10:
		assert_array(_pick(&"raid", battle_seed)).is_equal([4])
	_units[4].hp = 0
	var middles := {}
	for battle_seed in 20:
		middles[_pick(&"raid", battle_seed)[0]] = true
	assert_array(middles.keys()).contains_exactly_in_any_order([2, 3])


func test_tactics_only_steer_single_target_skills() -> void:
	var rng := RandomNumberGenerator.new()
	var all_enemies := F.skill(&"aoe", 0, 1.0, SkillData.TargetType.ALL_ENEMIES)
	assert_int(Targeting.pick(all_enemies, _units[0], _units, rng, null, &"raid").size()).is_equal(
		4
	)


func _first_hit(events: Array[BattleEvent], actor: int) -> BattleEvent:
	for event in events:
		if event.type == BattleEvent.Type.DAMAGE and event.actor == actor:
			return event
	return null


func test_the_attackers_tactic_costs_damage_and_the_defender_ignores_it() -> void:
	var balance: BalanceData = load("res://data/balance.tres")
	var attackers: Array[TroopData] = [F.troop(&"a", 100, 200, 5000)]
	var defenders: Array[TroopData] = [F.troop(&"d", 50, 100, 5000)]
	var plain := BattleSim.new(attackers, defenders, 3, balance).run()
	var costly_sim := BattleSim.new(attackers, defenders, 3, balance)
	costly_sim.tactic = &"execute"
	var costly := costly_sim.run()
	assert_int(_first_hit(costly, 0).amount).is_less(_first_hit(plain, 0).amount)
	# Same seed, same unit: the defender's hit is unchanged by the attacker's tactic.
	assert_int(_first_hit(costly, 1).amount).is_equal(_first_hit(plain, 1).amount)


func test_tactic_round_trips_through_the_save_and_unknown_ids_fall_back() -> void:
	var catalog := Catalog.load_default()
	var save := PlayerSave.fresh(catalog)
	save.tactic = &"raid"
	assert_str(PlayerSave.from_dict(save.to_dict()).tactic).is_equal(&"raid")
	var bad := save.to_dict()
	bad["tactic"] = "nonsense"
	assert_str(PlayerSave.from_dict(bad).tactic).is_equal(&"")
	bad.erase("tactic")
	assert_str(PlayerSave.from_dict(bad).tactic).is_equal(&"")
