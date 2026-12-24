class_name PlaytestBot
extends RefCounted
## Runs one reproducible account. Milestones are emitted before their UI actions.

signal milestone(kind: String, account: PlayerSave, stage: StageData, rng_state: int)

const STRATEGIES := ["greedy", "spread", "minimal", "random"]
const ATTEMPT_LIMIT := 50
const PACING := preload("res://tests/content/pacing_test.gd")

var catalog: Catalog
var save: PlayerSave
var rng := RandomNumberGenerator.new()
var strategy: String
var pulls := 0
var turns := 0
var income := {"gold": 0, "crystals": 0, "xp_potions": 0}
var spent := {"gold": 0, "crystals": 0, "xp_potions": 0}
var battles := {}
var saw_repeat := false


func _init(content: Catalog, policy: String, run_seed: int, account: PlayerSave = null) -> void:
	catalog = content
	strategy = policy
	rng.seed = run_seed
	save = account if account else PlayerSave.fresh(content)


func run(reload_midway := true, checkpoint := Callable()) -> Dictionary:
	var report := {
		"strategy": strategy,
		"seed": rng.seed,
		"status": "complete",
		"reason": "",
		"cleared": [],
		"stages": [],
		"battles": battles,
		"income": income,
		"spent": spent
	}
	var stages := catalog.stages
	for index in stages.size():
		var stage := stages[index]
		var row := {"id": stage.id, "attempts": 0, "farm_battles": 0}
		report.stages.append(row)
		var reason := _invalid_state(index)
		if reason.is_empty():
			reason = _advance(index, row)
		row.merge(
			{
				"turns": turns,
				"pulls": pulls,
				"crystals_spent": spent.crystals,
				"team": save.team.duplicate()
			}
		)
		if reason.is_empty() and reload_midway and index == floori(stages.size() / 2.0):
			var before := JSON.stringify(save.to_dict())
			var loaded: PlayerSave
			if checkpoint.is_valid():
				loaded = checkpoint.call(save)
			else:
				loaded = PlayerSave.from_dict(JSON.parse_string(before))
			if loaded == null or JSON.stringify(loaded.to_dict()) != before:
				reason = "save round trip changed account"
			else:
				save = loaded
		if not reason.is_empty():
			report.status = "stuck" if reason in ["no troops", "attempt limit"] else "error"
			report.reason = reason
			report["stopped_at"] = stage.id
			break
		report.cleared.append(stage.id)
	return report


func _invalid_state(index: int) -> String:
	if save.troops.is_empty():
		return "no troops"
	if save.gold < 0 or save.crystals < 0 or save.xp_potions < 0 or save.universal_shards < 0:
		return "negative currency"
	if not catalog.troops.has_all(save.troops.keys()):
		return "unknown troop"
	if not _valid_team():
		return "invalid team"
	if not _valid_progress(index):
		return "stage locked"
	return ""


func _valid_team() -> bool:
	var seen := {}
	for id in save.team:
		if id and (seen.has(id) or not save.troops.has(id)):
			return false
		seen[id] = true
	return save.team.size() == PlayerSave.TEAM_SIZE


func _valid_progress(index: int) -> bool:
	var stages := catalog.stages
	if save.cleared.size() > stages.size():
		return false
	for i in save.cleared.size():
		if not save.cleared.has(stages[i].id):
			return false
	return StageFlow.is_unlocked(save, catalog.stages, index)


func _advance(index: int, row: Dictionary) -> String:
	var stages := catalog.stages
	var farm_index := index - 1
	for attempt in ATTEMPT_LIMIT:
		_prepare(attempt > 0)
		var problem := _invalid_state(index)
		if problem:
			return problem
		row.attempts += 1
		if _fight(stages[index], true):
			return _invalid_state(index)
		if attempt + 1 == ATTEMPT_LIMIT or index == 0:
			continue
		var farm := stages[farm_index]
		if not saw_repeat:
			milestone.emit("repeat", save, farm, rng.state)
			saw_repeat = true
		var team := StageFlow.player_team(save, catalog)
		var foes := StageFlow.enemy_team(farm, catalog.balance)
		for repeat_index in 5:
			row.farm_battles += 1
			if not _fight(farm, false, team, foes):
				if repeat_index == 0:
					farm_index = maxi(0, farm_index - 1)
				break
	return "attempt limit"


func _fight(
	stage: StageData, frontier: bool, team: Array[TroopData] = [], foes: Array[TroopData] = []
) -> bool:
	var battle_seed := rng.randi()
	if frontier and battle_seed == 0:
		battle_seed = 1  # The battle screen reserves zero for an unseeded exhibition.
	var sim := BattleSim.new(
		team if team else StageFlow.player_team(save, catalog),
		foes if foes else StageFlow.enemy_team(stage, catalog.balance),
		battle_seed,
		catalog.balance,
		stage.omen,
		stage.affixes
	)
	sim.run(false)
	turns += sim.turns
	var won := sim.winner == BattleSim.ATTACKER
	if frontier and won:
		milestone.emit("battle", save, stage, battle_seed)
	var totals: Dictionary = battles.get_or_add(stage.id, {"wins": 0, "played": 0})
	totals.played += 1
	totals.wins += int(won)
	var crystals_before := save.crystals
	var gained := StageFlow.resolve(save, stage, won, catalog, rng)
	income.gold += gained.gold
	income.xp_potions += gained.xp_potions
	# Mission rewards count as income too.
	var gold_before := save.gold
	var potions_before := save.xp_potions
	PACING.end_day_if_done(save, catalog)
	income.gold += save.gold - gold_before
	income.xp_potions += save.xp_potions - potions_before
	income.crystals += save.crystals - crystals_before
	return won


func _prepare(after_loss: bool) -> void:
	var balance := catalog.balance
	var cost := catalog.banner.cost
	var economy_before := [save.gold, save.xp_potions]
	while cost > 0 and save.crystals >= cost and (strategy != "minimal" or after_loss):
		if pulls == 0:
			milestone.emit("summon", save, null, rng.state)
		var crystals_before := save.crystals
		Summon.pull(save, catalog, 1, rng)
		pulls += 1
		spent.crystals += cost
		income.crystals += save.crystals - crystals_before + cost
		if strategy == "minimal":
			break

	var ids: Array = save.troops.keys()
	if strategy == "greedy":
		var strength := {}
		for id: StringName in ids:
			var stats := StageFlow.owned_troop(save, id, catalog).base_stats
			strength[id] = stats.hp * stats.atk
		ids.sort_custom(
			func(a: StringName, b: StringName) -> bool:
				return (
					strength[a] > strength[b]
					if strength[a] != strength[b]
					else String(a) < String(b)
				)
		)
	else:
		ids = StageFlow.ranked_troops(save, catalog)
	if strategy == "random":
		ids = ids.slice(0, mini(8, ids.size()))
		for i in range(ids.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var temp: Variant = ids[i]
			ids[i] = ids[j]
			ids[j] = temp
		ids = ids.slice(0, PlayerSave.TEAM_SIZE)
		for slot in PlayerSave.TEAM_SIZE:
			save.team[slot] = ids[slot] if slot < ids.size() else &""
	else:
		ids = StageFlow.place_team(save, ids, catalog)
	for id: StringName in ids:
		while Upgrades.star_up(save, id, balance):
			pass
	if strategy != "minimal" or after_loss:
		var changed := true
		while changed:
			changed = false
			for id: StringName in ids:
				while Upgrades.level_up(save, id, balance):
					changed = true
					if strategy in ["spread", "minimal"]:
						break
			if strategy == "minimal":
				break
		for id: StringName in ids:
			for skill in 2:
				Upgrades.skill_up(save, id, skill, catalog)
	spent.gold += economy_before[0] - save.gold
	spent.xp_potions += economy_before[1] - save.xp_potions
	# JSON object keys can reload in lexical order (e.g. "10" before "2").
	var gear_ids := save.gear.keys()
	gear_ids.sort()
	for uid: int in gear_ids:
		if save.gear_owner(uid) in ids:
			continue
		var piece: GearData = catalog.gear[save.gear[uid]]
		for id: StringName in ids:
			var worn: int = save.troops[id].gear.get(piece.slot, 0)
			if not worn or catalog.gear[save.gear[worn]].tier < piece.tier:
				Upgrades.equip(save, id, uid, catalog)
				break
