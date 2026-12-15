extends GdUnitTestSuite
## Battlefield domains: active deployment, ally/enemy bonuses, passives, clashes, expiry and
## stacking alongside Stage Omens (Update 043).

const F := preload("res://tests/battle/troop_factory.gd")
const T := SkillData.Trigger
const E := BattleEvent.Type


func _bonus(type: FamilyBonus.Type, value: float) -> FamilyBonus:
	var result := FamilyBonus.new()
	result.type = type
	result.value = value
	return result


func _domain(
	id: StringName,
	display: String,
	duration := 2,
	ally_bonuses: Array = [],
	enemy_bonuses: Array = [],
	ally_passive: SkillData = null
) -> DomainData:
	var result := DomainData.new()
	result.id = id
	result.display_name = display
	result.duration = duration
	result.ally_bonuses.assign(ally_bonuses)
	result.enemy_bonuses.assign(enemy_bonuses)
	result.ally_passive = ally_passive
	return result


func _cond(type: ConditionData.Type) -> ConditionData:
	var result := ConditionData.new()
	result.type = type
	return result


func test_domain_deploys_applies_bonuses_and_expires_cleanly() -> void:
	var dom := _domain(
		&"test_dom",
		"Test Lattice",
		1,
		[_bonus(FamilyBonus.Type.ATK_PCT, 0.5)],
		[_bonus(FamilyBonus.Type.DEF_PCT, -0.25)]
	)
	var caster := F.troop(&"caster", 120, 100, 5000)
	caster.skill_1 = F.skill(&"open", 5, 1.0)
	caster.skill_1.domain = dom
	var foe := F.troop(&"foe", 90, 50, 5000)
	var sim := BattleSim.new(F.team([caster]), F.team([foe]), 1)
	var events := sim.run()
	var deployed := F.of_type(events, E.DOMAIN_DEPLOYED)
	var expired := F.of_type(events, E.DOMAIN_EXPIRED)
	assert_int(deployed.size()).is_greater_equal(1)
	assert_str(deployed[0].skill_id).is_equal(&"test_dom")
	assert_int(deployed[0].status).is_equal(0)
	assert_int(expired.size()).is_greater_equal(1)
	assert_str(expired[0].skill_id).is_equal(&"test_dom")
	# Round 1 skill hit benefits immediately from +50% ATK (150 vs base 100).
	var hits := F.of_type(events, E.DAMAGE)
	assert_int(hits[0].amount).is_equal(150)


func test_domain_clash_overwrites_previous_domain() -> void:
	var dom_a := _domain(&"dom_a", "Alpha", 3, [_bonus(FamilyBonus.Type.ATK_PCT, 0.2)])
	var dom_b := _domain(&"dom_b", "Beta", 3, [_bonus(FamilyBonus.Type.ATK_PCT, 0.4)])
	var a := F.troop(&"a", 120, 100, 8000)
	a.skill_1 = F.skill(&"open_a", 5, 1.0)
	a.skill_1.domain = dom_a
	var b := F.troop(&"b", 100, 100, 8000)
	b.skill_1 = F.skill(&"open_b", 5, 1.0)
	b.skill_1.domain = dom_b
	var sim := BattleSim.new(F.team([a]), F.team([b]), 1)
	var events := sim.run()
	var deployed := F.of_type(events, E.DOMAIN_DEPLOYED)
	assert_int(deployed.size()).is_greater_equal(2)
	assert_str(deployed[0].skill_id).is_equal(&"dom_a")
	assert_int(deployed[0].status).is_equal(0)
	assert_str(deployed[1].skill_id).is_equal(&"dom_b")
	assert_int(deployed[1].status).is_equal(1)


func test_domain_passive_helps_non_family_allies() -> void:
	var heal := F.passive(&"dom_heal", T.TURN_START, [F.effect(EffectData.Type.HEAL, 0.5)])
	var dom := _domain(&"sanctuary", "Sanctuary", 2, [], [], heal)
	var prism := F.troop(&"prism", 130, 100, 5000)
	prism.family = &"prism_wardens"
	prism.skill_1 = F.skill(&"open", 5, 0.5)
	prism.skill_1.domain = dom
	var ally := F.troop(&"ally", 110, 100, 5000)
	ally.family = &"hollowborn"
	var foe := F.troop(&"foe", 140, 200, 5000)
	var sim := BattleSim.new(F.team([prism, ally]), F.team([foe]), 1)
	var events := sim.run()
	var domain_passives := F.of_type(events, E.PASSIVE_TRIGGERED).filter(
		func(ev: BattleEvent) -> bool: return ev.skill_id == &"dom_heal"
	)
	var actors := domain_passives.map(func(ev: BattleEvent) -> int: return ev.actor)
	assert_array(actors).contains([0, 1])


func test_domain_conditions_gate_bonus_damage_and_passives() -> void:
	var dom := _domain(&"vault", "Vault", 2)
	var caster := F.troop(&"caster", 120, 100, 5000)
	var s1 := F.skill(&"open", 5, 1.0)
	s1.domain = dom
	s1.effects[0].bonus_condition = _cond(ConditionData.Type.ALLY_DOMAIN_ACTIVE)
	s1.effects[0].bonus_mult = 1.5
	caster.skill_1 = s1
	var foe := F.troop(&"foe", 90, 50, 5000)
	var sim := BattleSim.new(F.team([caster]), F.team([foe]), 1)
	var events := sim.run()
	var hits := F.of_type(events, E.DAMAGE)
	# Domain deploys before hits resolve, so ALLY_DOMAIN_ACTIVE holds for the cast itself.
	assert_int(hits[0].amount).is_equal(150)


func test_domain_stacks_alongside_stage_omen() -> void:
	var omen := OmenData.new()
	omen.id = &"omen_atk"
	omen.display_name = "Test Omen"
	omen.bonuses.assign([_bonus(FamilyBonus.Type.ATK_PCT, 0.2)])
	var dom := _domain(&"dom_atk", "Boost", 2, [_bonus(FamilyBonus.Type.ATK_PCT, 0.3)])
	var caster := F.troop(&"caster", 120, 100, 5000)
	caster.skill_1 = F.skill(&"open", 5, 1.0)
	caster.skill_1.domain = dom
	var foe := F.troop(&"foe", 90, 50, 5000)
	var sim := BattleSim.new(F.team([caster]), F.team([foe]), 1, null, omen)
	var events := sim.run()
	var hits := F.of_type(events, E.DAMAGE)
	# +20% Omen + 30% Domain = +50% ATK (150 damage).
	assert_int(hits[0].amount).is_equal(150)


func test_domain_skill_text_and_battle_log() -> void:
	var dom := _domain(
		&"lattice",
		"Mirror Lattice",
		2,
		[_bonus(FamilyBonus.Type.DEF_PCT, 0.15)],
		[_bonus(FamilyBonus.Type.SPD_FLAT, -10)]
	)
	var skill := F.skill(&"cast", 3, 1.0)
	skill.domain = dom
	var desc := SkillText.describe(skill)
	assert_str(desc).contains("Claims Territory: Mirror Lattice (2 rounds")
	assert_str(desc).contains("Allies: +15% DEF")
	assert_str(desc).contains("Enemies: −10 SPD")
	var caster := F.troop(&"caster", 120, 100, 5000)
	caster.display_name = "Prism Surveyor"
	caster.skill_1 = skill
	var sim := BattleSim.new(F.team([caster]), F.team([F.troop(&"foe", 90, 50, 5000)]), 1)
	var events := sim.run()
	var deployed := F.of_type(events, E.DOMAIN_DEPLOYED)[0]
	assert_str(BattleLog.line(sim, deployed)).contains("claims Territory: Mirror Lattice")
