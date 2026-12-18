extends Screen
## Daily missions: a few goals that reset at local midnight, with rewards to collect.
## A track along the top fills one node per claimed mission and ends in the bonus chest.

## The medallion icon for each mission kind. Display only.
const KIND_ICONS := {
	MissionData.Kind.WIN_BATTLES: &"swords",
	MissionData.Kind.FIGHT_BATTLES: &"atk",
	MissionData.Kind.SUMMON: &"crystals",
	MissionData.Kind.LEVEL_UP: &"xp_potions",
	MissionData.Kind.SPIRE_FLOORS: &"tower",
}
const KIND_DESTINATIONS := {
	MissionData.Kind.WIN_BATTLES: "res://scenes/stages/stages.tscn",
	MissionData.Kind.FIGHT_BATTLES: "res://scenes/stages/stages.tscn",
	MissionData.Kind.SUMMON: "res://scenes/summon/summon.tscn",
	MissionData.Kind.LEVEL_UP: "res://scenes/troops/troops.tscn",
	MissionData.Kind.SPIRE_FLOORS: "res://scenes/spire/spire.tscn",
}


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
	var missions := Missions.for_day(save, catalog, day)
	column.add_child(_track(missions, save, catalog, day))
	for mission in missions:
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


func claim_all() -> void:
	if _refresh_if_new_day():
		return
	var save := GameState.save
	if Missions.claim_all(save, GameState.catalog, save.daily_day) > 0:
		Sfx.play(&"victory")
		GameState.commit()


func _refresh_if_new_day() -> bool:
	if GameState.save.daily_day == Clock.today():
		return false
	GameState.commit()
	return true


func _mission_row(mission: MissionData, save: PlayerSave) -> Control:
	var shown := mini(Missions.progress(save, mission), mission.target)
	var claimed := Missions.is_claimed(save, mission)
	var row := HBoxContainer.new()
	row.name = "Mission_%s" % mission.id
	row.add_theme_constant_override("separation", 16)
	var claimable := Missions.can_claim(save, mission)
	row.add_child(
		_medallion(
			KIND_ICONS.get(mission.kind, &"star"), Palette.GOLD if claimable else Palette.LINE
		)
	)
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
	if shown >= mission.target:
		var fill := Palette.panel_style(Palette.GOOD.darkened(0.15), Palette.GOOD, 7)
		bar.add_theme_stylebox_override("fill", fill)
	info.add_child(bar)
	info.add_child(label("%d / %d" % [shown, mission.target], 15, Palette.MUTED))
	row.add_child(_reward_chips(mission.crystals, mission.gold, mission.xp_potions))
	var action := Missions.can_claim(save, mission)
	var claim_button: Button
	if action:
		claim_button = accent_button("Claim", claim.bind(mission))
	elif claimed:
		claim_button = button("Claimed", _noop, true)
	else:
		var dest: String = KIND_DESTINATIONS.get(mission.kind, "")
		if dest:
			claim_button = button("Go ›", GameState.change_screen.bind(dest))
		else:
			claim_button = button("In progress", _noop, true)
	claim_button.name = "Claim"
	claim_button.custom_minimum_size = Vector2(140, 48)
	row.add_child(claim_button)
	var result := panel(row, Palette.GOLD if action else Color.TRANSPARENT)
	if claimed:
		result.modulate = Color(1, 1, 1, 0.55)
	return result


func _bonus_row(save: PlayerSave, catalog: Catalog, day: int) -> Control:
	var row := HBoxContainer.new()
	row.name = "Bonus"
	row.add_theme_constant_override("separation", 16)
	var is_ready := Missions.can_claim_bonus(save, catalog, day)
	row.add_child(_medallion(&"chest", Palette.GOLD if is_ready else Palette.GOLD_DEEP))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_child(heading("All done bonus", 22, Palette.GOLD))
	info.add_child(label("Collect every mission above.", 15, Palette.MUTED))
	row.add_child(info)
	row.add_child(_reward_chips(catalog.balance.daily_bonus_crystals, 0, 0))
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


## The header: reset time, then one node per mission (lit when claimed) leading to the chest.
func _track(missions: Array[MissionData], save: PlayerSave, catalog: Catalog, day: int) -> Control:
	var row := HBoxContainer.new()
	row.name = "MissionTrack"
	row.add_theme_constant_override("separation", 18)
	var hours := ceili(Clock.seconds_to_midnight() / 3600.0)
	var reset := chip_panel(&"hourglass", "New missions in about %d h" % hours, 15)
	reset.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(reset)
	var track := MissionTrack.new()
	track.size_flags_horizontal = SIZE_EXPAND_FILL
	var claimed_count := 0
	var ready_count := 0
	for mission in missions:
		if Missions.is_claimed(save, mission):
			claimed_count += 1
		elif Missions.can_claim(save, mission):
			ready_count += 1
	for i in missions.size():
		if i < claimed_count:
			track.states.append(MissionTrack.CLAIMED)
		elif i < claimed_count + ready_count:
			track.states.append(MissionTrack.READY)
		else:
			track.states.append(MissionTrack.TODO)
	row.add_child(track)
	var chest := GameIcon.make(&"chest", 44)
	chest.name = "TrackChest"
	if save.daily_bonus:
		chest.modulate = Color(1, 1, 1, 0.45)
	elif not Missions.can_claim_bonus(save, catalog, day):
		chest.color = Palette.GOLD_DEEP.darkened(0.2)
	chest.tooltip_text = "All done bonus: +%d crystals" % catalog.balance.daily_bonus_crystals
	chest.mouse_filter = MOUSE_FILTER_PASS
	row.add_child(chest)
	var ready := Missions.claimable(save, catalog, day)
	if ready > 0:
		var all_btn := accent_button("Claim All", claim_all)
		all_btn.name = "ClaimAll"
		all_btn.custom_minimum_size = Vector2(124, 42)
		all_btn.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(all_btn)
	return panel(row)


static func _medallion(kind: StringName, ring: Color) -> Control:
	var frame := PanelContainer.new()
	frame.name = "Medallion"
	var style := Palette.panel_style(Palette.INK, ring, 30)
	style.set_border_width_all(2)
	style.set_content_margin_all(10)
	frame.add_theme_stylebox_override("panel", style)
	frame.size_flags_vertical = SIZE_SHRINK_CENTER
	var icon := GameIcon.make(kind, 34)
	icon.name = "MissionIcon"
	frame.add_child(icon)
	return frame


func _noop() -> void:
	pass
