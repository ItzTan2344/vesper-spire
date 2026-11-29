extends GdUnitTestSuite
## Stage omens: field rules that apply to every unit on both sides (Update 012).

const F := preload("res://tests/battle/troop_factory.gd")
const T := SkillData.Trigger
const E := BattleEvent.Type


func _bonus(type: FamilyBonus.Type, value: float) -> FamilyBonus:
	var result := FamilyBonus.new()
	result.type = type
	result.value = value
	return result


func _omen(
	bonuses: Array = [], condition: ConditionData = null, passive: SkillData = null
) -> OmenData:
	var result := OmenData.new()
	result.id = &"test_omen"
	result.display_name = "Test Omen"
	result.bonuses.assign(bonuses)
	result.condition = condition
	result.passive = passive
	return result


func _element(element: StringName) -> ConditionData:
	var result := ConditionData.new()
	result.type = ConditionData.Type.UNIT_ELEMENT
	result.element = element
	return result


func test_bonus_without_condition_reaches_both_sides() -> void:
	var omen := _omen([_bonus(FamilyBonus.Type.ATK_PCT, -0.25)])
	var sim := BattleSim.new(F.team([F.troop(&"a")]), F.team([F.troop(&"d")]), 1, null, omen)
	for unit in sim.units:
		assert_float(unit.atk_pct).is_equal_approx(-0.25, 0.0001)


func test_bonus_condition_picks_units_by_their_own_element() -> void:
	var omen := _omen([_bonus(FamilyBonus.Type.SPD_FLAT, 15)], _element(&"water"))
	var attackers := F.team([F.troop(&"wet", 100, 100, 1000, &"water"), F.troop(&"dry")])
	var defenders := F.team([F.troop(&"foe", 100, 100, 1000, &"water")])
	var sim := BattleSim.new(attackers, defenders, 1, null, omen)
	assert_array(sim.units.map(func(u: BattleUnit) -> int: return u.spd_flat)).is_equal([15, 0, 15])


func test_unit_family_condition() -> void:
	var condition := F.condition(ConditionData.Type.UNIT_FAMILY, &"iron_oath")
	var iron := F.troop(&"iron")
	iron.family = &"iron_oath"
	var omen := _omen([_bonus(FamilyBonus.Type.DEF_PCT, 0.3)], condition)
	var sim := BattleSim.new(
		F.team([iron, F.troop(&"other")]), F.team([F.troop(&"d")]), 1, null, omen
	)
	assert_float(sim.units[0].def_pct).is_equal_approx(0.3, 0.0001)
	assert_float(sim.units[1].def_pct).is_equal(0.0)
	assert_float(sim.units[2].def_pct).is_equal(0.0)


func test_omen_passive_fires_for_every_unit_with_itself_as_owner() -> void:
	var rally := F.passive(&"omen_rally", T.BATTLE_START, [F.status(EffectData.Status.ATK_UP, 99)])
	var omen := _omen([], null, rally)
	var events := (
		BattleSim
		. new(F.team([F.troop(&"a"), F.troop(&"b")]), F.team([F.troop(&"d")]), 1, null, omen)
		. run()
	)
	var fired := F.of_type(events, E.PASSIVE_TRIGGERED)
	assert_int(fired.size()).is_equal(3)
	for event in fired:
		assert_str(event.skill_id).is_equal(&"omen_rally")
		assert_array(event.targets).is_equal([event.actor])


func test_omen_passive_and_own_passive_both_fire() -> void:
	var hero := F.troop(&"hero")
	hero.passive = F.passive(&"own", T.BATTLE_START, [F.status(EffectData.Status.DEF_UP)])
	var omen := _omen(
		[], null, F.passive(&"omen_p", T.BATTLE_START, [F.status(EffectData.Status.SPD_UP)])
	)
	var events := BattleSim.new(F.team([hero]), F.team([F.troop(&"d")]), 1, null, omen).run()
	var hero_fired := F.of_type(events, E.PASSIVE_TRIGGERED).filter(
		func(e: BattleEvent) -> bool: return e.actor == 0
	)
	(
		assert_array(hero_fired.map(func(e: BattleEvent) -> StringName: return e.skill_id))
		. is_equal([&"own", &"omen_p"])
	)


func test_omen_passive_trigger_condition_checks_the_owner() -> void:
	var heal := F.passive(
		&"omen_heal",
		T.TURN_START,
		[F.effect(EffectData.Type.HEAL, 0.1)],
		SkillData.TargetType.SELF,
		_element(&"nature")
	)
	var omen := _omen([], null, heal)
	var leaf := F.troop(&"leaf", 100, 1, 99999, &"nature")
	var events := (
		BattleSim.new(F.team([leaf]), F.team([F.troop(&"foe", 90, 1, 99999)]), 1, null, omen).run()
	)
	var fired := F.of_type(events, E.PASSIVE_TRIGGERED)
	assert_int(fired.size()).is_greater(0)
	assert_bool(fired.all(func(e: BattleEvent) -> bool: return e.actor == 0)).is_true()


func test_omen_text() -> void:
	var omen := _omen([_bonus(FamilyBonus.Type.SPD_FLAT, 15)], _element(&"water"))
	assert_str(SkillText.omen(omen)).is_equal("Water units: +15 SPD.")
	assert_str(SkillText.omen(_omen([_bonus(FamilyBonus.Type.ATK_PCT, -0.25)]))).is_equal(
		"Every unit: −25% ATK."
	)
