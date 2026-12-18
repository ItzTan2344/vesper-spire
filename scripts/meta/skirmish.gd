class_name Skirmish
extends RefCounted
## Pure Practice Skirmish sandbox: build custom enemy squads at any level with any Omen,
## run instant multi-battle simulations, or launch a zero-stakes live fight.


static func team_avg_level(save: PlayerSave) -> int:
	var total := 0
	var count := 0
	for id in save.team:
		if id and save.troops.has(id):
			total += save.troops[id].level
			count += 1
	return maxi(1, roundi(float(total) / count)) if count > 0 else 1


static func mirror_ids(save: PlayerSave) -> Array[StringName]:
	var result: Array[StringName] = []
	for slot in PlayerSave.TEAM_SIZE:
		result.append(save.team[slot] if slot < save.team.size() else &"")
	return result


static func random_ids(catalog: Catalog, rng: RandomNumberGenerator) -> Array[StringName]:
	var pool: Array = catalog.troops.keys()
	pool.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var picked: Array[StringName] = []
	var used := {}
	for _i in PlayerSave.TEAM_SIZE:
		if used.size() >= pool.size():
			picked.append(&"")
			continue
		var idx := rng.randi_range(0, pool.size() - 1)
		while used.has(idx):
			idx = (idx + 1) % pool.size()
		used[idx] = true
		picked.append(pool[idx])
	return picked


static func max_level(balance: BalanceData) -> int:
	return balance.levels_per_star * (balance.max_stars + 1)


static func build_stage(
	enemy_ids: Array[StringName], level: int, omen_id: StringName, catalog: Catalog
) -> StageData:
	var clamped := clampi(level, 1, max_level(catalog.balance))
	var stage := StageData.new()
	stage.id = &"skirmish"
	stage.display_name = "Practice Skirmish (Lv %d)" % clamped
	stage.level = clamped
	var enemies: Array[TroopData] = []
	for slot in PlayerSave.TEAM_SIZE:
		var id: StringName = enemy_ids[slot] if slot < enemy_ids.size() else &""
		enemies.append(catalog.troops.get(id) if id else null)
	stage.enemies = enemies
	if omen_id and catalog.omens.has(omen_id):
		stage.omen = catalog.omens[omen_id]
	return stage


## Runs `fights` headless simulations of the player's current team against the custom squad.
static func simulate(
	save: PlayerSave,
	enemy_ids: Array[StringName],
	level: int,
	omen_id: StringName,
	catalog: Catalog,
	fights := 20,
	base_seed := 1
) -> Dictionary:
	var stage := build_stage(enemy_ids, level, omen_id, catalog)
	var attackers := StageFlow.player_team(save, catalog)
	var defenders := StageFlow.enemy_team(stage, catalog.balance)
	var has_ally := attackers.any(func(t: TroopData) -> bool: return t != null)
	var has_enemy := defenders.any(func(t: TroopData) -> bool: return t != null)
	if not has_ally or not has_enemy or fights <= 0:
		return {"wins": 0, "fights": 0, "win_rate": 0.0, "avg_rounds": 0.0}
	var wins := 0
	var total_rounds := 0
	for i in fights:
		var sim := BattleSim.new(attackers, defenders, base_seed + i, catalog.balance, stage.omen)
		sim.tactic = save.tactic
		sim.run(false)
		if sim.winner == BattleSim.ATTACKER:
			wins += 1
		total_rounds += sim.round_num
	return {
		"wins": wins,
		"fights": fights,
		"win_rate": float(wins) / fights,
		"avg_rounds": float(total_rounds) / fights,
	}


## Builds a replay-compatible skirmish entry so BattleScreen runs it with zero save mutation.
static func build_entry(
	save: PlayerSave,
	enemy_ids: Array[StringName],
	level: int,
	omen_id: StringName,
	battle_seed: int,
	catalog: Catalog
) -> Dictionary:
	var stage := build_stage(enemy_ids, level, omen_id, catalog)
	var attackers := StageFlow.player_team(save, catalog)
	var defenders := StageFlow.enemy_team(stage, catalog.balance)
	return {
		"mode": "skirmish",
		"title": stage.display_name,
		"seed": battle_seed,
		"tactic": String(save.tactic),
		"omen": String(omen_id) if stage.omen else "",
		"affixes": ["", "", "", ""],
		"boons": [],
		"chapter": 0,
		"is_boss": false,
		"won": false,
		"rounds": 0,
		"score": 0,
		"time": 0,
		"allies": BattleHistory._snapshot_team(attackers, save, true),
		"enemies": BattleHistory._snapshot_team(defenders, save, false),
	}
