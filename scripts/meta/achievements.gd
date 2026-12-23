class_name Achievements
extends RefCounted
## Lifetime achievements: progress is read from the save, so nothing needs to be recorded when
## it happens. Only the ids the player has already seen are stored (`achievements_seen`).


## The player's current value for `stat`.
static func value(save: PlayerSave, catalog: Catalog, stat: AchievementData.Stat) -> int:
	match stat:
		AchievementData.Stat.BATTLES_WON:
			return save.battles_won
		AchievementData.Stat.SUMMONS:
			return save.total_pulls
		AchievementData.Stat.TROOPS_OWNED:
			return save.troops.size()
		AchievementData.Stat.STAGES_CLEARED:
			return (
				catalog
				. stages
				. filter(func(s: StageData) -> bool: return save.cleared.has(s.id))
				. size()
			)
		AchievementData.Stat.STARS:
			return save.troops.values().reduce(
				func(sum: int, owned: PlayerSave.OwnedTroop) -> int: return sum + owned.stars, 0
			)
		AchievementData.Stat.TOP_LEVEL:
			return save.troops.values().reduce(
				func(top: int, owned: PlayerSave.OwnedTroop) -> int: return maxi(top, owned.level),
				0
			)
		AchievementData.Stat.GEAR_OWNED:
			return save.gear.size()
		AchievementData.Stat.SPIRE_BEST:
			return save.spire_best
		AchievementData.Stat.ASCENT_BEST:
			return save.ascent_best
		AchievementData.Stat.DUEL_RATING:
			return save.duel_rating
		AchievementData.Stat.FAMILIES_COMPLETE:
			return _families_complete(save, catalog)
		AchievementData.Stat.TRIAL_RECORD:
			return save.trial_record
		AchievementData.Stat.MEDALS:
			return Medals.total(save)
		AchievementData.Stat.LEGENDARIES_OWNED:
			return (
				save
				. troops
				. keys()
				. filter(
					func(id: StringName) -> bool: return catalog.troops[id].rarity == &"legendary"
				)
				. size()
			)
	return 0


## The value `achievement` needs, resolving a goal of 0 to the current content size.
static func goal(catalog: Catalog, achievement: AchievementData) -> int:
	if achievement.goal > 0:
		return achievement.goal
	match achievement.stat:
		AchievementData.Stat.TROOPS_OWNED:
			return catalog.troops.size()
		AchievementData.Stat.STAGES_CLEARED:
			return catalog.stages.size()
		AchievementData.Stat.MEDALS:
			return Medals.possible(catalog)
	return 1


static func is_earned(save: PlayerSave, catalog: Catalog, achievement: AchievementData) -> bool:
	return value(save, catalog, achievement.stat) >= goal(catalog, achievement)


## Earned achievements not yet seen in the Index, in catalog order.
static func unseen(save: PlayerSave, catalog: Catalog) -> Array[AchievementData]:
	var result: Array[AchievementData] = []
	for achievement in catalog.achievements:
		if (
			not save.achievements_seen.has(String(achievement.id))
			and is_earned(save, catalog, achievement)
		):
			result.append(achievement)
	return result


## Marks every earned achievement as seen. Returns true if anything changed.
static func mark_seen(save: PlayerSave, catalog: Catalog) -> bool:
	var fresh := unseen(save, catalog)
	for achievement in fresh:
		save.achievements_seen.append(String(achievement.id))
	return not fresh.is_empty()


static func earned_count(save: PlayerSave, catalog: Catalog) -> int:
	return (
		catalog
		. achievements
		. filter(func(a: AchievementData) -> bool: return is_earned(save, catalog, a))
		. size()
	)


## Families whose every troop is owned.
static func _families_complete(save: PlayerSave, catalog: Catalog) -> int:
	var missing := {}
	for id: StringName in catalog.troops:
		var family: StringName = catalog.troops[id].family
		missing[family] = missing.get(family, false) or not save.troops.has(id)
	return missing.values().count(false)
