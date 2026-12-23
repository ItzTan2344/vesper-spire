extends GdUnitTestSuite
## Beast summoning (Update 073).

const Factory := preload("res://tests/battle/troop_factory.gd")


func _beast(id: StringName, hp_share := 0.4) -> BeastData:
	var beast := BeastData.new()
	beast.id = id
	beast.display_name = String(id)
	beast.hp_share = hp_share
	beast.basic = Factory.skill(id)
	return beast


func _master(hp := 1000, cooldown := 3) -> TroopData:
	var master := Factory.troop(&"master", 100, 100, hp)
	master.family = &"anima"
	master.skill_1 = Factory.custom_skill(&"call", [], SkillData.TargetType.SELF, cooldown)
	master.skill_1.beasts = [_beast(&"bear"), _beast(&"wolf")]
	return master


func _run(attackers: Array, defenders: Array, battle_seed := 1) -> BattleSim:
	var sim := BattleSim.new(Factory.team(attackers), Factory.team(defenders), battle_seed)
	sim.run()
	return sim


func _summons(sim: BattleSim) -> Array[BattleEvent]:
	return Factory.of_type(sim.events, BattleEvent.Type.BEAST_SUMMONED)


func test_master_calls_on_turn_one_and_beast_acts_from_next_round() -> void:
	var sim := _run([_master()], [Factory.troop(&"foe", 90, 1, 3000)])
	var summons := _summons(sim)
	assert_int(summons[0].round_num).is_equal(1)
	var beast_id := summons[0].target
	assert_bool(Factory.turn_actors(sim.events, 1).has(beast_id)).is_false()
	assert_bool(Factory.turn_actors(sim.events, 2).has(beast_id)).is_true()


func test_summon_is_held_while_the_beast_lives() -> void:
	var sim := _run([_master(1000, 1)], [Factory.troop(&"foe", 90, 0, 3000)])
	# 0 ATK still does the minimum damage, far too little to kill anything here.
	assert_int(_summons(sim).size()).is_equal(1)


func test_beasts_alternate_and_never_overlap() -> void:
	var sim := _run([_master(3000, 1)], [Factory.troop(&"foe", 90, 500, 9000)])
	var summons := _summons(sim)
	assert_int(summons.size()).is_greater(1)
	for i in range(1, summons.size()):
		var now := sim.units[summons[i].target].troop.id
		assert_str(now).is_not_equal(sim.units[summons[i - 1].target].troop.id)
	var alive := 0
	for event in sim.events:
		if event.type == BattleEvent.Type.BEAST_SUMMONED:
			alive += 1
		elif event.type == BattleEvent.Type.DEATH and sim.units[event.target].is_beast():
			alive -= 1
		assert_int(alive).is_between(0, 1)


func test_first_beast_is_random_by_seed() -> void:
	var seen := {}
	for battle_seed in range(1, 30):
		var sim := _run([_master()], [Factory.troop(&"foe", 90, 1, 200)], battle_seed)
		seen[sim.units[_summons(sim)[0].target].troop.id] = true
	assert_int(seen.size()).is_equal(2)


func test_beast_stats_are_shares_of_the_masters_battle_start_stats() -> void:
	var boon := FamilyBonus.new()
	boon.type = FamilyBonus.Type.ATK_PCT
	boon.value = 0.5
	var master := _master()
	master.skill_1.beast_power = 1.1
	var sim := BattleSim.new(
		Factory.team([master]),
		Factory.team([Factory.troop(&"foe", 90, 1, 3000)]),
		1,
		null,
		null,
		[],
		[boon]
	)
	sim.run()
	var beast := sim.units[_summons(sim)[0].target]
	assert_int(beast.max_hp).is_equal(440)
	assert_float(beast.get_atk(false)).is_equal(66.0)
	assert_float(beast.get_spd(false)).is_equal(100.0)


func test_beast_leaves_with_its_master() -> void:
	# Only the back-row master is hit, so its beast can only go by leaving.
	var foe := Factory.troop(&"foe", 90, 400, 9000)
	foe.basic = Factory.skill(&"snipe", 0, 1.0, SkillData.TargetType.LOWEST_HP_ENEMY)
	var sim := _run([_master(), null, null, Factory.troop(&"ally", 80, 1, 90000)], [foe])
	var master_down := false
	for event in sim.events:
		if event.type == BattleEvent.Type.DEATH and event.target == 0:
			master_down = true
		elif event.type == BattleEvent.Type.TURN_START and master_down:
			assert_bool(sim.units[event.actor].is_beast()).is_false()
	assert_bool(master_down).is_true()


func test_beast_deaths_fire_no_ally_death_or_kill_passives() -> void:
	var foe := Factory.troop(&"foe", 90, 500, 9000)
	foe.passive = Factory.passive(
		&"trophy", SkillData.Trigger.ON_KILL, [Factory.effect(EffectData.Type.HEAL)]
	)
	var ally := Factory.troop(&"ally", 80, 1, 90000)
	ally.passive = Factory.passive(
		&"grief", SkillData.Trigger.ALLY_DEATH, [Factory.effect(EffectData.Type.HEAL)]
	)
	var sim := _run([_master(90000), null, null, ally], [foe])
	var fallen := Factory.of_type(sim.events, BattleEvent.Type.DEATH).filter(
		func(e: BattleEvent) -> bool: return sim.units[e.target].is_beast()
	)
	# The beasts have 36000 HP here; give the foe a real kill by shrinking them.
	assert_array(fallen).is_empty()
	var frail := _master(90000, 1)
	frail.skill_1.beasts = [_beast(&"bear", 0.001), _beast(&"wolf", 0.001)]
	sim = _run([frail, null, null, ally], [foe])
	assert_int(_summons(sim).size()).is_greater(1)
	assert_array(Factory.of_type(sim.events, BattleEvent.Type.PASSIVE_TRIGGERED)).is_empty()


func test_beast_alive_condition() -> void:
	var master := _master()
	master.passive = Factory.passive(
		&"bond",
		SkillData.Trigger.TURN_START,
		[Factory.effect(EffectData.Type.HEAL)],
		SkillData.TargetType.SELF,
		Factory.condition(ConditionData.Type.BEAST_ALIVE, &"")
	)
	var sim := _run([master], [Factory.troop(&"foe", 90, 1, 3000)])
	var fired := Factory.of_type(sim.events, BattleEvent.Type.PASSIVE_TRIGGERED)
	assert_int(fired[0].round_num).is_equal(2)


func test_stats_credit_the_master_and_skip_beasts() -> void:
	var sim := _run([_master()], [Factory.troop(&"foe", 90, 1, 1000)])
	var stats := BattleStats.new(sim.units, sim.events)
	assert_int(stats.damage[0]).is_equal(stats.taken[1])
	assert_int(stats.report(BattleSim.ATTACKER).size()).is_equal(1)
	assert_float(BattleStats.hp_left(sim.units, BattleSim.DEFENDER)).is_equal(0.0)


func test_skill_level_raises_beast_power() -> void:
	var balance: BalanceData = load("res://data/balance.tres")
	var skill := Leveling.skill_at(_master().skill_1, 3, balance)
	assert_float(skill.beast_power).is_greater(1.0)


func test_same_seed_same_log() -> void:
	var teams := [[_master(3000, 1)], [Factory.troop(&"foe", 90, 500, 9000)]]
	assert_str(str(_run(teams[0], teams[1]).events)).is_equal(str(_run(teams[0], teams[1]).events))
