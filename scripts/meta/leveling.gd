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


## Stats for an owned troop: level scaling plus equipped gear and set bonuses.
static func stats_for(
	troop: TroopData, level: int, gear: Array[GearData], balance: BalanceData
) -> StatBlock:
	var result := stats_at(troop.base_stats, level, balance.growth)
	for piece in gear:
		_add_stats(result, piece.stats)
	for entry in active_gear_sets(gear):
		var gear_set: GearSetData = entry.set
		if entry.count >= 2 and gear_set.bonus_2:
			_add_stats(result, gear_set.bonus_2)
		if entry.count >= 3 and gear_set.bonus_3:
			_add_stats(result, gear_set.bonus_3)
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
	var result: TroopData = troop.duplicate()
	result.base_stats = stats_for(troop, level, gear, balance)
	result.skill_1 = skill_at(troop.skill_1, skill_levels[0], balance)
	result.skill_2 = skill_at(troop.skill_2, skill_levels[1], balance)
	return result


## Counts equipped pieces per GearSetData. Returns [{"set": GearSetData, "count": int}].
static func active_gear_sets(gear: Array[GearData]) -> Array[Dictionary]:
	var sets := {}
	var counts := {}
	for piece in gear:
		if piece and piece.gear_set:
			var id := piece.gear_set.id
			sets[id] = piece.gear_set
			counts[id] = counts.get(id, 0) + 1
	var ids: Array = sets.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var result: Array[Dictionary] = []
	for id: StringName in ids:
		result.append({"set": sets[id], "count": counts[id]})
	return result


## A copy of `skill` whose damage, heal and beast multipliers grow with its level.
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
	result.beast_power *= mult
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
