class_name Records
extends RefCounted
## The player's lifetime records for the Index's Records tab. Pure: reads a save.


## Rows of [label, value text], in display order.
static func rows(save: PlayerSave, catalog: Catalog) -> Array[Array]:
	var fights := save.battles_won + save.battles_lost
	var win_rate := "—" if fights == 0 else "%d%%" % roundi(100.0 * save.battles_won / fights)
	var stars := 0
	var top_level := 0
	var top_name := "—"
	for id: StringName in save.troops:
		var owned: PlayerSave.OwnedTroop = save.troops[id]
		stars += owned.stars
		if owned.level > top_level:
			top_level = owned.level
			top_name = "%s (Lv %d)" % [catalog.troops[id].display_name, owned.level]
	var cleared := catalog.stages.filter(
		func(stage: StageData) -> bool: return save.cleared.has(stage.id)
	)
	var result: Array[Array] = [
		["Battles won", str(save.battles_won)],
		["Battles lost", str(save.battles_lost)],
		["Win rate", win_rate],
		["Summons", str(save.total_pulls)],
		["Troops collected", "%d / %d" % [save.troops.size(), catalog.troops.size()]],
		["Stages cleared", "%d / %d" % [cleared.size(), catalog.stages.size()]],
		["Stars earned", str(stars)],
		["Highest level", top_name],
		["Gear owned", str(save.gear.size())],
	]
	return result
