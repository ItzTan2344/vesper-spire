extends RefCounted
## Builds test troops and skills in code, so tests don't depend on content .tres files.


static func troop(
	id: StringName, spd := 100, atk := 100, hp := 1000, element := &"fire"
) -> TroopData:
	var result := TroopData.new()
	result.id = id
	result.element = element
	result.base_stats = StatBlock.new()
	result.base_stats.hp = hp
	result.base_stats.atk = atk
	result.base_stats.spd = spd
	result.base_stats.crit_dmg = 1.5
	result.basic = skill(&"basic")
	return result


static func skill(
	id: StringName,
	cooldown := 0,
	multiplier := 1.0,
	target_type := SkillData.TargetType.ENEMY,
) -> SkillData:
	var effect := EffectData.new()
	effect.type = EffectData.Type.DAMAGE
	effect.multiplier = multiplier
	var result := SkillData.new()
	result.id = id
	result.cooldown = cooldown
	result.target_type = target_type
	result.effects = [effect]
	return result


static func effect(type: EffectData.Type, multiplier := 1.0) -> EffectData:
	var result := EffectData.new()
	result.type = type
	result.multiplier = multiplier
	return result


static func status(
	which: EffectData.Status, duration := 2, value := 0.3, chance := 1.0
) -> EffectData:
	var result := effect(EffectData.Type.APPLY_STATUS, value)
	result.status = which
	result.duration = duration
	result.chance = chance
	return result


## A skill built from explicit effects (DAMAGE-only skills come from skill()).
static func custom_skill(
	id: StringName, effects: Array, target_type := SkillData.TargetType.ENEMY, cooldown := 0
) -> SkillData:
	var result := SkillData.new()
	result.id = id
	result.cooldown = cooldown
	result.target_type = target_type
	result.effects.assign(effects)
	return result


static func passive(
	id: StringName,
	trigger: SkillData.Trigger,
	effects: Array,
	target_type := SkillData.TargetType.SELF,
	trigger_condition: ConditionData = null,
) -> SkillData:
	var result := custom_skill(id, effects, target_type)
	result.trigger = trigger
	result.trigger_condition = trigger_condition
	return result


static func condition(type: ConditionData.Type, family: StringName) -> ConditionData:
	var result := ConditionData.new()
	result.type = type
	result.family = family
	return result


static func of_type(events: Array[BattleEvent], type: BattleEvent.Type) -> Array[BattleEvent]:
	var result: Array[BattleEvent] = []
	for event in events:
		if event.type == type:
			result.append(event)
	return result


static func team(troops: Array) -> Array[TroopData]:
	var result: Array[TroopData] = []
	result.assign(troops)
	return result


## TURN_START actors, in order, for one round (or every round when round_num is 0).
static func turn_actors(events: Array[BattleEvent], round_num := 0) -> Array[int]:
	var result: Array[int] = []
	for event in events:
		if event.type == BattleEvent.Type.TURN_START:
			if round_num == 0 or event.round_num == round_num:
				result.append(event.actor)
	return result
