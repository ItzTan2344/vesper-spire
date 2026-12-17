extends Screen
## Pick up to 4 different troops and place them in Front / Middle A / Middle B / Back.
## Laid out like the battle formation, with the active family bonuses beside it.

var _roster_search: LineEdit
var _roster_query := ""
## Slot index selected for click-to-swap, or -1 when none is selected.
var _swap_source := -1
## Each team troop's gear before the last Auto-Gear, for Undo. Empty when there is nothing to undo.
var _gear_undo := {}
var _gear_note := ""


func _title() -> String:
	return "Team"


func refresh() -> void:
	clear(content)
	content.add_theme_constant_override("separation", 6)
	var save := GameState.save
	if _swap_source >= 0 and (_swap_source >= PlayerSave.TEAM_SIZE or not save.team[_swap_source]):
		_swap_source = -1
	var hint_text := (
		"Front is hit first, then the Middles, then Back. "
		+ "Click any card to swap positions, or pick from the dropdown below each slot."
	)
	var hint_color := Palette.MUTED
	if _swap_source >= 0:
		var picked_name: String = GameState.catalog.troops[save.team[_swap_source]].display_name
		hint_text = (
			"Moving %s (%s) — click another slot to swap or move, or click again to cancel."
			% [picked_name, SLOT_NAMES[_swap_source]]
		)
		hint_color = Palette.GOLD
	content.add_child(label(hint_text, 16, hint_color))
	content.add_child(_presets_bar())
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

	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	side.add_child(_gear_box())
	var tactic_info := label(
		"%s — %s" % [Tactics.display_name(save.tactic), Tactics.summary(save.tactic)],
		14,
		Palette.MUTED
	)
	tactic_info.name = "TacticSummary"
	tactic_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(panel(tactic_info))
	side.add_child(_bonus_panel())
	row.add_child(side)
	if not StageFlow.has_team(save):
		content.add_child(label("Your team needs at least one troop.", 18, Palette.WARN))


func _slot_column(slots: Array) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)
	for slot: int in slots:
		column.add_child(_slot(slot))
	return column


func _slot(slot: int) -> VBoxContainer:
	var save := GameState.save
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var caption := label(SLOT_NAMES[slot].to_upper(), 13, Palette.GOLD)
	caption.add_theme_font_override("font", Palette.HEAVY_FONT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(caption)
	var id: StringName = save.team[slot]
	var picker := OptionButton.new()
	var card: Control
	if id:
		var troop_card := owned_card(id)
		troop_card.clickable = true
		troop_card.selected = _swap_source == slot
		troop_card.tooltip_text = (
			"Click to cancel swap"
			if _swap_source == slot
			else (
				"Click to swap with %s" % SLOT_NAMES[_swap_source]
				if _swap_source >= 0
				else "Click to swap or move this troop"
			)
		)
		troop_card.pressed.connect(_on_slot_card_pressed.bind(slot))
		card = troop_card
	else:
		var on_empty := _on_slot_card_pressed.bind(slot) if _swap_source >= 0 else picker.show_popup
		var empty_title := "Move here" if _swap_source >= 0 else "Add troop"
		card = empty_slot(empty_title, SLOT_HINTS[slot], on_empty)
	card.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(card)
	picker.custom_minimum_size.x = 232
	picker.clip_text = true
	picker.fit_to_longest_item = false
	_fill_slot_picker(_roster_query, picker, slot)
	_roster_search.text_changed.connect(
		func(query: String) -> void: _fill_slot_picker(query, picker, slot)
	)
	picker.item_selected.connect(
		func(index: int) -> void:
			var pick: Variant = picker.get_item_metadata(index)
			if pick is int:
				_swap_slots(slot, pick)
			else:
				set_slot(slot, pick)
	)
	box.add_child(picker)
	return box


func _fill_slot_picker(query: String, picker: OptionButton, slot: int) -> void:
	var save := GameState.save
	var id := save.team[slot]
	var ids: Array = save.troops.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var needle := query.strip_edges()
	picker.clear()
	picker.add_item("(empty)")
	picker.set_item_metadata(0, &"")
	if id:
		for other in PlayerSave.TEAM_SIZE:
			if other != slot and save.team[other]:
				picker.add_item("Swap with %s" % SLOT_NAMES[other])
				picker.set_item_metadata(picker.item_count - 1, other)
	for troop_id: StringName in ids:
		var troop: TroopData = GameState.catalog.troops[troop_id]
		if troop_id != id and not needle.is_empty() and not troop.display_name.containsn(needle):
			continue
		var owned: PlayerSave.OwnedTroop = save.troops[troop_id]
		var entry := "%s  Lv%d %d★" % [troop.display_name, owned.level, owned.stars]
		var current_slot := save.team.find(troop_id)
		if current_slot >= 0 and current_slot != slot:
			entry = "%s · %s" % [SLOT_NAMES[current_slot], entry]
		picker.add_item(entry)
		picker.set_item_metadata(picker.item_count - 1, troop_id)
		if save.team[slot] == troop_id:
			picker.select(picker.item_count - 1)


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


## Auto-Gear and its Undo, with a note on what the last use changed.
func _gear_box() -> PanelContainer:
	var box := VBoxContainer.new()
	box.name = "GearBox"
	box.add_theme_constant_override("separation", 6)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	var auto := accent_button("Auto-Gear", auto_gear, not StageFlow.has_team(GameState.save))
	auto.name = "AutoGear"
	auto.size_flags_horizontal = SIZE_EXPAND_FILL
	auto.tooltip_text = (
		"Equip the best free gear on your team: highest tier, then enhancement.\n"
		+ "The highest-level troop picks first. Benched troops keep their gear."
	)
	buttons.add_child(auto)
	var undo := button("Undo", undo_gear, _gear_undo.is_empty())
	undo.name = "UndoGear"
	buttons.add_child(undo)
	box.add_child(buttons)
	if _gear_note:
		var note := label(_gear_note, 14, Palette.MUTED)
		note.name = "GearNote"
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(note)
	return panel(box)


func auto_gear() -> void:
	var save := GameState.save
	var before := _team_totals()
	var snapshot := {}
	for id in save.team:
		if id:
			snapshot[id] = save.troops[id].gear.duplicate()
	var changed := Upgrades.auto_gear(save, GameState.catalog)
	if changed == 0:
		_gear_undo = {}
		_gear_note = "Your team already wears the best gear it can."
		refresh()
		return
	_gear_undo = snapshot
	var after := _team_totals()
	var gains := PackedStringArray()
	for i in after.size():
		if after[i] != before[i]:
			gains.append("%+d %s" % [after[i] - before[i], ["HP", "ATK", "DEF", "SPD"][i]])
	_gear_note = (
		"%d slot%s changed. Team: %s"
		% [changed, "" if changed == 1 else "s", ", ".join(gains) if gains else "no stat change"]
	)
	GameState.commit()


func undo_gear() -> void:
	var save := GameState.save
	# Gear first leaves every team troop, so no piece is worn twice while restoring.
	for id: StringName in _gear_undo:
		save.troops[id].gear = {}
	for id: StringName in _gear_undo:
		for slot: StringName in _gear_undo[id]:
			Upgrades.equip(save, id, _gear_undo[id][slot], GameState.catalog)
	_gear_undo = {}
	_gear_note = "Gear restored."
	GameState.commit()


## A new member could lose gear to an Undo made for the old team, so a team change drops it.
func _forget_gear_undo() -> void:
	_gear_undo = {}
	_gear_note = ""


## Summed HP, ATK, DEF and SPD of the team as built for battle.
func _team_totals() -> Array[int]:
	var totals: Array[int] = [0, 0, 0, 0]
	for troop in StageFlow.player_team(GameState.save, GameState.catalog):
		if troop:
			var stats := troop.base_stats
			totals[0] += stats.hp
			totals[1] += stats.atk
			totals[2] += stats.def
			totals[3] += stats.spd
	return totals


## Puts `id` in `slot`. A troop already in another slot moves here.
func set_slot(slot: int, id: StringName) -> void:
	GameState.save.set_team_slot(slot, id)
	_forget_gear_undo()
	GameState.commit()


func _on_slot_card_pressed(slot: int) -> void:
	if _swap_source == slot:
		_swap_source = -1
		refresh()
		return
	if _swap_source < 0:
		if GameState.save.team[slot]:
			_swap_source = slot
			refresh()
		return
	var from := _swap_source
	_swap_source = -1
	_swap_slots(from, slot)


func _swap_slots(slot: int, other: int) -> void:
	var save := GameState.save
	var troop := save.team[slot]
	save.set_team_slot(slot, save.team[other])
	save.set_team_slot(other, troop)
	GameState.commit()


func save_preset(index: int) -> void:
	GameState.save.save_team_preset(index)
	GameState.commit()


func load_preset(index: int) -> void:
	if GameState.save.load_team_preset(index):
		_forget_gear_undo()
		GameState.commit()


func _presets_bar() -> HBoxContainer:
	var save := GameState.save
	var catalog := GameState.catalog
	var bar := HBoxContainer.new()
	bar.name = "PresetsBar"
	bar.add_theme_constant_override("separation", 12)
	var caption := label("Presets:", 16, Palette.GOLD)
	caption.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.add_child(caption)
	var can_save := StageFlow.has_team(save)
	for i in PlayerSave.PRESET_COUNT:
		var group := HBoxContainer.new()
		group.add_theme_constant_override("separation", 4)
		var has_data := save.has_team_preset(i)
		var load_btn := button("Preset %d" % (i + 1), load_preset.bind(i), not has_data)
		load_btn.custom_minimum_size = Vector2(98, 34)
		if has_data:
			var names := PackedStringArray()
			for slot in PlayerSave.TEAM_SIZE:
				var tid: StringName = save.team_presets[i][slot]
				if tid and catalog.troops.has(tid):
					names.append("%s: %s" % [SLOT_NAMES[slot], catalog.troops[tid].display_name])
			load_btn.tooltip_text = "Load preset:\n" + "\n".join(names)
		else:
			load_btn.tooltip_text = "Empty preset slot"
		group.add_child(load_btn)
		var save_btn := button("Save %d" % (i + 1), save_preset.bind(i), not can_save)
		save_btn.custom_minimum_size = Vector2(74, 34)
		save_btn.tooltip_text = "Save current team into Preset %d" % (i + 1)
		group.add_child(save_btn)
		bar.add_child(group)
	bar.add_child(_tactic_bar())
	_roster_search = LineEdit.new()
	_roster_search.name = "RosterSearch"
	_roster_search.placeholder_text = "Filter slot dropdowns..."
	_roster_search.tooltip_text = "Filter the troop choices in all four slot dropdowns"
	_roster_search.clear_button_enabled = true
	_roster_search.size_flags_horizontal = SIZE_EXPAND_FILL
	_roster_search.text = _roster_query
	_roster_search.text_changed.connect(func(value: String) -> void: _roster_query = value)
	bar.add_child(_roster_search)
	return bar


## How the team picks single targets. It also changes the Odds shown on Stages and the Spire.
func _tactic_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.name = "TacticBar"
	bar.tooltip_text = Tactics.summary(GameState.save.tactic)
	bar.add_theme_constant_override("separation", 8)
	var caption := label("Tactic:", 16, Palette.GOLD)
	caption.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.add_child(caption)
	for id in Tactics.IDS:
		var choice := button(Tactics.display_name(id), set_tactic.bind(id))
		choice.name = "Tactic_%s" % (id if id else &"vanguard")
		choice.custom_minimum_size = Vector2(98, 34)
		choice.tooltip_text = Tactics.summary(id)
		if id == GameState.save.tactic:
			choice.theme_type_variation = &"AccentButton"
		bar.add_child(choice)
	return bar


func set_tactic(id: StringName) -> void:
	if Tactics.IDS.has(id) and GameState.save.tactic != id:
		GameState.save.tactic = id
		GameState.commit()
