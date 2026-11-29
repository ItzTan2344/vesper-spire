class_name Leveling
extends RefCounted
## Level → stats. Pure functions, shared by stage enemies (M5) and player troops (M6).


## HP, ATK and DEF scale with level. SPD and the rate stats don't.
static func stats_at(base: StatBlock, level: int, growth: float) -> StatBlock:
	var mult := 1.0 + growth * (level - 1)
	var result: StatBlock = base.duplicate()
	result.hp = roundi(base.hp * mult)
	result.atk = roundi(base.atk * mult)
	result.def = roundi(base.def * mult)
	return result


## A copy of `troop` at `level`, sharing its skills. Feed it to BattleSim like any troop.
static func troop_at(troop: TroopData, level: int, balance: BalanceData) -> TroopData:
	var result: TroopData = troop.duplicate()
	result.base_stats = stats_at(troop.base_stats, level, balance.growth)
	return result


## Each troop of a slot-indexed team at `level`. Empty slots stay null.
static func team_at(team: Array[TroopData], level: int, balance: BalanceData) -> Array[TroopData]:
	var result: Array[TroopData] = []
	for troop in team:
		result.append(troop_at(troop, level, balance) if troop else null)
	return result


## An owned troop ready for battle: level scaling, then flat gear stats, then skill levels.
## `skill_levels` holds the Skill 1 and Skill 2 levels.
static func build(
	troop: TroopData,
	level: int,
	skill_levels: Array[int],
	gear: Array[GearData],
	balance: BalanceData
) -> TroopData:
	var result := troop_at(troop, level, balance)
	for piece in gear:
		_add_stats(result.base_stats, piece.stats)
	result.skill_1 = skill_at(troop.skill_1, skill_levels[0], balance)
	result.skill_2 = skill_at(troop.skill_2, skill_levels[1], balance)
	return result


## A copy of `skill` whose damage and heal multipliers grow with its level.
static func skill_at(skill: SkillData, skill_level: int, balance: BalanceData) -> SkillData:
	if skill == null or skill_level <= 1:
		return skill
	var mult := 1.0 + balance.skill_bonus_per_level * (skill_level - 1)
	var result: SkillData = skill.duplicate()
	var effects: Array[EffectData] = []
	for effect in skill.effects:
		var copy: EffectData = effect.duplicate()
		if effect.type != EffectData.Type.APPLY_STATUS:
			copy.multiplier *= mult
		effects.append(copy)
	result.effects = effects
	return result


static func _add_stats(stats: StatBlock, bonus: StatBlock) -> void:
	stats.hp += bonus.hp
	stats.atk += bonus.atk
	stats.def += bonus.def
	stats.spd += bonus.spd
	stats.crit_rate += bonus.crit_rate
	stats.crit_dmg += bonus.crit_dmg
	stats.effectiveness += bonus.effectiveness
	stats.resistance += bonus.resistance
