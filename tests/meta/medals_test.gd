extends GdUnitTestSuite

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = PlayerSave.new()


## A finished win for `ids`, each owned at `level`.
func _win(ids: Array, level := 1, rounds := 5) -> BattleSim:
	var team: Array[TroopData] = []
	for id: StringName in ids:
		save.troops[id] = PlayerSave.OwnedTroop.new()
		save.troops[id].level = level
		team.append(catalog.troops[id])
	var foes: Array[TroopData] = [catalog.troops[&"ash_acolyte"]]
	var sim := BattleSim.new(team, foes, 1, catalog.balance)
	sim.winner = BattleSim.ATTACKER
	sim.round_num = rounds
	return sim


func _medal(id: StringName) -> MedalData:
	for medal in catalog.medals:
		if medal.id == id:
			return medal
	return null


func test_each_stage_has_two_shared_medals_and_one_challenge() -> void:
	for stage in catalog.stages:
		var medals := Medals.for_stage(stage, catalog)
		assert_int(medals.size()).is_equal(3)
		(
			assert_array(medals.map(func(m: MedalData) -> bool: return m.every_stage))
			. is_equal([true, true, false])
		)
	assert_array(Medals.for_stage(StageData.new(), catalog)).is_empty()


func test_each_goal_is_judged_by_its_own_rule() -> void:
	var stage := catalog.stages[3]
	var mixed := [&"ash_cantor", &"ash_acolyte", &"tide_gunner", &"solenne"]
	var kin := [&"ash_cantor", &"ash_acolyte", &"ash_chanter"]
	var cases := [
		[&"unbroken", _win(mixed), true],
		[&"swift", _win(mixed, 1, 8), true],
		[&"swift", _win(mixed, 1, 9), false],
		[&"kinship", _win(mixed), false],
		[&"kinship", _win(kin), true],
		[&"humble", _win(mixed), false],
		[&"humble", _win(kin), true],
		[&"trio", _win(mixed), false],
		[&"trio", _win(kin), true],
	]
	for case: Array in cases:
		assert_bool(Medals.is_met(_medal(case[0]), stage, case[1], save)).is_equal(case[2])
	var sim := _win(kin, stage.level)
	assert_bool(Medals.is_met(_medal(&"underdog"), stage, sim, save)).is_true()
	save.troops[&"ash_cantor"].level += 1
	assert_bool(Medals.is_met(_medal(&"underdog"), stage, sim, save)).is_false()
	sim.units[0].hp = 0
	assert_bool(Medals.is_met(_medal(&"unbroken"), stage, sim, save)).is_false()


func test_medals_are_earned_once_and_saved() -> void:
	var stage := catalog.stages[0]
	var slow := _win([&"ash_cantor"], 1, 20)
	assert_int(Medals.earn(save, stage, slow, catalog).size()).is_equal(1)
	assert_array(Medals.earn(save, stage, slow, catalog)).is_empty()
	var lost := _win([&"ash_cantor"])
	lost.winner = BattleSim.DEFENDER
	assert_array(Medals.earn(save, stage, lost, catalog)).is_empty()
	var copy := PlayerSave.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	assert_int(Medals.total(copy)).is_equal(1)
	assert_bool(Medals.has(copy, stage, _medal(&"unbroken"))).is_true()
	assert_int(Medals.total(PlayerSave.from_dict({}))).is_equal(0)
