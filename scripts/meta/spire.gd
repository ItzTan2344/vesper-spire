class_name Spire
extends RefCounted
## The Spire: an endless tower. Each floor is a StageData built on the fly from the floor
## number, so the same floor is always the same fight. Pure: reads data, changes only the save
## it is handed.


static func is_unlocked(save: PlayerSave, catalog: Catalog) -> bool:
	return catalog.spire.unlock_stage == null or save.cleared.has(catalog.spire.unlock_stage.id)


static func is_boss_floor(floor_number: int, data: SpireData) -> bool:
	return floor_number % data.boss_every == 0


static func floor_level(floor_number: int, data: SpireData) -> int:
	var level := data.base_level + data.level_per_floor * (floor_number - 1)
	return level + (data.boss_level_bonus if is_boss_floor(floor_number, data) else 0)


## The fight for floor `floor_number` (1 or more). Rewards are filled in so previews can show
## them; `Spire.resolve` is what pays them out.
static func stage_for(floor_number: int, catalog: Catalog) -> StageData:
	var data := catalog.spire
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("spire_%d" % floor_number)
	var boss := is_boss_floor(floor_number, data)
	var stage := StageData.new()
	stage.id = StringName("spire_%d" % floor_number)
	stage.display_name = "Spire Floor %d" % floor_number
	stage.spire_floor = floor_number
	stage.level = floor_level(floor_number, data)
	stage.is_boss = boss
	stage.enemies = _enemies(rng, boss, catalog)
	var elites := data.boss_elites if boss else int(floor_number >= data.elite_from_floor)
	stage.affixes = _affixes(rng, elites, catalog)
	if floor_number >= data.omen_from_floor and floor_number % data.omen_every == 0:
		var omens := _omens(catalog)
		stage.omen = omens[rng.randi() % omens.size()]
	stage.gold = data.gold_base + data.gold_per_floor * floor_number
	@warning_ignore("integer_division")
	stage.xp_potions = 1 + floor_number / data.potions_per_floor_step
	return stage


## What clearing `floor_number` for the first time pays on top of the stage's gold and potions.
static func first_clear_reward(floor_number: int, data: SpireData) -> StageReward:
	var reward := StageReward.new()
	reward.crystals = data.first_clear_crystals
	if is_boss_floor(floor_number, data):
		reward.crystals += data.boss_first_crystals
	if floor_number % data.shard_every == 0:
		reward.universal_shards = 1
	return reward


## Applies a battle on a Spire floor. Winning the floor above `save.spire_best` advances it.
static func resolve(save: PlayerSave, stage: StageData, won: bool, catalog: Catalog) -> StageReward:
	var gained := StageReward.new()
	gained.won = won
	if not won:
		save.battles_lost += 1
		return gained
	save.battles_won += 1
	gained.gold = stage.gold
	gained.xp_potions = stage.xp_potions
	if stage.spire_floor > save.spire_best:
		gained.first_clear = true
		var bonus := first_clear_reward(stage.spire_floor, catalog.spire)
		gained.crystals = bonus.crystals
		gained.universal_shards = bonus.universal_shards
		save.spire_best = stage.spire_floor
	for key in StageReward.CURRENCIES:
		save.set(key, save.get(key) + gained.get(key))
	return gained


static func _enemies(rng: RandomNumberGenerator, boss: bool, catalog: Catalog) -> Array[TroopData]:
	var common: Array[TroopData] = []
	var legends: Array[TroopData] = []
	for id: StringName in _sorted_ids(catalog.troops):
		var troop: TroopData = catalog.troops[id]
		if troop.summons_beasts():
			continue  # only Duels and Drafts field them (Update 073)
		(legends if troop.rarity == &"legendary" else common).append(troop)
	var picked: Array[TroopData] = []
	for _i in catalog.spire.boss_legends if boss else 0:
		picked.append(_take(rng, legends))
	while picked.size() < PlayerSave.TEAM_SIZE:
		picked.append(_take(rng, common))
	# Tankiest in front, like StageFlow.place_team.
	picked.sort_custom(
		func(a: TroopData, b: TroopData) -> bool:
			if a.base_stats.hp != b.base_stats.hp:
				return a.base_stats.hp > b.base_stats.hp
			return String(a.id) < String(b.id)
	)
	return picked


static func _take(rng: RandomNumberGenerator, pool: Array[TroopData]) -> TroopData:
	return pool.pop_at(rng.randi() % pool.size())


static func _affixes(rng: RandomNumberGenerator, count: int, catalog: Catalog) -> Array[AffixData]:
	var pool: Array[AffixData] = []
	for stage in catalog.stages:
		for affix in stage.affixes:
			if affix and not pool.has(affix):
				pool.append(affix)
	pool.sort_custom(func(a: AffixData, b: AffixData) -> bool: return String(a.id) < String(b.id))
	var slots: Array[int] = [0, 1, 2, 3]
	var result: Array[AffixData] = [null, null, null, null]
	for _i in mini(count, slots.size()):
		var slot: int = slots.pop_at(rng.randi() % slots.size())
		result[slot] = pool[rng.randi() % pool.size()]
	return result


static func _omens(catalog: Catalog) -> Array[OmenData]:
	var pool: Array[OmenData] = []
	for stage in catalog.stages:
		if stage.omen and not pool.has(stage.omen):
			pool.append(stage.omen)
	pool.sort_custom(func(a: OmenData, b: OmenData) -> bool: return String(a.id) < String(b.id))
	return pool


static func _sorted_ids(dict: Dictionary) -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(dict.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids
