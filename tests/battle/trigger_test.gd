extends GdUnitTestSuite
## Each passive trigger fires when it should, with the right source, and passives never chain.

const F := preload("res://tests/battle/troop_factory.gd")
const T := SkillData.Trigger
const E := BattleEvent.Type


func _fired(events: Array[BattleEvent], actor: int) -> Array[BattleEvent]:
	return F.of_type(events, E.PASSIVE_TRIGGERED).filter(
		func(e: BattleEvent) -> bool: return e.actor == actor
	)


func _self_heal(trigger: SkillData.Trigger) -> SkillData:
	return F.passive(&"p", trigger, [F.effect(EffectData.Type.HEAL, 0.1)])


func test_battle_start_fires_once_before_round_1() -> void:
	var hero := F.troop(&"hero")
	hero.passive = F.passive(&"rally", T.BATTLE_START, [F.status(EffectData.Status.ATK_UP)])
	var events := BattleSim.new(F.team([hero]), F.team([F.troop(&"foe")]), 1).run()
	var fired := _fired(events, 0)
	assert_int(fired.size()).is_equal(1)
	assert_int(fired[0].round_num).is_equal(0)
	assert_int(events[1].type).is_equal(E.STATUS_APPLIED)


func test_turn_start_fires_on_each_own_turn() -> void:
	var hero := F.troop(&"hero", 100, 1, 99999)
	hero.passive = _self_heal(T.TURN_START)
	var events := BattleSim.new(F.team([hero]), F.team([F.troop(&"foe", 90, 1, 99999)]), 1).run()
	var own_turns := F.turn_actors(events).filter(func(id: int) -> bool: return id == 0)
	assert_int(_fired(events, 0).size()).is_equal(own_turns.size())


func test_on_hit_fires_with_attacker_as_source() -> void:
	var tank := F.troop(&"tank", 50, 10, 99999)
	tank.passive = F.passive(
		&"counter",
		T.ON_HIT,
		[F.effect(EffectData.Type.DAMAGE, 0.5)],
		SkillData.TargetType.TRIGGER_SOURCE
	)
	var events := (
		BattleSim.new(F.team([F.troop(&"hitter", 100, 10, 99999)]), F.team([tank]), 1).run()
	)
	var fired := _fired(events, 1)
	assert_int(fired.size()).is_greater(0)
	assert_int(fired[0].target).is_equal(0)
	assert_array(fired[0].targets).is_equal([0])


func test_on_kill_fires_with_victim_as_source() -> void:
	var killer := F.troop(&"killer", 200, 5000)
	killer.passive = _self_heal(T.ON_KILL)
	var defenders := F.team([F.troop(&"victim", 100, 1, 100), F.troop(&"next", 100, 1, 99999)])
	var events := BattleSim.new(F.team([killer]), defenders, 1).run()
	var fired := _fired(events, 0)
	assert_int(fired.size()).is_greater(0)
	assert_int(fired[0].target).is_equal(1)


func test_ally_death_fires_for_living_allies() -> void:
	var mourner := F.troop(&"mourner", 10, 1, 99999)
	mourner.passive = F.passive(&"grief", T.ALLY_DEATH, [F.status(EffectData.Status.ATK_UP)])
	var defenders := F.team([F.troop(&"victim", 50, 1, 100), mourner])
	var events := BattleSim.new(F.team([F.troop(&"killer", 200, 5000)]), defenders, 1).run()
	var fired := _fired(events, 2)
	assert_int(fired.size()).is_equal(1)
	assert_int(fired[0].target).is_equal(1)


func test_only_active_skill_burn_death_triggers_ally_death() -> void:
	for passive: bool in [true, false]:
		var burn := F.status(EffectData.Status.BURN, 2, 1.0)
		var caster := F.troop(&"caster", 100, 100, 99999)
		caster.basic = null
		if passive:
			caster.passive = F.passive(
				&"ignite", T.BATTLE_START, [burn], SkillData.TargetType.ENEMY
			)
		else:
			caster.skill_1 = F.custom_skill(&"ignite", [burn], SkillData.TargetType.ENEMY, 99)
		var victim := F.troop(&"victim", 50, 1, 10)
		var mourner := F.troop(&"mourner", 10, 1, 99999)
		mourner.passive = _self_heal(T.ALLY_DEATH)
		var events := BattleSim.new(F.team([caster]), F.team([victim, mourner]), 1).run()
		assert_int(F.of_type(events, E.DEATH).size()).is_equal(1)
		assert_int(_fired(events, 2).size()).is_equal(0 if passive else 1)


func test_family_ally_skill_fires_on_matching_ally_skills_only() -> void:
	var caster := F.troop(&"caster", 100, 1, 99999)
	caster.family = &"veil_clan"
	caster.skill_1 = F.skill(&"s1", 3)
	var fan := F.troop(&"fan", 90, 1, 99999)
	fan.skill_1 = F.skill(&"fan_s1", 2)
	var veil := F.condition(ConditionData.Type.SOURCE_FAMILY, &"veil_clan")
	fan.passive = F.passive(
		&"cheer",
		T.FAMILY_ALLY_SKILL,
		[F.effect(EffectData.Type.HEAL, 0.1)],
		SkillData.TargetType.SELF,
		veil
	)
	var foe := F.troop(&"foe", 10, 1, 99999)
	var events := BattleSim.new(F.team([caster, fan]), F.team([foe]), 1).run()
	var caster_skills := F.of_type(events, E.SKILL_USED).filter(
		func(e: BattleEvent) -> bool: return e.actor == 0 and e.skill_id == &"s1"
	)
	var fired := _fired(events, 1)
	# Fires once per caster Skill 1, never for basics or for the fan's own skill.
	assert_int(fired.size()).is_equal(caster_skills.size())
	assert_int(fired[0].target).is_equal(0)


func test_family_ally_skill_respects_family_condition() -> void:
	var caster := F.troop(&"caster", 100, 1, 99999)
	caster.family = &"hollowborn"
	caster.skill_1 = F.skill(&"s1", 2)
	var fan := F.troop(&"fan", 90, 1, 99999)
	var veil := F.condition(ConditionData.Type.SOURCE_FAMILY, &"veil_clan")
	fan.passive = F.passive(
		&"cheer",
		T.FAMILY_ALLY_SKILL,
		[F.effect(EffectData.Type.HEAL, 0.1)],
		SkillData.TargetType.SELF,
		veil
	)
	var events := (
		BattleSim.new(F.team([caster, fan]), F.team([F.troop(&"foe", 10, 1, 99999)]), 1).run()
	)
	assert_int(_fired(events, 1).size()).is_equal(0)


func test_passive_damage_does_not_chain() -> void:
	# Both sides counter when hit. The defender never attacks normally (its basic heals itself),
	# so the attacker's counter could only fire from the defender's counter, which must not happen.
	var counter := F.passive(
		&"counter",
		T.ON_HIT,
		[F.effect(EffectData.Type.DAMAGE, 0.1)],
		SkillData.TargetType.TRIGGER_SOURCE
	)
	var hitter := F.troop(&"hitter", 100, 10, 99999)
	hitter.passive = counter
	var healer := F.troop(&"healer", 50, 10, 99999)
	healer.basic = F.custom_skill(
		&"mend", [F.effect(EffectData.Type.HEAL, 1.0)], SkillData.TargetType.SELF
	)
	healer.passive = counter
	var events := BattleSim.new(F.team([hitter]), F.team([healer]), 1).run()
	assert_int(_fired(events, 1).size()).is_greater(0)
	assert_int(_fired(events, 0).size()).is_equal(0)


func test_dead_passive_owner_does_not_fire() -> void:
	var victim := F.troop(&"victim", 50, 1, 100)
	victim.passive = F.passive(
		&"counter",
		T.ON_HIT,
		[F.effect(EffectData.Type.DAMAGE, 1.0)],
		SkillData.TargetType.TRIGGER_SOURCE
	)
	var events := BattleSim.new(F.team([F.troop(&"killer", 200, 5000)]), F.team([victim]), 1).run()
	assert_int(_fired(events, 1).size()).is_equal(0)


func test_battle_start_damage_does_not_set_off_on_hit() -> void:
	# Neither side attacks normally (basics heal themselves); only the opening AoE hits the foe.
	var mend := F.custom_skill(
		&"mend", [F.effect(EffectData.Type.HEAL, 1.0)], SkillData.TargetType.SELF
	)
	var opener := F.troop(&"opener", 100, 10, 99999)
	opener.basic = mend
	opener.passive = F.passive(
		&"volley",
		T.BATTLE_START,
		[F.effect(EffectData.Type.DAMAGE)],
		SkillData.TargetType.ALL_ENEMIES
	)
	var foe := F.troop(&"foe", 50, 10, 99999)
	foe.basic = mend
	foe.passive = F.passive(
		&"counter",
		T.ON_HIT,
		[F.effect(EffectData.Type.DAMAGE)],
		SkillData.TargetType.TRIGGER_SOURCE
	)
	var events := BattleSim.new(F.team([opener]), F.team([foe]), 1).run()
	assert_int(_fired(events, 0).size()).is_equal(1)
	assert_int(_fired(events, 1).size()).is_equal(0)


func test_battle_start_skips_owner_killed_by_earlier_passive() -> void:
	var striker := F.troop(&"striker", 100, 5000)
	striker.passive = F.passive(
		&"opener", T.BATTLE_START, [F.effect(EffectData.Type.DAMAGE)], SkillData.TargetType.ENEMY
	)
	var victim := F.troop(&"victim", 100, 1, 100)
	victim.passive = _self_heal(T.BATTLE_START)
	var events := BattleSim.new(F.team([striker]), F.team([victim]), 1).run()
	assert_int(_fired(events, 1).size()).is_equal(0)


func test_turn_start_kill_of_last_enemy_ends_battle_before_skill() -> void:
	var hero := F.troop(&"hero", 999, 5000)
	hero.passive = F.passive(
		&"ambush", T.TURN_START, [F.effect(EffectData.Type.DAMAGE)], SkillData.TargetType.ENEMY
	)
	var events := BattleSim.new(F.team([hero]), F.team([F.troop(&"foe", 1, 1, 100)]), 1).run()
	assert_int(F.of_type(events, E.SKILL_USED).size()).is_equal(0)
	assert_int(events[-1].type).is_equal(E.BATTLE_END)
