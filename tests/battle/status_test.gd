extends GdUnitTestSuite
## Status effects, Effectiveness vs Resistance, heals and conditions.

const F := preload("res://tests/battle/troop_factory.gd")
const E := BattleEvent.Type
const S := EffectData.Status


## Attacker (id 0) whose basic applies `effects` to the default target, vs a sturdy foe (id 1).
func _sim(effects: Array, foe := F.troop(&"foe", 50, 1, 99999)) -> BattleSim:
	var caster := F.troop(&"caster", 100, 100, 99999)
	caster.basic = F.custom_skill(&"apply", effects)
	return BattleSim.new(F.team([caster]), F.team([foe]), 1)


func _on(events: Array[BattleEvent], type: BattleEvent.Type, target: int) -> Array[BattleEvent]:
	return F.of_type(events, type).filter(func(e: BattleEvent) -> bool: return e.target == target)


func test_burn_ticks_at_start_of_target_turn_ignoring_def() -> void:
	var foe := F.troop(&"foe", 50, 1, 99999)
	foe.base_stats.def = 5000
	var events := _sim([F.status(S.BURN, 2, 0.5)], foe).run()
	var burns := _on(events, E.DAMAGE, 1).filter(
		func(e: BattleEvent) -> bool: return e.status == S.BURN
	)
	assert_int(burns[0].amount).is_equal(50)
	assert_int(burns[0].actor).is_equal(0)
	# The tick comes right after the foe's TURN_START.
	var index := events.find(burns[0])
	assert_int(events[index - 1].type).is_equal(E.TURN_START)
	assert_int(events[index - 1].actor).is_equal(1)


func test_lethal_burn_logs_only_hp_removed() -> void:
	var foe := F.troop(&"foe", 50, 1, 25)
	var events := _sim([F.status(S.BURN, 2, 0.5)], foe).run()
	var damage := _on(events, E.DAMAGE, 1)
	assert_int(damage.size()).is_equal(1)
	assert_int(damage[0].status).is_equal(S.BURN)
	assert_int(damage[0].amount).is_equal(25)


func test_stun_skips_the_turn() -> void:
	var events := _sim([F.status(S.STUN, 1)]).run()
	var skipped := F.of_type(events, E.TURN_SKIPPED)
	assert_int(skipped.size()).is_greater(0)
	assert_int(skipped[0].actor).is_equal(1)
	var foe_actions := F.of_type(events, E.SKILL_USED).filter(
		func(e: BattleEvent) -> bool: return e.actor == 1
	)
	assert_int(foe_actions.size()).is_equal(0)


func test_duration_counts_target_turns_then_expires() -> void:
	var foe := F.troop(&"foe", 50, 1, 99999)
	var caster := F.troop(&"caster", 100, 1, 99999)
	caster.skill_1 = F.custom_skill(
		&"curse", [F.status(S.ATK_DOWN, 2)], SkillData.TargetType.ENEMY, 99
	)
	var events := BattleSim.new(F.team([caster]), F.team([foe]), 1).run()
	var expired := _on(events, E.STATUS_EXPIRED, 1)
	assert_int(expired.size()).is_equal(1)
	# Applied in round 1, active for the foe's turns in rounds 1 and 2, gone at the end of round 2.
	assert_int(expired[0].round_num).is_equal(2)


func test_simultaneous_expirations_use_status_order() -> void:
	var events := _sim([F.status(S.ATK_DOWN, 1), F.status(S.BURN, 1)]).run()
	var expired := _on(events, E.STATUS_EXPIRED, 1)
	assert_int(expired[0].round_num).is_equal(1)
	assert_int(expired[1].round_num).is_equal(1)
	assert_int(expired[0].status).is_equal(S.BURN)
	assert_int(expired[1].status).is_equal(S.ATK_DOWN)


func test_reapplying_refreshes_instead_of_stacking() -> void:
	var sim := _sim([F.status(S.ATK_DOWN, 3, 0.2)])
	sim.run()
	assert_int(sim.units[1].statuses.size()).is_equal(1)
	assert_float(sim.units[1].get_atk()).is_equal_approx(0.8, 0.0001)


func test_stat_statuses_change_live_stats() -> void:
	var unit := BattleUnit.new(0, 0, 0, F.troop(&"u", 100, 100))
	unit.def = 200
	var buff := func(status: EffectData.Status, value: float) -> void:
		var active := BattleUnit.ActiveStatus.new()
		active.value = value
		active.duration = 2
		unit.statuses[status] = active
	buff.call(S.ATK_UP, 0.3)
	buff.call(S.DEF_DOWN, 0.5)
	buff.call(S.SPD_UP, 0.2)
	assert_float(unit.get_atk()).is_equal_approx(130.0, 0.001)
	assert_float(unit.get_def()).is_equal_approx(100.0, 0.001)
	assert_float(unit.get_spd()).is_equal_approx(120.0, 0.001)


func test_spd_down_changes_next_round_order() -> void:
	var caster := F.troop(&"caster", 100, 1, 99999)
	caster.skill_1 = F.custom_skill(
		&"slow", [F.status(S.SPD_DOWN, 9, 0.5)], SkillData.TargetType.ENEMY, 99
	)
	var foe := F.troop(&"foe", 90, 1, 99999)
	var events := BattleSim.new(F.team([caster]), F.team([foe]), 1).run()
	assert_array(F.turn_actors(events, 1)).is_equal([0, 1])
	assert_array(F.turn_actors(events, 2)).is_equal([0, 1])
	# Foe at 45 SPD; caster still first. Now slow the caster instead and the order flips.
	var fast_foe := F.troop(&"foe", 90, 1, 99999)
	fast_foe.skill_1 = F.custom_skill(
		&"slow", [F.status(S.SPD_DOWN, 9, 0.5)], SkillData.TargetType.ENEMY, 99
	)
	events = BattleSim.new(F.team([F.troop(&"me", 100, 1, 99999)]), F.team([fast_foe]), 1).run()
	assert_array(F.turn_actors(events, 1)).is_equal([0, 1])
	assert_array(F.turn_actors(events, 2)).is_equal([1, 0])


func test_effectiveness_minus_resistance_sets_chance() -> void:
	# Base 0.5 + Eff 0.5 - Res 0 = 100%: always lands.
	var foe := F.troop(&"foe", 50, 1, 99999)
	var sim := _sim([F.status(S.ATK_DOWN, 2, 0.1, 0.5)], foe)
	sim.units[0].effectiveness = 0.5
	var events := sim.run()
	assert_int(F.of_type(events, E.STATUS_RESISTED).size()).is_equal(0)
	# Base 1.0 - Res 1.0 = 0%: never lands.
	sim = _sim([F.status(S.ATK_DOWN, 2, 0.1, 1.0)])
	sim.units[1].resistance = 1.0
	events = sim.run()
	assert_int(F.of_type(events, E.STATUS_APPLIED).size()).is_equal(0)
	assert_int(F.of_type(events, E.STATUS_RESISTED).size()).is_greater(0)


func test_partial_chance_lands_about_that_often() -> void:
	# Base 0.6 + Eff 0.2 - Res 0.3 = 50%.
	var landed := 0
	var resisted := 0
	for battle_seed in 20:
		var caster := F.troop(&"caster", 100, 1, 99999)
		caster.basic = F.custom_skill(&"apply", [F.status(S.ATK_DOWN, 2, 0.1, 0.6)])
		var sim := BattleSim.new(
			F.team([caster]), F.team([F.troop(&"foe", 50, 1, 99999)]), battle_seed
		)
		sim.units[0].effectiveness = 0.2
		sim.units[1].resistance = 0.3
		var events := sim.run()
		landed += F.of_type(events, E.STATUS_APPLIED).size()
		resisted += F.of_type(events, E.STATUS_RESISTED).size()
	assert_float(float(landed) / (landed + resisted)).is_between(0.4, 0.6)


func test_buffs_on_allies_ignore_resistance() -> void:
	var caster := F.troop(&"caster", 100, 1, 99999)
	caster.basic = F.custom_skill(
		&"bless", [F.status(S.ATK_UP, 2, 0.2, 0.0)], SkillData.TargetType.SELF
	)
	var sim := BattleSim.new(F.team([caster]), F.team([F.troop(&"foe", 50, 1, 99999)]), 1)
	sim.units[0].resistance = 1.0
	var events := sim.run()
	assert_int(F.of_type(events, E.STATUS_RESISTED).size()).is_equal(0)
	assert_int(F.of_type(events, E.STATUS_APPLIED).size()).is_greater(0)


func test_heal_scales_on_caster_atk_and_caps_at_max_hp() -> void:
	var healer := F.troop(&"healer", 100, 200, 1000)
	healer.basic = F.custom_skill(
		&"mend", [F.effect(EffectData.Type.HEAL, 1.5)], SkillData.TargetType.SELF
	)
	var sim := BattleSim.new(F.team([healer]), F.team([F.troop(&"foe", 50, 1, 99999)]), 1)
	sim.units[0].hp = 500
	var events := sim.run()
	var heals := _on(events, E.HEAL, 0)
	assert_int(heals[0].amount).is_equal(300)
	assert_int(heals[1].amount).is_equal(201)  # 800 - 1 damage = 799, capped at 1000 max HP.


func test_bonus_condition_on_target_family() -> void:
	var heal := F.effect(EffectData.Type.HEAL, 0.5)
	heal.bonus_condition = F.condition(ConditionData.Type.TARGET_FAMILY, &"hollowborn")
	heal.bonus_mult = 2.0
	var healer := F.troop(&"healer", 100, 200, 99999)
	healer.basic = F.custom_skill(&"mend", [heal], SkillData.TargetType.ALL_ALLIES)
	var ghoul := F.troop(&"ghoul", 10, 1, 99999)
	ghoul.family = &"hollowborn"
	var sim := BattleSim.new(F.team([healer, ghoul]), F.team([F.troop(&"foe", 50, 1, 99999)]), 1)
	sim.units[0].hp = 1000
	sim.units[1].hp = 1000
	var events := sim.run()
	assert_int(_on(events, E.HEAL, 0)[0].amount).is_equal(100)
	assert_int(_on(events, E.HEAL, 1)[0].amount).is_equal(200)


func test_gating_condition_needs_family_ally_alive() -> void:
	var strike := F.effect(EffectData.Type.DAMAGE, 1.0)
	strike.condition = F.condition(ConditionData.Type.ALLY_FAMILY_ALIVE, &"veil_clan")
	var ninja := F.troop(&"ninja", 100, 100, 99999)
	ninja.family = &"veil_clan"
	ninja.basic = F.custom_skill(&"pact", [strike])
	var lonely := BattleSim.new(F.team([ninja]), F.team([F.troop(&"foe", 50, 1, 99999)]), 1).run()
	var by_ninja := func(e: BattleEvent) -> bool: return e.actor == 0
	assert_int(F.of_type(lonely, E.DAMAGE).filter(by_ninja).size()).is_equal(0)
	var friend := F.troop(&"friend", 10, 1, 99999)
	friend.family = &"veil_clan"
	var paired := (
		BattleSim.new(F.team([ninja, friend]), F.team([F.troop(&"foe", 50, 1, 99999)]), 1).run()
	)
	assert_int(F.of_type(paired, E.DAMAGE).filter(by_ninja).size()).is_greater(0)


func test_every_stat_status_moves_its_stat_in_its_direction() -> void:
	for status: S in EffectData.STAT_EFFECTS:
		var unit := BattleUnit.new(0, 0, 0, F.troop(&"t", 100, 100))
		unit.def = 100
		var stat: StringName = EffectData.STAT_EFFECTS[status][0]
		var before: float = unit.call("get_" + stat)
		var active := BattleUnit.ActiveStatus.new()
		active.value = 0.3
		unit.statuses[status] = active
		var after: float = unit.call("get_" + stat)
		assert_int(signi(roundi(after - before))).is_equal(EffectData.status_sign(status))
	assert_int(EffectData.status_sign(S.BURN)).is_equal(0)
	assert_int(EffectData.status_sign(S.STUN)).is_equal(0)


func test_battle_start_stats_ignore_statuses_but_keep_family_bonuses() -> void:
	var unit := BattleUnit.new(0, 0, 0, F.troop(&"t", 100, 100))
	unit.atk_pct = 0.1
	var active := BattleUnit.ActiveStatus.new()
	active.value = 0.5
	unit.statuses[S.ATK_UP] = active
	assert_float(unit.get_atk(false)).is_equal_approx(110.0, 0.001)
	assert_float(unit.get_atk()).is_equal_approx(160.0, 0.001)
