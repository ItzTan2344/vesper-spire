extends GdUnitTestSuite
## Elite affixes: bonuses and a passive on single stage enemies (Update 013).

const F := preload("res://tests/battle/troop_factory.gd")
const T := SkillData.Trigger
const E := BattleEvent.Type


func _affix(bonuses: Array = [], passive: SkillData = null) -> AffixData:
	var result := AffixData.new()
	result.id = &"test_affix"
	result.display_name = "Test Affix"
	result.bonuses.assign(bonuses)
	result.passive = passive
	return result


func _bonus(type: FamilyBonus.Type, value: float) -> FamilyBonus:
	var result := FamilyBonus.new()
	result.type = type
	result.value = value
	return result


func _affixes(list: Array) -> Array[AffixData]:
	var result: Array[AffixData] = []
	result.assign(list)
	return result


func test_affix_bonuses_reach_only_the_elite_defender() -> void:
	var hasted := _affix([_bonus(FamilyBonus.Type.SPD_FLAT, 25)])
	var sim := BattleSim.new(
		F.team([F.troop(&"a")]),
		F.team([F.troop(&"d0"), F.troop(&"d1")]),
		1,
		null,
		null,
		_affixes([null, hasted])
	)
	assert_array(sim.units.map(func(u: BattleUnit) -> int: return u.spd_flat)).is_equal([0, 0, 25])
	assert_object(sim.units[2].affix).is_same(hasted)
	assert_object(sim.units[0].affix).is_null()


func test_hp_affix_raises_max_hp_at_battle_start() -> void:
	var bulwark := _affix([_bonus(FamilyBonus.Type.HP_PCT, 0.4)])
	var foe := F.troop(&"d", 100, 100, 1000)
	var sim := BattleSim.new(
		F.team([F.troop(&"a")]), F.team([foe]), 1, null, null, _affixes([bulwark])
	)
	assert_int(sim.units[1].max_hp).is_equal(roundi(foe.base_stats.hp * 1.4))


func test_affix_passive_fires_only_for_the_elite_with_itself_as_owner() -> void:
	var rally := F.passive(&"affix_rally", T.BATTLE_START, [F.status(EffectData.Status.ATK_UP, 99)])
	var events := (
		BattleSim
		. new(
			F.team([F.troop(&"a")]),
			F.team([F.troop(&"d0"), F.troop(&"d1")]),
			1,
			null,
			null,
			_affixes([_affix([], rally)])
		)
		. run()
	)
	var fired := F.of_type(events, E.PASSIVE_TRIGGERED)
	assert_int(fired.size()).is_equal(1)
	assert_int(fired[0].actor).is_equal(1)
	assert_array(fired[0].targets).is_equal([1])


func test_affix_text_names_the_elite_rule() -> void:
	var thorned: AffixData = load("res://data/affixes/thorned.tres")
	var bulwark: AffixData = load("res://data/affixes/bulwark.tres")
	assert_str(SkillText.affix(bulwark)).is_equal("Elite: +40% HP, +20% DEF.")
	assert_str(SkillText.affix(thorned)).starts_with("Elite. ")
