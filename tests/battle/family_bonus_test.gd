extends GdUnitTestSuite
## Family bonuses from data/families apply at 2 and 4 members, to members only.

const F := preload("res://tests/battle/troop_factory.gd")
const E := BattleEvent.Type


func _member(family: StringName, id := &"m") -> TroopData:
	var troop := F.troop(id, 100, 100, 99999)
	troop.family = family
	return troop


func _sim_with(attackers: Array) -> BattleSim:
	return BattleSim.new(F.team(attackers), F.team([F.troop(&"foe", 10, 1, 99999)]), 1)


func test_two_members_get_atk_bonus(
	family: String, _test_parameters := [["hollowborn"], ["veil_clan"], ["crown_academy"]]
) -> void:
	var sim := _sim_with([_member(family), _member(family), F.troop(&"outsider")])
	assert_float(sim.units[0].atk_pct).is_equal_approx(0.1, 0.0001)
	assert_float(sim.units[1].atk_pct).is_equal_approx(0.1, 0.0001)
	assert_float(sim.units[2].atk_pct).is_equal(0.0)
	assert_float(sim.units[0].get_atk()).is_equal_approx(110.0, 0.001)


func test_one_member_gets_nothing() -> void:
	var sim := _sim_with([_member(&"hollowborn"), _member(&"veil_clan")])
	assert_float(sim.units[0].atk_pct).is_equal(0.0)
	assert_float(sim.units[1].atk_pct).is_equal(0.0)


func test_bonuses_count_each_side_separately() -> void:
	var defenders := F.team([_member(&"hollowborn")])
	var sim := BattleSim.new(F.team([_member(&"hollowborn")]), defenders, 1)
	assert_float(sim.units[0].atk_pct).is_equal(0.0)
	assert_float(sim.units[1].atk_pct).is_equal(0.0)


func test_four_hollowborn_stack_atk_and_lifesteal() -> void:
	var family := &"hollowborn"
	var sim := _sim_with([_member(family), _member(family), _member(family), _member(family)])
	assert_float(sim.units[0].atk_pct).is_equal_approx(0.29, 0.0001)
	assert_float(sim.units[0].lifesteal).is_equal_approx(0.25, 0.0001)


func test_lifesteal_heals_share_of_damage_dealt() -> void:
	var family := &"hollowborn"
	var sim := _sim_with([_member(family), _member(family), _member(family), _member(family)])
	sim.units[0].hp = 50000
	var events := sim.run()
	var by_first := func(e: BattleEvent) -> bool: return e.actor == 0
	var first_damage: BattleEvent = F.of_type(events, E.DAMAGE).filter(by_first)[0]
	var heals := F.of_type(events, E.HEAL).filter(
		func(e: BattleEvent) -> bool: return e.actor == 0 and e.target == 0
	)
	assert_int(heals[0].amount).is_equal(roundi(first_damage.amount * 0.25))


func test_four_veil_clan_get_spd_and_dodge() -> void:
	var family := &"veil_clan"
	var sim := _sim_with([_member(family), _member(family), _member(family), _member(family)])
	assert_float(sim.units[0].atk_pct).is_equal_approx(0.1, 0.0001)
	assert_int(sim.units[0].spd_flat).is_equal(15)
	assert_float(sim.units[0].get_spd()).is_equal(115.0)
	assert_float(sim.units[0].dodge).is_equal_approx(0.14, 0.0001)


func test_dodge_cancels_the_whole_hit() -> void:
	var tank := F.troop(&"tank", 10, 1, 99999)
	tank.passive = F.passive(
		&"counter",
		SkillData.Trigger.ON_HIT,
		[F.effect(EffectData.Type.DAMAGE)],
		SkillData.TargetType.TRIGGER_SOURCE
	)
	var hitter := F.troop(&"hitter", 100, 100, 99999)
	hitter.basic = F.custom_skill(
		&"burning_hit", [F.effect(EffectData.Type.DAMAGE), F.status(EffectData.Status.BURN, 2, 1.0)]
	)
	var sim := BattleSim.new(F.team([hitter]), F.team([tank]), 1)
	sim.units[1].dodge = 1.0
	var events := sim.run()
	var on_tank := func(e: BattleEvent) -> bool: return e.target == 1
	assert_int(F.of_type(events, E.DODGE).size()).is_greater(0)
	assert_int(F.of_type(events, E.DAMAGE).filter(on_tank).size()).is_equal(0)
	assert_int(F.of_type(events, E.STATUS_APPLIED).filter(on_tank).size()).is_equal(0)
	assert_int(F.of_type(events, E.PASSIVE_TRIGGERED).size()).is_equal(0)


func test_partial_dodge_is_a_chance() -> void:
	var dodges := 0
	var hits := 0
	for battle_seed in 20:
		var sim := BattleSim.new(
			F.team([F.troop(&"hitter", 100, 1, 99999)]),
			F.team([F.troop(&"tank", 10, 1, 99999)]),
			battle_seed
		)
		sim.units[1].dodge = 0.15
		var events := sim.run()
		dodges += F.of_type(events, E.DODGE).size()
		hits += (
			F
			. of_type(events, E.DAMAGE)
			. filter(func(e: BattleEvent) -> bool: return e.actor == 0)
			. size()
		)
	var rate := float(dodges) / (dodges + hits)
	assert_float(rate).is_between(0.09, 0.21)


func test_four_crown_academy_shorten_cooldowns() -> void:
	var family := &"crown_academy"
	var caster := _member(family, &"caster")
	caster.base_stats.spd = 200
	caster.skill_1 = F.skill(&"s1", 3)
	var quick := _member(family, &"quick")
	quick.skill_1 = F.skill(&"q1", 1)
	var sim := _sim_with([caster, quick, _member(family), _member(family)])
	assert_int(sim.units[0].cooldown_reduction).is_equal(1)
	var events := sim.run()
	var used: Array[StringName] = []
	var quick_used: Array[StringName] = []
	for event in F.of_type(events, E.SKILL_USED):
		if event.actor == 0:
			used.append(event.skill_id)
		elif event.actor == 1:
			quick_used.append(event.skill_id)
	# Cooldown 3 - 1 = 2: every other turn. Cooldown 1 can't go below 1: every turn.
	assert_array(used.slice(0, 4)).is_equal([&"s1", &"basic", &"s1", &"basic"])
	assert_array(quick_used.slice(0, 3)).is_equal([&"q1", &"q1", &"q1"])


func _tank_member(family: StringName, id := &"t") -> TroopData:
	var troop := _member(family, id)
	troop.base_stats.def = 100
	troop.base_stats.hp = 1000
	return troop


func test_two_member_bonuses_for_new_families() -> void:
	var iron := _sim_with([_tank_member(&"iron_oath"), _tank_member(&"iron_oath")])
	assert_float(iron.units[0].def_pct).is_equal_approx(0.15, 0.0001)
	assert_float(iron.units[0].get_def()).is_equal_approx(115.0, 0.001)
	assert_float(iron.units[0].hp_pct).is_equal(0.0)

	var ash := _sim_with([_member(&"ash_choir"), _member(&"ash_choir")])
	assert_float(ash.units[0].effectiveness).is_equal_approx(0.15, 0.0001)
	assert_float(ash.units[0].atk_pct).is_equal(0.0)

	var gale := _sim_with([_member(&"gale_riders"), _member(&"gale_riders")])
	assert_int(gale.units[0].spd_flat).is_equal(8)
	assert_float(gale.units[0].get_spd()).is_equal(108.0)
	assert_float(gale.units[0].crit_rate).is_equal(0.0)

	var tide := _sim_with([_member(&"tide_syndicate"), _member(&"tide_syndicate")])
	assert_float(tide.units[0].crit_rate).is_equal_approx(0.1, 0.0001)
	assert_float(tide.units[0].lifesteal).is_equal(0.0)

	var verdant := _sim_with([_tank_member(&"verdant_pact"), _tank_member(&"verdant_pact")])
	assert_float(verdant.units[0].hp_pct).is_equal_approx(0.1, 0.0001)
	assert_int(verdant.units[0].max_hp).is_equal(1100)
	assert_int(verdant.units[0].hp).is_equal(1100)
	assert_float(verdant.units[0].def_pct).is_equal(0.0)


func test_four_member_bonuses_for_new_families() -> void:
	var iron := _sim_with(
		[
			_tank_member(&"iron_oath"),
			_tank_member(&"iron_oath"),
			_tank_member(&"iron_oath"),
			_tank_member(&"iron_oath"),
		]
	)
	assert_float(iron.units[0].def_pct).is_equal_approx(0.15, 0.0001)
	assert_float(iron.units[0].get_def()).is_equal_approx(115.0, 0.001)
	assert_float(iron.units[0].hp_pct).is_equal_approx(0.25, 0.0001)
	assert_int(iron.units[0].max_hp).is_equal(1250)
	assert_int(iron.units[0].hp).is_equal(1250)
	assert_float(iron.units[0].atk_pct).is_equal_approx(0.1, 0.0001)
	assert_float(iron.units[0].resistance).is_equal_approx(0.25, 0.0001)

	var ash := _sim_with(
		[
			_member(&"ash_choir"),
			_member(&"ash_choir"),
			_member(&"ash_choir"),
			_member(&"ash_choir"),
		]
	)
	assert_float(ash.units[0].effectiveness).is_equal_approx(0.4, 0.0001)
	assert_float(ash.units[0].atk_pct).is_equal_approx(0.19, 0.0001)
	assert_float(ash.units[0].get_atk()).is_equal_approx(119.0, 0.001)

	var gale := _sim_with(
		[
			_member(&"gale_riders"),
			_member(&"gale_riders"),
			_member(&"gale_riders"),
			_member(&"gale_riders"),
		]
	)
	assert_int(gale.units[0].spd_flat).is_equal(8)
	assert_float(gale.units[0].crit_rate).is_equal_approx(0.26, 0.0001)
	assert_float(gale.units[0].crit_dmg).is_equal_approx(1.85, 0.0001)

	var tide := _sim_with(
		[
			_member(&"tide_syndicate"),
			_member(&"tide_syndicate"),
			_member(&"tide_syndicate"),
			_member(&"tide_syndicate"),
		]
	)
	assert_float(tide.units[0].crit_rate).is_equal_approx(0.1, 0.0001)
	assert_float(tide.units[0].lifesteal).is_equal_approx(0.2, 0.0001)
	assert_float(tide.units[0].atk_pct).is_equal_approx(0.28, 0.0001)

	var verdant := _sim_with(
		[
			_tank_member(&"verdant_pact"),
			_tank_member(&"verdant_pact"),
			_tank_member(&"verdant_pact"),
			_tank_member(&"verdant_pact"),
		]
	)
	assert_float(verdant.units[0].hp_pct).is_equal_approx(0.1, 0.0001)
	assert_int(verdant.units[0].max_hp).is_equal(1100)
	assert_float(verdant.units[0].def_pct).is_equal(0.0)
	assert_float(verdant.units[0].atk_pct).is_equal_approx(0.11, 0.0001)
	assert_float(verdant.units[0].get_atk()).is_equal_approx(111.0, 0.001)
	assert_float(verdant.units[0].dodge).is_equal_approx(0.16, 0.0001)


func test_all_new_bonus_types_apply_in_sim() -> void:
	var balance: BalanceData = load("res://data/balance.tres").duplicate()
	var custom := FamilyData.new()
	custom.id = &"test_all"
	var specs := [
		[FamilyBonus.Type.DEF_PCT, 0.2],
		[FamilyBonus.Type.HP_PCT, 0.25],
		[FamilyBonus.Type.CRIT_RATE, 1.0],
		[FamilyBonus.Type.CRIT_DMG, 0.5],
		[FamilyBonus.Type.EFFECTIVENESS, 0.3],
		[FamilyBonus.Type.RESISTANCE, 0.4],
	]
	for spec in specs:
		var bonus := FamilyBonus.new()
		bonus.members = 2
		bonus.type = spec[0]
		bonus.value = spec[1]
		custom.bonuses.append(bonus)
	balance.families = [custom]
	var attacker := _tank_member(&"test_all", &"a")
	attacker.base_stats.atk = 100
	var partner := _tank_member(&"test_all", &"b")
	var defender := F.troop(&"foe", 10, 1, 99999)
	defender.base_stats.def = 100
	var sim := BattleSim.new(F.team([attacker, partner]), F.team([defender]), 1, balance)
	assert_float(sim.units[0].get_def()).is_equal_approx(120.0, 0.001)
	assert_int(sim.units[0].max_hp).is_equal(1250)
	assert_int(sim.units[0].hp).is_equal(1250)
	assert_float(sim.units[0].crit_rate).is_equal_approx(1.0, 0.0001)
	assert_float(sim.units[0].crit_dmg).is_equal_approx(2.0, 0.0001)
	assert_float(sim.units[0].effectiveness).is_equal_approx(0.3, 0.0001)
	assert_float(sim.units[0].resistance).is_equal_approx(0.4, 0.0001)
	var events := sim.run()
	var first_dmg: BattleEvent = F.of_type(events, E.DAMAGE)[0]
	assert_bool(first_dmg.crit).is_true()
	# 100 ATK * 2.0 Crit DMG * (1000 / (1000 + 100)) = 181.818 -> 182
	assert_int(first_dmg.amount).is_equal(182)


func test_active_bonuses_turn_on_at_their_member_count() -> void:
	var family := FamilyData.new()
	for members in [2, 4]:
		var bonus := FamilyBonus.new()
		bonus.members = members
		family.bonuses.append(bonus)
	assert_int(family.active_bonuses(1).size()).is_equal(0)
	assert_array(family.active_bonuses(3)).is_equal([family.bonuses[0]])
	assert_array(family.active_bonuses(4)).is_equal(family.bonuses)


func test_every_bonus_type_names_a_battle_unit_field() -> void:
	var unit := BattleUnit.new(0, 0, 0, F.troop(&"t"))
	assert_int(FamilyBonus.EFFECTS.size()).is_equal(FamilyBonus.Type.size())
	for type: FamilyBonus.Type in FamilyBonus.EFFECTS:
		var bonus := FamilyBonus.new()
		bonus.type = type
		assert_bool(bonus.unit_field() in unit).override_failure_message(str(type)).is_true()


func test_balance_finds_family_by_id() -> void:
	var balance := Catalog.load_default().balance
	assert_str(balance.family(&"veil_clan").name_tag).is_equal("Veil")
	assert_object(balance.family(&"nope")).is_null()
