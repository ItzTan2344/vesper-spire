extends Screen
## Daily missions: a few goals that reset at local midnight, with rewards to collect.
## One card per mission; the track below fills one node per claimed mission and leads to the
## bonus chest.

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
	var missions := Missions.for_day(save, catalog, day)
	content.add_child(_header(Missions.claimable(save, catalog, day)))
	var cards := HBoxContainer.new()
	cards.size_flags_vertical = SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 20)
	content.add_child(cards)
	for mission in missions:
		cards.add_child(_mission_card(mission, save))
	content.add_child(_bonus_row(missions, save, catalog, day))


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


func _header(ready: int) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 42
	var hours := ceili(Clock.seconds_to_midnight() / 3600.0)
	var reset := label("New missions in about %d h" % hours, 17, Palette.MUTED)
	reset.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(reset)
	if ready > 0:
		var all_btn := accent_button("Claim All", claim_all)
		all_btn.name = "ClaimAll"
		row.add_child(all_btn)
	return row


func _mission_card(mission: MissionData, save: PlayerSave) -> Control:
	var shown := mini(Missions.progress(save, mission), mission.target)
	var claimed := Missions.is_claimed(save, mission)
	var claimable := Missions.can_claim(save, mission)
	var box := VBoxContainer.new()
	box.name = "Mission_%s" % mission.id
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	box.add_child(
		_medallion(
			KIND_ICONS.get(mission.kind, &"star"), Palette.GOLD if claimable else Palette.LINE
		)
	)
	var title := heading(mission.display_name, 26, Palette.TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var bar := ProgressBar.new()
	bar.max_value = mission.target
	bar.value = shown
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	if shown >= mission.target:
		var fill := Palette.panel_style(Palette.GOOD.darkened(0.15), Palette.GOOD, 7)
		bar.add_theme_stylebox_override("fill", fill)
	box.add_child(bar)
	var count := label("%d / %d" % [shown, mission.target], 17, Palette.MUTED)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(count)
	var rewards := HBoxContainer.new()
	rewards.alignment = BoxContainer.ALIGNMENT_CENTER
	rewards.add_theme_constant_override("separation", 16)
	for currency: StringName in [&"crystals", &"gold", &"xp_potions"]:
		if mission.get(currency):
			rewards.add_child(amount(currency, mission.get(currency), 18))
	box.add_child(rewards)
	var dest: String = KIND_DESTINATIONS.get(mission.kind, "")
	var action: Button
	if claimable:
		action = accent_button("Claim", claim.bind(mission))
	elif claimed:
		action = button("Claimed", _noop, true)
	elif dest:
		action = button("Go", GameState.change_screen.bind(dest))
	else:
		action = button("In progress", _noop, true)
	action.name = "Claim"
	action.custom_minimum_size = Vector2(180, 50)
	action.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(action)
	var card := panel(box, Palette.GOLD if claimable else Color.TRANSPARENT)
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	if claimed:
		card.modulate = Color(1, 1, 1, 0.55)
	return card


## One node per mission (lit when claimed) leading to the bonus chest and its claim button.
func _bonus_row(
	missions: Array[MissionData], save: PlayerSave, catalog: Catalog, day: int
) -> Control:
	var row := HBoxContainer.new()
	row.name = "Bonus"
	row.add_theme_constant_override("separation", 18)
	var is_ready := Missions.can_claim_bonus(save, catalog, day)
	var track := MissionTrack.new()
	track.name = "MissionTrack"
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
	var chest := GameIcon.make(&"chest", 56)
	chest.name = "TrackChest"
	if save.daily_bonus:
		chest.modulate = Color(1, 1, 1, 0.45)
	elif not is_ready:
		chest.color = Palette.GOLD_DEEP.darkened(0.2)
	row.add_child(chest)
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 0)
	info.add_child(heading("All done bonus", 24))
	info.add_child(label("Claim every mission above.", 16, Palette.MUTED))
	row.add_child(info)
	row.add_child(amount(&"crystals", catalog.balance.daily_bonus_crystals, 20))
	var text := "Claimed" if save.daily_bonus else ("Claim" if is_ready else "Locked")
	var claim_button := accent_button(text, claim_bonus) if is_ready else button(text, _noop, true)
	claim_button.name = "ClaimBonus"
	claim_button.custom_minimum_size = Vector2(140, 50)
	claim_button.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(claim_button)
	return panel(row, Palette.GOLD if is_ready else Color.TRANSPARENT)


static func _medallion(kind: StringName, ring: Color) -> Control:
	var frame := PanelContainer.new()
	frame.name = "Medallion"
	var style := Palette.panel_style(Palette.INK, ring, 60)
	style.set_border_width_all(3)
	style.set_content_margin_all(24)
	frame.add_theme_stylebox_override("panel", style)
	frame.size_flags_horizontal = SIZE_SHRINK_CENTER
	var icon := GameIcon.make(kind, 60)
	icon.name = "MissionIcon"
	frame.add_child(icon)
	return frame


func _noop() -> void:
	pass
