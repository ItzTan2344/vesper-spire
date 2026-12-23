class_name BattleHistory
extends RefCounted
## Pure snapshot and reconstruction for rewatchable recent battles.
## Stores built troop stats, skill levels, rules and battle seed so a replay stays faithful
## even after troops level up, gear moves, or a weekly Colossus Trial rotates.

const MAX_ENTRIES := 12
const STAT_COUNT := 8
const MODES := ["stage", "spire", "ascent", "duel", "trial", "skirmish", "draft"]


## Appends a finished battle snapshot to `save.battle_history` and returns the entry.
static func record(
	save: PlayerSave,
	stage: StageData,
	attackers: Array[TroopData],
	defenders: Array[TroopData],
	sim: BattleSim,
	battle_seed: int,
	catalog: Catalog,
	time: int,
	score := 0
) -> Dictionary:
	var mode := _mode_for(stage)
	var chapter := catalog.chapter_of(stage)
	var chapter_index := catalog.chapters.find(chapter) if chapter else -1
	var affix_ids: Array[String] = []
	for slot in PlayerSave.TEAM_SIZE:
		var affix := stage.affixes[slot] if slot < stage.affixes.size() else null
		affix_ids.append(String(affix.id) if affix else "")
	var boon_ids: Array[String] = []
	if stage.ascent:
		for id in save.ascent_boons:
			boon_ids.append(id)
	var orders: Array = []
	for given in sim.orders:
		orders.append([given.turn, String(given.order.id), given.target])
	var entry := {
		"mode": mode,
		"title": stage.display_name,
		"seed": battle_seed,
		"tactic": String(sim.tactic),
		"omen": String(stage.omen.id) if stage.omen else "",
		"affixes": affix_ids,
		"boons": boon_ids,
		"orders": orders,
		"chapter": chapter_index,
		"is_boss": stage.is_boss,
		"won": sim.winner == BattleSim.ATTACKER,
		"rounds": sim.round_num,
		"score": score,
		"time": time,
		"allies": _snapshot_team(attackers, save, stage.draft_round == 0),
		"enemies": _snapshot_team(defenders, save, false),
	}
	save.battle_history.append(entry)
	if save.battle_history.size() > MAX_ENTRIES:
		save.battle_history = save.battle_history.slice(-MAX_ENTRIES)
	return entry


## Reconstructs a replay bundle from a saved entry, or `{}` if required content is missing.
static func build_replay(entry: Dictionary, catalog: Catalog) -> Dictionary:
	if not is_valid_entry(entry):
		return {}
	var allies := _rebuild_team(entry.allies, catalog)
	var enemies := _rebuild_team(entry.enemies, catalog)
	if allies.is_empty() or enemies.is_empty():
		return {}
	var stage := StageData.new()
	stage.display_name = String(entry.title)
	stage.is_boss = bool(entry.get("is_boss", false))
	var mode := String(entry.mode)
	if mode == "trial":
		stage.trial_week = 1
	elif mode == "duel":
		stage.duel_slot = 1
	elif mode == "draft":
		stage.draft_round = 1
	elif mode == "ascent":
		stage.ascent = true
	var omen_id := String(entry.get("omen", ""))
	if omen_id != "" and catalog.omens.has(StringName(omen_id)):
		stage.omen = catalog.omens[StringName(omen_id)]
	var affix_list: Array[AffixData] = []
	for raw_id: Variant in entry.get("affixes", []):
		var id := String(raw_id)
		affix_list.append(catalog.affixes.get(StringName(id)) if id != "" else null)
	stage.affixes = affix_list
	var boon_bonuses: Array[FamilyBonus] = []
	for raw_boon: Variant in entry.get("boons", []):
		var boon_id := StringName(String(raw_boon))
		for boon in catalog.boons:
			if boon.id == boon_id:
				boon_bonuses.append_array(boon.bonuses)
				break
	stage.boons = boon_bonuses
	var chapter_index := int(entry.get("chapter", -1))
	var chapter: ChapterData = (
		catalog.chapters[chapter_index]
		if chapter_index >= 0 and chapter_index < catalog.chapters.size()
		else null
	)
	var tactic := StringName(String(entry.get("tactic", "")))
	if not Tactics.IDS.has(tactic):
		tactic = &""
	var orders: Array[Dictionary] = []
	for raw: Array in entry.get("orders", []):
		var order := catalog.order(StringName(String(raw[1])))
		if not order or (order.needs_target() and int(raw[2]) < 0):
			return {}
		orders.append({"turn": int(raw[0]), "order": order, "target": int(raw[2])})
	return {
		"stage": stage,
		"attackers": allies,
		"defenders": enemies,
		"seed": int(entry.seed),
		"tactic": tactic,
		"orders": orders,
		"chapter": chapter,
		"mode": mode,
		"won": bool(entry.won),
		"rounds": int(entry.rounds),
		"score": int(entry.get("score", 0)),
	}


static func mode_label(mode: String) -> String:
	match mode:
		"spire":
			return "Spire"
		"ascent":
			return "Ascent"
		"duel":
			return "Duel"
		"trial":
			return "Trial"
		"skirmish":
			return "Skirmish"
		"draft":
			return "Draft"
		_:
			return "Campaign"


static func is_valid_entry(entry: Variant) -> bool:
	if not entry is Dictionary:
		return false
	var mode: Variant = entry.get("mode", "")
	if not mode is String or not MODES.has(mode):
		return false
	if not (entry.get("title") is String and entry.get("won") is bool):
		return false
	if not (_is_int(entry.get("seed")) and _is_int(entry.get("rounds"))):
		return false
	if not (_is_int(entry.get("time", 0)) and _is_int(entry.get("score", 0))):
		return false
	if not _valid_team(entry.get("allies")) or not _valid_team(entry.get("enemies")):
		return false
	return _valid_orders(entry.get("orders", []), entry.allies, entry.enemies)


## Entries saved before Update 072 have no orders. A target must be a unit in the battle.
static func _valid_orders(orders: Variant, allies: Array, enemies: Array) -> bool:
	if not orders is Array:
		return false
	var units := (allies + enemies).filter(func(slot: Variant) -> bool: return slot != null).size()
	return orders.all(
		func(raw: Variant) -> bool:
			return (
				raw is Array
				and raw.size() == 3
				and _is_int(raw[0])
				and raw[1] is String
				and _is_int(raw[2])
				and raw[2] >= -1
				and raw[2] < units
			)
	)


static func _mode_for(stage: StageData) -> String:
	if stage.trial_week:
		return "trial"
	if stage.draft_round:
		return "draft"
	if stage.duel_slot:
		return "duel"
	if stage.ascent:
		return "ascent"
	if stage.spire_floor:
		return "spire"
	return "stage"


static func _snapshot_team(team: Array[TroopData], save: PlayerSave, use_owned: bool) -> Array:
	var result: Array = []
	for slot in PlayerSave.TEAM_SIZE:
		var troop := team[slot] if slot < team.size() else null
		if troop == null:
			result.append(null)
			continue
		var s := troop.base_stats
		var skill_levels: Array[int] = [1, 1]
		if use_owned and save.troops.has(troop.id):
			var owned: PlayerSave.OwnedTroop = save.troops[troop.id]
			skill_levels = [owned.skill_levels[0], owned.skill_levels[1]]
		(
			result
			. append(
				{
					"id": String(troop.id),
					"stats":
					[
						s.hp,
						s.atk,
						s.def,
						s.spd,
						s.crit_rate,
						s.crit_dmg,
						s.effectiveness,
						s.resistance,
					],
					"skills": skill_levels,
				}
			)
		)
	return result


static func _rebuild_team(slots: Array, catalog: Catalog) -> Array[TroopData]:
	var result: Array[TroopData] = []
	var has_any := false
	for slot in PlayerSave.TEAM_SIZE:
		var raw: Variant = slots[slot] if slot < slots.size() else null
		if raw == null:
			result.append(null)
			continue
		var id := StringName(String(raw.id))
		if not catalog.troops.has(id):
			return []
		var base: TroopData = catalog.troops[id]
		var copy: TroopData = base.duplicate()
		var s := StatBlock.new()
		var stats: Array = raw.stats
		s.hp = int(stats[0])
		s.atk = int(stats[1])
		s.def = int(stats[2])
		s.spd = int(stats[3])
		s.crit_rate = float(stats[4])
		s.crit_dmg = float(stats[5])
		s.effectiveness = float(stats[6])
		s.resistance = float(stats[7])
		copy.base_stats = s
		var skills: Array = raw.get("skills", [1, 1])
		copy.skill_1 = Leveling.skill_at(base.skill_1, int(skills[0]), catalog.balance)
		copy.skill_2 = Leveling.skill_at(base.skill_2, int(skills[1]), catalog.balance)
		result.append(copy)
		has_any = true
	return result if has_any else ([] as Array[TroopData])


static func _valid_team(team: Variant) -> bool:
	if not team is Array or team.size() != PlayerSave.TEAM_SIZE:
		return false
	var any_unit := false
	for slot: Variant in team:
		if slot == null:
			continue
		if not slot is Dictionary or not slot.get("id") is String or String(slot.id) == "":
			return false
		var stats: Variant = slot.get("stats")
		if not stats is Array or stats.size() != STAT_COUNT:
			return false
		for value: Variant in stats:
			if not (value is int or (value is float and is_finite(value))):
				return false
		var skills: Variant = slot.get("skills", [1, 1])
		if not skills is Array or skills.size() != 2:
			return false
		if not (_is_int(skills[0]) and _is_int(skills[1])):
			return false
		any_unit = true
	return any_unit


static func _is_int(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and floor(value) == value)
