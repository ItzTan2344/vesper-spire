class_name StageFlow
extends RefCounted
## Stage unlocks, building the player's battle team, and stage rewards.

## Display bands for `win_chance`. They only choose a color and a word; no rule uses them.
const LIKELY_FROM := 0.75
const EVEN_FROM := 0.35
## Fights simulated per estimate.
const WIN_CHANCE_FIGHTS := 16


## `stages` is the play order (Catalog.stages). The first is always open; every other
## stage needs the one before it cleared, so a chapter opens when the last one is beaten.
static func is_unlocked(save: PlayerSave, stages: Array[StageData], index: int) -> bool:
	if index < 0 or index >= stages.size():
		return false
	return index == 0 or save.cleared.has(stages[index - 1].id)


## The player's team as battle-ready troops (level, gear and skill levels applied).
static func player_team(save: PlayerSave, catalog: Catalog) -> Array[TroopData]:
	var result: Array[TroopData] = []
	for id in save.team:
		result.append(owned_troop(save, id, catalog) if id else null)
	return result


## Supplying a slot previews replacing its gear, with zero representing an empty slot.
static func owned_troop(
	save: PlayerSave, id: StringName, catalog: Catalog, slot: StringName = &"", uid := 0
) -> TroopData:
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	var gear := _equipped_gear(save, owned, catalog, slot, uid)
	return Leveling.build(
		catalog.troops[id], owned.level, owned.skill_levels, gear, catalog.balance
	)


## Built stats for an owned troop without duplicating its TroopData or SkillData resources.
static func owned_stats(save: PlayerSave, id: StringName, catalog: Catalog) -> StatBlock:
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	var gear := _equipped_gear(save, owned, catalog)
	return Leveling.stats_for(catalog.troops[id], owned.level, gear, catalog.balance)


static func _equipped_gear(
	save: PlayerSave,
	owned: PlayerSave.OwnedTroop,
	catalog: Catalog,
	slot: StringName = &"",
	uid := 0
) -> Array[GearData]:
	var gear: Array[GearData] = []
	for worn_slot: StringName in owned.gear:
		if worn_slot != slot:
			var worn_uid: int = owned.gear[worn_slot]
			gear.append(Upgrades.gear_piece(save, worn_uid, catalog))
	if uid:
		gear.append(Upgrades.gear_piece(save, uid, catalog))
	return gear


static func enemy_team(stage: StageData, balance: BalanceData) -> Array[TroopData]:
	var team := Leveling.team_at(stage.enemies, stage.level, balance)
	if stage.hp_mult != 1.0:
		for troop in team:
			if troop:
				troop.base_stats.hp = roundi(troop.base_stats.hp * stage.hp_mult)
	return team


## Owned troop ids, strongest first: rarity, then level, then id.
static func ranked_troops(save: PlayerSave, catalog: Catalog) -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(save.troops.keys())
	ids.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			var rank_a := TroopData.RARITIES.find(catalog.troops[a].rarity)
			var rank_b := TroopData.RARITIES.find(catalog.troops[b].rarity)
			if rank_a != rank_b:
				return rank_a > rank_b
			var level_a: int = save.troops[a].level
			var level_b: int = save.troops[b].level
			if level_a != level_b:
				return level_a > level_b
			# StringName < compares interned pointers, not text.
			return String(a) < String(b)
	)
	return ids


## The first TEAM_SIZE of `ids` in slot order, highest base HP in Front (hit first).
static func formation(ids: Array, catalog: Catalog) -> Array:
	var picked := ids.slice(0, PlayerSave.TEAM_SIZE)
	picked.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			var hp_a: int = catalog.troops[a].base_stats.hp
			var hp_b: int = catalog.troops[b].base_stats.hp
			return hp_a > hp_b if hp_a != hp_b else String(a) < String(b)
	)
	return picked


## Fields the first TEAM_SIZE of `ids` in `formation` order. Returns the fielded ids.
static func place_team(save: PlayerSave, ids: Array, catalog: Catalog) -> Array:
	var picked := formation(ids, catalog)
	for slot in PlayerSave.TEAM_SIZE:
		save.team[slot] = picked[slot] if slot < picked.size() else &""
	return picked


static func has_team(save: PlayerSave) -> bool:
	return save.team.any(func(id: StringName) -> bool: return id != &"")


## The stage to offer after winning `stage`, or null: the next unlocked campaign stage, the next
## tower floor, or the Ascent's current floor (none while a boon is waiting to be picked).
static func next_stage(save: PlayerSave, stage: StageData, catalog: Catalog) -> StageData:
	if stage.ascent:
		if Ascent.is_running(save) and not Ascent.has_offer(save):
			return Ascent.stage(save, catalog)
		return null
	if stage.duel_slot or stage.trial_week or stage.draft_round:
		return null
	if stage.spire_floor:
		return Spire.stage_for(stage.spire_floor + 1, catalog)
	var idx := catalog.stages.find(stage)
	if idx >= 0 and is_unlocked(save, catalog.stages, idx + 1):
		return catalog.stages[idx + 1]
	return null


## Pays out any fight by its kind: campaign stage, Spire tower floor or Ascent floor.
static func resolve_fight(
	save: PlayerSave, stage: StageData, won: bool, catalog: Catalog, rng: RandomNumberGenerator
) -> StageReward:
	if stage.trial_week:
		# The score is recorded by the battle screen (Trial.record); a trial pays nothing.
		var none := StageReward.new()
		none.won = won
		return none
	if stage.ascent:
		return Ascent.resolve(save, stage, won, catalog)
	if stage.draft_round:
		return Draft.resolve(save, won, catalog)
	if stage.duel_slot:
		return Duel.resolve(save, stage, won, catalog)
	if stage.spire_floor:
		return Spire.resolve(save, stage, won, catalog)
	return resolve(save, stage, won, catalog, rng)


## Wins on `stage` that still pay shards today. 0 for a stage that pays none.
static func shard_wins_left(save: PlayerSave, stage: StageData, balance: BalanceData) -> int:
	if not stage.troop_shards and not stage.universal_shards:
		return 0
	return maxi(balance.shard_wins_per_day - save.daily_shard_wins.get(String(stage.id), 0), 0)


## Applies a battle's outcome to the save and returns what was gained. Crystals only come from the
## first clear, and shards from the day's first few wins (`Missions.sync` starts a new day).
static func resolve(
	save: PlayerSave, stage: StageData, won: bool, catalog: Catalog, rng: RandomNumberGenerator
) -> StageReward:
	var gained := StageReward.new()
	gained.won = won
	if won:
		save.battles_won += 1
	else:
		save.battles_lost += 1
		return gained
	var balance := catalog.balance
	var crystals_before := save.crystals
	var first := not save.cleared.has(stage.id)
	gained.first_clear = first
	gained.gold = stage.gold
	gained.crystals = stage.crystals + stage.first_clear_crystals if first else 0
	gained.xp_potions = stage.xp_potions
	var pays_shards := shard_wins_left(save, stage, balance) > 0
	if pays_shards:
		gained.universal_shards = stage.universal_shards
		var key := String(stage.id)
		save.daily_shard_wins[key] = save.daily_shard_wins.get(key, 0) + 1
	for piece in stage.gear_drops:
		if first or rng.randf() < balance.gear_repeat_chance:
			save.add_gear(piece.id)
			gained.gear.append(piece.id)
	for key in StageReward.CURRENCIES:
		save.set(key, save.get(key) + gained.get(key))
	if stage.boss_troop:
		if first:
			if Upgrades.add_troop(save, stage.boss_troop.id, balance) == "new":
				gained.boss = stage.boss_troop.id
		if pays_shards and save.troops.has(stage.boss_troop.id):
			Upgrades.add_boss_shards(save, stage.boss_troop.id, stage.troop_shards, balance)
			gained.troop_shards = stage.troop_shards
	save.cleared[stage.id] = true
	gained.crystals = save.crystals - crystals_before
	return gained


## The share (0.0-1.0) of `fights` simulated battles the current team wins on `stage`.
## The seeds are fixed, so the same team and stage always give the same number.
static func win_chance(
	save: PlayerSave, stage: StageData, catalog: Catalog, fights := WIN_CHANCE_FIGHTS
) -> float:
	if not has_team(save) or fights < 1:
		return 0.0
	var team := player_team(save, catalog)
	var foes := enemy_team(stage, catalog.balance)
	var wins := 0
	for battle_seed in fights:
		if simulate(save, stage, catalog, battle_seed, team, foes):
			wins += 1
	return float(wins) / fights


## The first campaign stage the player has not cleared, or null when all are.
static func first_uncleared(save: PlayerSave, catalog: Catalog) -> StageData:
	for stage in catalog.stages:
		if not save.cleared.has(stage.id):
			return stage
	return null


## "likely", "even" or "unlikely" for a `win_chance` value.
static func win_band(chance: float) -> StringName:
	if chance >= LIKELY_FROM:
		return &"likely"
	return &"even" if chance >= EVEN_FROM else &"unlikely"


## Runs one battle with no playback. Returns true if the player won.
static func simulate(
	save: PlayerSave,
	stage: StageData,
	catalog: Catalog,
	battle_seed: int,
	team: Array[TroopData] = [],
	foes: Array[TroopData] = []
) -> bool:
	var sim := BattleSim.new(
		team if team else player_team(save, catalog),
		foes if foes else enemy_team(stage, catalog.balance),
		battle_seed,
		catalog.balance,
		stage.omen,
		stage.affixes,
		stage.boons
	)
	sim.tactic = save.tactic
	sim.run(false)
	return sim.winner == BattleSim.ATTACKER


## Element matchups between the player's `team` and one `enemy`: {"strong": troops that hit it
## for extra damage, "weak": troops that hit it for less, "threatened": troops it hits hard}.
## Empty slots are skipped. Display only; the battle uses BalanceData.element_mult itself.
static func matchup(team: Array[TroopData], enemy: TroopData, balance: BalanceData) -> Dictionary:
	var result := {"strong": [] as Array[TroopData], "weak": [] as Array[TroopData]}
	result["threatened"] = [] as Array[TroopData]
	for troop in team:
		if not troop:
			continue
		var dealt := balance.element_mult(troop.element, enemy.element)
		if dealt > 1.0:
			result.strong.append(troop)
		elif dealt < 1.0:
			result.weak.append(troop)
		if balance.element_mult(enemy.element, troop.element) > 1.0:
			result.threatened.append(troop)
	return result
