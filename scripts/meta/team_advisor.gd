class_name TeamAdvisor
extends RefCounted
## Suggests the owned team that fares best against one stage. It simulates every combination
## of the strongest owned troops, so it counters elements and synergies a rank sort can't see.
## Pure: reads the save, changes nothing.

## Owned troops tried, strongest first. C(8, 4) = 70 combinations.
const POOL_SIZE := 8
## Fights simulated per combination.
const FIGHTS := 6


## {"team": ids in slot order, "chance": win share 0.0-1.0, "current": the saved team's share}.
## "team" is empty when nothing is owned.
static func suggest(save: PlayerSave, stage: StageData, catalog: Catalog) -> Dictionary:
	var pool := _pool(save, catalog)
	var best := {"team": [], "chance": -1.0, "hp": -1.0}
	for combo in _combinations(pool, mini(PlayerSave.TEAM_SIZE, pool.size())):
		var score := _score(save, StageFlow.formation(combo, catalog), stage, catalog)
		if score.chance > best.chance or (score.chance == best.chance and score.hp > best.hp):
			best = {
				"team": StageFlow.formation(combo, catalog), "chance": score.chance, "hp": score.hp
			}
	var current := StageFlow.win_chance(save, stage, catalog, FIGHTS)
	return {"team": best.team, "chance": maxf(best.chance, 0.0), "current": current}


## The save's owned troops, strongest first by their built stats.
static func _pool(save: PlayerSave, catalog: Catalog) -> Array[StringName]:
	var power := {}
	for id: StringName in save.troops:
		var stats := StageFlow.owned_troop(save, id, catalog).base_stats
		power[id] = stats.hp + 4 * stats.atk + 3 * stats.def
	var ids: Array[StringName] = []
	ids.assign(power.keys())
	ids.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			return power[a] > power[b] if power[a] != power[b] else String(a) < String(b)
	)
	return ids.slice(0, POOL_SIZE)


static func _combinations(pool: Array[StringName], size: int, start := 0) -> Array[Array]:
	var result: Array[Array] = []
	if size == 0:
		result.append([])
		return result
	for i in range(start, pool.size() - size + 1):
		for rest in _combinations(pool, size - 1, i + 1):
			result.append([pool[i]] + rest)
	return result


## Win share and average surviving HP share over FIGHTS fixed seeds.
static func _score(save: PlayerSave, ids: Array, stage: StageData, catalog: Catalog) -> Dictionary:
	var team: Array[TroopData] = []
	for id: StringName in ids:
		team.append(StageFlow.owned_troop(save, id, catalog))
	var foes := StageFlow.enemy_team(stage, catalog.balance)
	var wins := 0
	var hp := 0.0
	for battle_seed in FIGHTS:
		var sim := BattleSim.new(
			team, foes, battle_seed, catalog.balance, stage.omen, stage.affixes, stage.boons
		)
		sim.tactic = save.tactic
		sim.run(false)
		wins += int(sim.winner == BattleSim.ATTACKER)
		hp += BattleStats.hp_left(sim.units, BattleSim.ATTACKER)
	return {"chance": float(wins) / FIGHTS, "hp": hp / FIGHTS}
