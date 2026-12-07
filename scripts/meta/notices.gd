class_name Notices
extends RefCounted
## "Ready to do" notices for the Hub tiles: things the player can act on right now.
## Pure: reads a save, changes nothing.


## Hub link name -> {"count": int shown on the badge, "lines": Array[String] for the tooltip}.
## Links with nothing to do are left out.
static func for_save(save: PlayerSave, catalog: Catalog) -> Dictionary:
	var result := {}
	var balance := catalog.balance
	var banner := catalog.banner
	@warning_ignore("integer_division")
	var pulls := save.crystals / banner.cost if banner.cost > 0 else 0
	if pulls > 0:
		result["Summon"] = _notice(pulls, ["%d pull%s affordable" % [pulls, _s(pulls)]])

	var troop_lines: Array[String] = []
	var ready := {}
	for id: StringName in save.troops:
		if Upgrades.can_star_up(save, id, balance):
			troop_lines.append("%s can star up" % catalog.troops[id].display_name)
			ready[id] = true
	for id: StringName in save.team:
		if id and Upgrades.can_level_up(save, id, balance):
			troop_lines.append("%s can level up" % catalog.troops[id].display_name)
			ready[id] = true
	if ready:
		result["Troops"] = _notice(ready.size(), troop_lines)

	var missions := Missions.claimable(save, catalog, save.daily_day)
	if missions > 0:
		result["Missions"] = _notice(
			missions, ["%d reward%s to collect" % [missions, _s(missions)]]
		)

	if Duel.is_unlocked(save, balance) and StageFlow.has_team(save):
		var open := mini(Duel.attempts_left(save, balance), Duel.SLOTS - save.duel_beaten.size())
		if open > 0:
			result["Rival Duels"] = _notice(open, ["%d rival%s to duel today" % [open, _s(open)]])

	if Spire.is_unlocked(save, catalog) and Trial.best_this_week(save) == 0:
		result["The Spire"] = _notice(1, ["A new Colossus waits in the Trial"])

	var earned := Achievements.unseen(save, catalog).size()
	if earned > 0:
		result["Index"] = _notice(earned, ["%d new achievement%s" % [earned, _s(earned)]])

	var empty := save.team.count(&"")
	var spare := save.troops.size() - (PlayerSave.TEAM_SIZE - empty)
	if empty > 0 and spare > 0:
		result["Team"] = _notice(empty, ["%d empty slot%s to fill" % [empty, _s(empty)]])
	return result


static func _notice(count: int, lines: Array[String]) -> Dictionary:
	return {"count": count, "lines": lines}


static func _s(count: int) -> String:
	return "" if count == 1 else "s"
