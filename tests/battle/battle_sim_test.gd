extends GdUnitTestSuite

const F := preload("res://tests/battle/troop_factory.gd")


func _count(events: Array[BattleEvent], type: BattleEvent.Type) -> int:
	return events.filter(func(e: BattleEvent) -> bool: return e.type == type).size()


func _team_of_4(prefix: String, element: StringName) -> Array[TroopData]:
	var troops: Array[TroopData] = []
	for i in 4:
		var troop := F.troop(StringName(prefix + str(i)), 90 + i * 10, 120, 800, element)
		troop.base_stats.crit_rate = 0.25
		troop.skill_1 = F.skill(&"s1", 3, 1.8)
		troop.skill_2 = F.skill(&"s2", 2, 0.7, SkillData.TargetType.ALL_ENEMIES)
		troops.append(troop)
	return troops


func test_outcome_only_matches_playback() -> void:
	var catalog := Catalog.load_default()
	for stage in catalog.stages:
		var team := Leveling.team_at(stage.reference_team, stage.level, catalog.balance)
		var foes := StageFlow.enemy_team(stage, catalog.balance)
		var logged := BattleSim.new(team, foes, 7, catalog.balance, stage.omen, stage.affixes)
		var fast := BattleSim.new(team, foes, 7, catalog.balance, stage.omen, stage.affixes)
		logged.run()
		fast.run(false)
		assert_int(fast.turns).is_equal(_count(logged.events, BattleEvent.Type.TURN_START))
		assert_array(fast.events).is_empty()
		assert_int(fast.winner).is_equal(logged.winner)
		assert_int(fast.round_num).is_equal(logged.round_num)
		for i in logged.units.size():
			assert_int(fast.units[i].hp).is_equal(logged.units[i].hp)


func test_round_cap_means_attacker_loses() -> void:
	var sim := BattleSim.new(
		F.team([F.troop(&"a", 100, 1, 999999)]), F.team([F.troop(&"d", 100, 1, 999999)]), 1
	)
	var events := sim.run()
	assert_int(sim.winner).is_equal(BattleSim.DEFENDER)
	assert_int(_count(events, BattleEvent.Type.ROUND_START)).is_equal(20)
	var last := events[-1]
	assert_int(last.type).is_equal(BattleEvent.Type.BATTLE_END)
	assert_int(last.round_num).is_equal(20)
	assert_int(last.winner).is_equal(BattleSim.DEFENDER)


func test_wipe_ends_battle_at_once() -> void:
	var defenders := F.team([F.troop(&"weak", 50, 100, 100)])
	var sim := BattleSim.new(F.team([F.troop(&"strong", 200, 5000)]), defenders, 1)
	var events := sim.run()
	assert_int(sim.winner).is_equal(BattleSim.ATTACKER)
	assert_int(events.size()).is_equal(6)
	assert_int(events[-2].type).is_equal(BattleEvent.Type.DEATH)
	assert_int(events[-1].type).is_equal(BattleEvent.Type.BATTLE_END)
	assert_int(events[-1].round_num).is_equal(1)


func test_lethal_hit_logs_only_hp_removed() -> void:
	var attacker := F.troop(&"attacker", 200, 100)
	var defender := F.troop(&"defender", 50, 1, 25)
	var events := BattleSim.new(F.team([attacker]), F.team([defender]), 1).run()
	var damage := F.of_type(events, BattleEvent.Type.DAMAGE)
	assert_int(damage.size()).is_equal(1)
	assert_int(damage[0].amount).is_equal(25)


func test_full_battle_finishes_with_consistent_log() -> void:
	var sim := BattleSim.new(_team_of_4("a", &"water"), _team_of_4("d", &"fire"), 99)
	var events := sim.run()
	assert_int(sim.winner).is_not_equal(-1)
	assert_int(_count(events, BattleEvent.Type.BATTLE_END)).is_equal(1)
	# Every unit on the losing side died, and dead units never take another turn.
	var dead := {}
	for event in events:
		if event.type == BattleEvent.Type.DEATH:
			dead[event.target] = true
		elif event.type == BattleEvent.Type.TURN_START:
			assert_bool(dead.has(event.actor)).is_false()
	for unit in sim.units:
		if unit.side != sim.winner:
			assert_bool(dead.has(unit.id)).is_true()


func test_same_seed_gives_identical_log() -> void:
	var first := BattleSim.new(_team_of_4("a", &"water"), _team_of_4("d", &"fire"), 5).run()
	var second := BattleSim.new(_team_of_4("a", &"water"), _team_of_4("d", &"fire"), 5).run()
	assert_str(str(first)).is_equal(str(second))


func test_empty_attacker_team_loses_without_rounds() -> void:
	var sim := BattleSim.new(F.team([]), F.team([F.troop(&"d")]), 1)
	var events := sim.run()
	assert_int(sim.winner).is_equal(BattleSim.DEFENDER)
	assert_int(events.size()).is_equal(1)
