extends Screen
## Pick up to 4 different troops and place them in Front / Middle A / Middle B / Back.
## Laid out like the battle formation, with the active family bonuses beside it.


func _title() -> String:
	return "Team"


func refresh() -> void:
	clear(content)
	var save := GameState.save
	content.add_child(
		label(
			(
				"Front is hit first, then the Middles, then Back. Enemies come from the right. "
				+ "Selecting an assigned troop moves it."
			),
			17,
			Palette.MUTED
		)
	)
	var row := HBoxContainer.new()
	row.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 26)
	content.add_child(row)

	var board := HBoxContainer.new()
	board.add_theme_constant_override("separation", 22)
	board.alignment = BoxContainer.ALIGNMENT_CENTER
	board.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(board)
	board.add_child(_slot_column([3]))
	board.add_child(_slot_column([1, 2]))
	board.add_child(_slot_column([0]))

	row.add_child(_bonus_panel())
	if not StageFlow.has_team(save):
		content.add_child(label("Your team needs at least one troop.", 18, Palette.WARN))


func _slot_column(slots: Array) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	for slot: int in slots:
		column.add_child(_slot(slot))
	return column


func _slot(slot: int) -> VBoxContainer:
	var save := GameState.save
	var ids: Array = save.troops.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var caption := label(SLOT_NAMES[slot].to_upper(), 13, Palette.GOLD)
	caption.add_theme_font_override("font", Palette.HEAVY_FONT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(caption)
	var id: StringName = save.team[slot]
	var card: Control = owned_card(id) if id else empty_slot("Empty")
	card.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(card)
	var picker := OptionButton.new()
	picker.custom_minimum_size.x = 232
	picker.clip_text = true
	picker.fit_to_longest_item = false
	picker.add_item("(empty)")
	picker.set_item_metadata(0, &"")
	for troop_id: StringName in ids:
		var troop: TroopData = GameState.catalog.troops[troop_id]
		var owned: PlayerSave.OwnedTroop = save.troops[troop_id]
		var entry := "%s  Lv%d %d★" % [troop.display_name, owned.level, owned.stars]
		var current_slot := save.team.find(troop_id)
		if current_slot >= 0 and current_slot != slot:
			entry = "%s · %s" % [SLOT_NAMES[current_slot], entry]
		picker.add_item(entry)
		picker.set_item_metadata(picker.item_count - 1, troop_id)
		if save.team[slot] == troop_id:
			picker.select(picker.item_count - 1)
	picker.item_selected.connect(
		func(index: int) -> void: set_slot(slot, picker.get_item_metadata(index))
	)
	box.add_child(picker)
	return box


## Family counts in the team and which bonuses they turn on.
func _bonus_panel() -> PanelContainer:
	var counts := {}
	for id: StringName in GameState.save.team:
		if id:
			var family: StringName = GameState.catalog.troops[id].family
			counts[family] = counts.get(family, 0) + 1
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 300
	box.add_theme_constant_override("separation", 10)
	box.add_child(heading("Family bonuses", 24))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	var active_families: Array[FamilyData] = []
	var inactive_families: Array[FamilyData] = []
	for family: FamilyData in GameState.catalog.balance.families:
		if counts.get(family.id, 0) > 0:
			active_families.append(family)
		else:
			inactive_families.append(family)
	var ordered: Array[FamilyData] = active_families + inactive_families
	for family: FamilyData in ordered:
		var count: int = counts.get(family.id, 0)
		var title := HBoxContainer.new()
		title.add_theme_constant_override("separation", 8)
		title.add_child(GameIcon.make(family.id, 22))
		title.add_child(
			label(
				"%s  %d/%d" % [family.display_name, count, PlayerSave.TEAM_SIZE],
				18,
				Palette.TEXT if count else Palette.MUTED
			)
		)
		list.add_child(title)
		var active_bonuses := family.active_bonuses(count)
		for bonus in family.bonuses:
			var active := bonus in active_bonuses
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 8)
			var mark := GameIcon.make(&"check" if active else &"lock", 14)
			mark.color = Palette.GOOD if active else Color(Palette.MUTED, 0.6)
			line.add_child(mark)
			var text := "%d members: %s" % [bonus.members, SkillText.family_bonus(bonus)]
			line.add_child(label(text, 16, Palette.GOOD if active else Palette.MUTED))
			list.add_child(line)
	var frame := panel(box)
	frame.size_flags_vertical = SIZE_EXPAND_FILL
	return frame


## Puts `id` in `slot`. A troop already in another slot moves here.
func set_slot(slot: int, id: StringName) -> void:
	GameState.save.set_team_slot(slot, id)
	GameState.commit()
