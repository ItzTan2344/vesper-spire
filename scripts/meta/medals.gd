class_name Medals
extends RefCounted
## Stage medals: optional goals on a campaign win, kept once earned. Pure apart from the save.


## The medals of a campaign stage: the shared ones, then its challenge. Empty for other fights.
static func for_stage(stage: StageData, catalog: Catalog) -> Array[MedalData]:
	var index := catalog.stages.find(stage)
	var result: Array[MedalData] = []
	if index < 0:
		return result
	var challenges: Array[MedalData] = []
	for medal in catalog.medals:
		if medal.every_stage:
			result.append(medal)
		else:
			challenges.append(medal)
	if challenges:
		result.append(challenges[index % challenges.size()])
	return result


static func has(save: PlayerSave, stage: StageData, medal: MedalData) -> bool:
	return save.medals.get(stage.id, []).has(String(medal.id))


static func total(save: PlayerSave) -> int:
	return save.medals.values().reduce(
		func(sum: int, ids: Array) -> int: return sum + ids.size(), 0
	)


static func possible(catalog: Catalog) -> int:
	return catalog.stages.reduce(
		func(sum: int, stage: StageData) -> int: return sum + for_stage(stage, catalog).size(), 0
	)


## Records what a finished fight earned and returns the medals that are new.
static func earn(
	save: PlayerSave, stage: StageData, sim: BattleSim, catalog: Catalog
) -> Array[MedalData]:
	var fresh: Array[MedalData] = []
	if sim.winner != BattleSim.ATTACKER:
		return fresh
	for medal in for_stage(stage, catalog):
		if not has(save, stage, medal) and is_met(medal, stage, sim, save):
			save.medals.get_or_add(stage.id, []).append(String(medal.id))
			fresh.append(medal)
	return fresh


## Whether a won fight meets `medal`. Troop levels come from the save.
static func is_met(medal: MedalData, stage: StageData, sim: BattleSim, save: PlayerSave) -> bool:
	var allies := sim.units.filter(
		func(unit: BattleUnit) -> bool: return unit.side == BattleSim.ATTACKER
	)
	match medal.kind:
		MedalData.Kind.NO_LOSSES:
			return allies.all(func(unit: BattleUnit) -> bool: return unit.is_alive())
		MedalData.Kind.MAX_ROUNDS:
			return sim.round_num <= medal.value
		MedalData.Kind.MAX_TROOPS:
			return allies.size() <= medal.value
		MedalData.Kind.NO_LEGENDARIES:
			return allies.all(
				func(unit: BattleUnit) -> bool: return unit.troop.rarity != &"legendary"
			)
		MedalData.Kind.FAMILY:
			var counts := {}
			for unit: BattleUnit in allies:
				counts[unit.troop.family] = counts.get(unit.troop.family, 0) + 1
			return counts.values().max() >= medal.value
		MedalData.Kind.STAGE_LEVEL:
			return allies.all(
				func(unit: BattleUnit) -> bool:
					return save.troops[unit.troop.id].level <= stage.level
			)
	return false
