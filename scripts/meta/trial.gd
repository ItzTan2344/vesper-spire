class_name Trial
extends RefCounted
## The weekly Colossus Trial: one oversized Legendary boss, a new one each week. The player's
## score is the damage dealt before the round cap; the save keeps this week's best and the
## all-time record. It pays nothing (Updates/040). Pure: builds data and updates a save.


## This week's boss: the Legendaries in id order, one per week.
static func boss(catalog: Catalog, week := Ascent.week_now()) -> TroopData:
	var ids := catalog.troops.keys().filter(
		func(id: StringName) -> bool:
			var troop: TroopData = catalog.troops[id]
			return troop.rarity == &"legendary" and not troop.summons_beasts()
	)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return catalog.troops[ids[posmod(week, ids.size())]]


## The fight: the boss alone in the Front slot, scaled up by `trial_hp_mult`.
static func stage_for(catalog: Catalog, week := Ascent.week_now()) -> StageData:
	var data := catalog.spire
	var troop := boss(catalog, week)
	var stage := StageData.new()
	stage.id = StringName("trial_%d" % week)
	stage.display_name = "Colossus Trial: %s" % troop.display_name
	stage.level = data.trial_level
	stage.is_boss = true
	stage.trial_week = week
	stage.hp_mult = data.trial_hp_mult
	stage.enemies.assign([troop, null, null, null])
	return stage


## The damage the player's side dealt, counting only HP the enemies really lost.
static func score(units: Array[BattleUnit], events: Array[BattleEvent]) -> int:
	var stats := BattleStats.new(units, events)
	var total := 0
	for unit in units:
		if unit.side == BattleSim.DEFENDER:
			total += stats.taken[unit.id]
	return total


## Clears last week's best when a new week starts.
static func sync(save: PlayerSave, week := Ascent.week_now()) -> void:
	if save.trial_week != week:
		save.trial_week = week
		save.trial_best = 0


## This week's best without changing the save (0 if the stored best is from another week).
static func best_this_week(save: PlayerSave, week := Ascent.week_now()) -> int:
	return save.trial_best if save.trial_week == week else 0


## Whole days until the next boss arrives (1-7).
static func days_left(today := Clock.today()) -> int:
	return 7 - posmod(today, 7)


## Records a finished attempt. Returns true if it beat this week's best.
static func record(
	save: PlayerSave, points: int, week := Ascent.week_now(), encounter_week := week
) -> bool:
	save.trial_record = maxi(save.trial_record, points)
	if encounter_week != week:
		return false
	sync(save, week)
	if points <= save.trial_best:
		return false
	save.trial_best = points
	return true


## Elements that hit `troop` for extra damage, in chart order.
static func weaknesses(troop: TroopData, balance: BalanceData) -> Array[StringName]:
	var result: Array[StringName] = []
	for element: StringName in balance.element_chart:
		if balance.element_mult(element, troop.element) > 1.0:
			result.append(element)
	return result
