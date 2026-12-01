extends Screen
## Daily missions: a few goals that reset at local midnight, with rewards to collect.


func _title() -> String:
	return "Daily Missions"


func refresh() -> void:
	clear(content)
	var save := GameState.save
	var catalog := GameState.catalog
	var day := save.daily_day
	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 820
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	var hours := ceili(Missions.seconds_left() / 3600.0)
	column.add_child(label("New missions in about %d h." % hours, 16, Palette.MUTED))
	for mission in Missions.for_day(save, catalog, day):
		column.add_child(_mission_row(mission, save))
	column.add_child(_bonus_row(save, catalog, day))


func claim(mission: MissionData) -> void:
	if _refresh_if_new_day():
		return
	if Missions.claim(GameState.save, mission, GameState.catalog):
		Sfx.play(&"victory")
		GameState.commit()


func claim_bonus() -> void:
	if _refresh_if_new_day():
		return
	var save := GameState.save
	if Missions.claim_bonus(save, GameState.catalog, save.daily_day):
		Sfx.play(&"victory")
		GameState.commit()


func _refresh_if_new_day() -> bool:
	if GameState.save.daily_day == Missions.today():
		return false
	GameState.commit()
	return true


func _mission_row(mission: MissionData, save: PlayerSave) -> Control:
	var shown := mini(Missions.progress(save, mission), mission.target)
	var claimed := Missions.is_claimed(save, mission)
	var row := HBoxContainer.new()
	row.name = "Mission_%s" % mission.id
	row.add_theme_constant_override("separation", 16)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6)
	row.add_child(info)
	info.add_child(heading(mission.display_name, 22, Palette.TEXT))
	var bar := ProgressBar.new()
	bar.max_value = mission.target
	bar.value = shown
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	info.add_child(bar)
	info.add_child(label("%d / %d" % [shown, mission.target], 15, Palette.MUTED))
	row.add_child(_reward_chips(mission.crystals, mission.gold, mission.xp_potions))
	var action := Missions.can_claim(save, mission)
	var text := "Claimed" if claimed else ("Claim" if action else "In progress")
	var claim_button := (
		accent_button(text, claim.bind(mission)) if action else button(text, _noop, true)
	)
	claim_button.name = "Claim"
	claim_button.custom_minimum_size = Vector2(140, 48)
	row.add_child(claim_button)
	return panel(row, Palette.GOLD if action else Color.TRANSPARENT)


func _bonus_row(save: PlayerSave, catalog: Catalog, day: int) -> Control:
	var row := HBoxContainer.new()
	row.name = "Bonus"
	row.add_theme_constant_override("separation", 16)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.add_child(heading("All done bonus", 22, Palette.GOLD))
	info.add_child(label("Collect every mission above.", 15, Palette.MUTED))
	row.add_child(info)
	row.add_child(_reward_chips(catalog.balance.daily_bonus_crystals, 0, 0))
	var is_ready := Missions.can_claim_bonus(save, catalog, day)
	var text := "Claimed" if save.daily_bonus else ("Claim" if is_ready else "Locked")
	var claim_button := accent_button(text, claim_bonus) if is_ready else button(text, _noop, true)
	claim_button.name = "ClaimBonus"
	claim_button.custom_minimum_size = Vector2(140, 48)
	row.add_child(claim_button)
	return panel(row, Palette.GOLD)


func _reward_chips(crystals: int, gold: int, potions: int) -> Control:
	var chips := HFlowContainer.new()
	chips.custom_minimum_size.x = 190
	chips.add_theme_constant_override("h_separation", 6)
	for entry: Array in [[&"crystals", crystals], [&"gold", gold], [&"xp_potions", potions]]:
		if entry[1] > 0:
			chips.add_child(chip_panel(entry[0], "+%d" % entry[1], 15))
	return chips


func _noop() -> void:
	pass
