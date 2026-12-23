class_name Ascent
extends RefCounted
## The Spire's roguelike mode. A run starts at floor 1 with no boons, climbs the same floors as
## the tower, and offers a choice of boons every few floors. A defeat ends the run. Pure: changes
## only the save it is handed.


## The current week number: whole 7-day blocks of local days (Clock.today).
static func week_now() -> int:
	return floori(Clock.today() / 7.0)


static func weekly_paid(save: PlayerSave, week := week_now()) -> bool:
	return save.ascent_week_paid == week


static func is_running(save: PlayerSave) -> bool:
	return save.ascent_floor > 0


static func has_offer(save: PlayerSave) -> bool:
	return not save.ascent_offer.is_empty()


## `run_seed` varies the boon offers between runs.
static func start(save: PlayerSave, run_seed: int) -> void:
	save.ascent_floor = 1
	save.ascent_seed = run_seed
	save.ascent_boons = []
	save.ascent_offer = []


## Gives up the run. Floors already cleared stay on the record.
static func abandon(save: PlayerSave) -> void:
	save.ascent_floor = 0
	save.ascent_boons = []
	save.ascent_offer = []


## The boons chosen so far, in the order picked.
static func boons(save: PlayerSave, catalog: Catalog) -> Array[BoonData]:
	var result: Array[BoonData] = []
	for id in save.ascent_boons:
		for boon in catalog.boons:
			if boon.id == StringName(id):
				result.append(boon)
	return result


## The offered boons, as BoonData.
static func offer(save: PlayerSave, catalog: Catalog) -> Array[BoonData]:
	var result: Array[BoonData] = []
	for id in save.ascent_offer:
		for boon in catalog.boons:
			if boon.id == StringName(id):
				result.append(boon)
	return result


## Takes one offered boon (by id). Returns false if it isn't on offer.
static func pick(save: PlayerSave, id: StringName) -> bool:
	if not save.ascent_offer.has(String(id)):
		return false
	save.ascent_boons.append(String(id))
	save.ascent_offer = []
	return true


## The fight for the run's current floor, with the run's boons attached.
## `dark` takes the Dark Stair where the floor has one.
static func stage(save: PlayerSave, catalog: Catalog, dark := false) -> StageData:
	var result := stage_for(save.ascent_floor, save, catalog)
	if dark and has_dark_stair(save.ascent_floor, catalog.spire):
		result.dark_stair = true
		result.level += catalog.spire.dark_level_bonus
		result.display_name += " (Dark Stair)"
	return result


## The first floor after each regular boon also has a Dark Stair: stronger enemies, but winning
## earns a boon at once. Boss floors never have one.
static func has_dark_stair(floor_number: int, data: SpireData) -> bool:
	return floor_number % data.boon_every == 1 and not Spire.is_boss_floor(floor_number, data)


static func stage_for(floor_number: int, save: PlayerSave, catalog: Catalog) -> StageData:
	var result := Spire.stage_for(floor_number, catalog)
	result.ascent = true
	for boon in boons(save, catalog):
		result.boons.append_array(boon.bonuses)
	return result


## Applies a battle on an Ascent floor. A win moves to the next floor and, every `boon_every`
## floors or on the Dark Stair, sets up a boon offer. A loss ends the run. Crystals pay only for
## floors beyond the best floor an Ascent has reached, plus the weekly bonus the first time each
## week the run clears `weekly_floor`.
static func resolve(
	save: PlayerSave, stage_data: StageData, won: bool, catalog: Catalog, week := week_now()
) -> StageReward:
	var gained := StageReward.new()
	gained.won = won
	if not won:
		save.battles_lost += 1
		abandon(save)
		return gained
	save.battles_won += 1
	var data := catalog.spire
	gained.gold = stage_data.gold
	gained.xp_potions = stage_data.xp_potions
	if stage_data.spire_floor > save.ascent_best:
		gained.first_clear = true
		var bonus := Spire.first_clear_reward(stage_data.spire_floor, data)
		gained.crystals = bonus.crystals
		gained.universal_shards = bonus.universal_shards
		save.ascent_best = stage_data.spire_floor
	if stage_data.spire_floor >= data.weekly_floor and not weekly_paid(save, week):
		save.ascent_week_paid = week
		gained.crystals += data.weekly_crystals
	for key in StageReward.CURRENCIES:
		save.set(key, save.get(key) + gained.get(key))
	save.ascent_floor = stage_data.spire_floor + 1
	if stage_data.dark_stair or stage_data.spire_floor % data.boon_every == 0:
		save.ascent_offer = _roll_offer(save, catalog)
	return gained


static func _roll_offer(save: PlayerSave, catalog: Catalog) -> Array[String]:
	var pool: Array[BoonData] = []
	for boon in catalog.boons:
		if not save.ascent_boons.has(String(boon.id)):
			pool.append(boon)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(
		"ascent_%d_%d_%d" % [save.ascent_seed, save.ascent_floor, save.ascent_boons.size()]
	)
	var result: Array[String] = []
	while result.size() < catalog.spire.boon_choices and not pool.is_empty():
		result.append(String(pool.pop_at(_weighted_index(pool, rng, catalog.spire)).id))
	return result


static func _weighted_index(
	pool: Array[BoonData], rng: RandomNumberGenerator, data: SpireData
) -> int:
	var weights := {
		&"common": data.boon_weight_common,
		&"rare": data.boon_weight_rare,
		&"epic": data.boon_weight_epic,
	}
	var total := 0
	for boon in pool:
		total += weights.get(boon.rarity, 1)
	var roll := rng.randi() % total
	for i in pool.size():
		roll -= weights.get(pool[i].rarity, 1)
		if roll < 0:
			return i
	return pool.size() - 1
