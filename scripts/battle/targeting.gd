class_name Targeting
extends RefCounted
## Picks skill targets. All randomness comes from the battle's seeded RNG.


## `source` is the unit that set off a passive's trigger, for TRIGGER_SOURCE.
static func pick(
	skill: SkillData,
	actor: BattleUnit,
	units: Array[BattleUnit],
	rng: RandomNumberGenerator,
	source: BattleUnit = null,
	tactic: StringName = &"",
) -> Array[BattleUnit]:
	var foes: Array[BattleUnit] = []
	var allies: Array[BattleUnit] = []
	for unit in units:
		if unit.is_alive():
			if unit.side == actor.side:
				allies.append(unit)
			else:
				foes.append(unit)

	var result: Array[BattleUnit] = []
	match skill.target_type:
		SkillData.TargetType.ENEMY:
			match tactic:
				&"execute":
					result = _lowest_hp(foes)
				&"raid":
					result = rearmost(foes, rng)
				_:
					result = frontmost(foes, rng)
		SkillData.TargetType.ALL_ENEMIES:
			result = foes
		SkillData.TargetType.RANDOM_ENEMIES:
			result = _shuffled(foes, rng).slice(0, skill.target_count)
		SkillData.TargetType.LOWEST_HP_ENEMY:
			result = _lowest_hp(foes)
		SkillData.TargetType.ROW:
			for unit in foes:
				if unit.row() == skill.target_row:
					result.append(unit)
			if result.is_empty():
				result = frontmost(foes, rng)
		SkillData.TargetType.SELF:
			result = [actor]
		SkillData.TargetType.LOWEST_HP_ALLY:
			result = _lowest_hp(allies)
		SkillData.TargetType.ALL_ALLIES:
			result = allies
		SkillData.TargetType.TRIGGER_SOURCE:
			if source and source.is_alive():
				result = [source]
	return result


## Default rule: a random living unit from the frontmost occupied row.
## Front alive -> Front. Else a coin flip between living Middles. Else Back.
static func frontmost(foes: Array[BattleUnit], rng: RandomNumberGenerator) -> Array[BattleUnit]:
	var candidates: Array[BattleUnit] = []
	for unit in foes:
		if candidates.is_empty() or unit.row() < candidates[0].row():
			candidates = [unit]
		elif unit.row() == candidates[0].row():
			candidates.append(unit)
	if candidates.size() > 1:
		candidates = [candidates[rng.randi_range(0, candidates.size() - 1)]]
	return candidates


## The Raid tactic: a random living unit from the rearmost occupied row.
static func rearmost(foes: Array[BattleUnit], rng: RandomNumberGenerator) -> Array[BattleUnit]:
	var candidates: Array[BattleUnit] = []
	for unit in foes:
		if candidates.is_empty() or unit.row() > candidates[0].row():
			candidates = [unit]
		elif unit.row() == candidates[0].row():
			candidates.append(unit)
	if candidates.size() > 1:
		candidates = [candidates[rng.randi_range(0, candidates.size() - 1)]]
	return candidates


## Lowest HP percentage. Ties go to the earlier slot.
static func _lowest_hp(units: Array[BattleUnit]) -> Array[BattleUnit]:
	var result: Array[BattleUnit] = []
	for unit in units:
		if result.is_empty() or unit.hp_ratio() < result[0].hp_ratio():
			result = [unit]
	return result


static func _shuffled(units: Array[BattleUnit], rng: RandomNumberGenerator) -> Array[BattleUnit]:
	var result: Array[BattleUnit] = units.duplicate()
	for i in range(result.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: BattleUnit = result[i]
		result[i] = result[j]
		result[j] = swap
	return result
