class_name Missions
extends RefCounted
## Daily missions. Each local day the save is given a few missions picked from the catalog. Progress
## is not tracked event by event: the save stores the lifetime counters it already has (battles,
## pulls, levels, Spire floor) at the start of the day, and progress is today's counter minus that.
## Pure apart from `today()`, which reads the clock.

const SECONDS_PER_DAY := 86400


## The local day number. Rolls over at local midnight.
static func today() -> int:
	var bias: int = int(Time.get_time_zone_from_system().bias) * 60
	return floori(float(Time.get_unix_time_from_system() + bias) / SECONDS_PER_DAY)


## Seconds until the next local midnight.
static func seconds_left() -> int:
	var bias: int = int(Time.get_time_zone_from_system().bias) * 60
	var now: int = int(Time.get_unix_time_from_system()) + bias
	return SECONDS_PER_DAY - now % SECONDS_PER_DAY


## Starts `day` for the save if it isn't the current one. Returns true if the save changed.
static func sync(save: PlayerSave, day: int) -> bool:
	if save.daily_day == day:
		return false
	save.daily_day = day
	save.daily_base = _counters(save)
	save.daily_claimed = []
	save.daily_bonus = false
	return true


## The missions of `day`, in a fixed order. Ones the player can't do yet (Spire) are skipped.
static func for_day(save: PlayerSave, catalog: Catalog, day: int) -> Array[MissionData]:
	var pool: Array[MissionData] = catalog.missions.duplicate()
	var spire_open := Spire.is_unlocked(save, catalog)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("missions_%d" % day)
	var result: Array[MissionData] = []
	while result.size() < catalog.balance.daily_count and not pool.is_empty():
		# Draw from the full pool so unlocking the Spire mid-day only swaps a mission in.
		var mission: MissionData = pool.pop_at(rng.randi() % pool.size())
		if mission.kind != MissionData.Kind.SPIRE_FLOORS or spire_open:
			result.append(mission)
	return result


static func progress(save: PlayerSave, mission: MissionData) -> int:
	var key := _key(mission.kind)
	return maxi(_counters(save).get(key, 0) - save.daily_base.get(key, 0), 0)


static func is_done(save: PlayerSave, mission: MissionData) -> bool:
	return progress(save, mission) >= mission.target


static func is_claimed(save: PlayerSave, mission: MissionData) -> bool:
	return save.daily_claimed.has(String(mission.id))


static func can_claim(save: PlayerSave, mission: MissionData) -> bool:
	return is_done(save, mission) and not is_claimed(save, mission)


## Pays the mission's reward. Returns false if it isn't finished or was already collected.
static func claim(save: PlayerSave, mission: MissionData, catalog: Catalog) -> bool:
	if not for_day(save, catalog, save.daily_day).has(mission) or not can_claim(save, mission):
		return false
	save.daily_claimed.append(String(mission.id))
	save.crystals += mission.crystals
	save.gold += mission.gold
	save.xp_potions += mission.xp_potions
	return true


## True once every mission of the day is collected and the bonus is not yet.
static func can_claim_bonus(save: PlayerSave, catalog: Catalog, day: int) -> bool:
	if save.daily_bonus or save.daily_day != day:
		return false
	var missions := for_day(save, catalog, day)
	return (
		not missions.is_empty()
		and missions.all(func(m: MissionData) -> bool: return is_claimed(save, m))
	)


static func claim_bonus(save: PlayerSave, catalog: Catalog, day: int) -> bool:
	if not can_claim_bonus(save, catalog, day):
		return false
	save.daily_bonus = true
	save.crystals += catalog.balance.daily_bonus_crystals
	return true


## How many rewards wait to be collected (for the Hub badge).
static func claimable(save: PlayerSave, catalog: Catalog, day: int) -> int:
	var count := 0
	for mission in for_day(save, catalog, day):
		count += int(can_claim(save, mission))
	return count + int(can_claim_bonus(save, catalog, day))


static func _key(kind: MissionData.Kind) -> String:
	return MissionData.Kind.keys()[kind]


static func _counters(save: PlayerSave) -> Dictionary:
	var levels := 0
	for owned: PlayerSave.OwnedTroop in save.troops.values():
		levels += owned.level - 1
	return {
		_key(MissionData.Kind.WIN_BATTLES): save.battles_won,
		_key(MissionData.Kind.FIGHT_BATTLES): save.battles_won + save.battles_lost,
		_key(MissionData.Kind.SUMMON): save.total_pulls,
		_key(MissionData.Kind.LEVEL_UP): levels,
		_key(MissionData.Kind.SPIRE_FLOORS): save.spire_best,
	}
