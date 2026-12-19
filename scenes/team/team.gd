extends Screen
## Pick up to 4 different troops and place them in Front / Middle A / Middle B / Back.
var _formation := VBoxContainer.new()
var _slot_boxes: Dictionary[int, VBoxContainer] = {}
var _selection_buttons: HBoxContainer
var _tabs := HBoxContainer.new()
var _pages := VBoxContainer.new()
var _roster_panel: PanelContainer
var _prompt: Label
var _roster_levels: Dictionary[StringName, Vector2i] = {}
var _entries: Dictionary[StringName, Button] = {}
var _actions: Dictionary[StringName, Label] = {}
var _selected := -1
var _tab := 0
## Each team troop's gear before the last Auto-Gear, for Undo. Empty when there is nothing to undo.
var _gear_undo := {}
var _gear_note := ""


func _title() -> String:
	return "Team"


func refresh() -> void:
	if not _roster_panel:
		_build_layout()
	var levels: Dictionary[StringName, Vector2i] = {}
	for id: StringName in GameState.save.troops:
		var owned: PlayerSave.OwnedTroop = GameState.save.troops[id]
		levels[id] = Vector2i(owned.level, owned.stars)
	if levels != _roster_levels or not _prompt:
		_roster_levels = levels
		clear(_roster_panel)
		_entries.clear()
		_actions.clear()
		_roster_panel.add_child(_roster())
	_refresh_formation()
	_update_actions()
	for id: StringName in _entries:
		_update_stats(GameState.catalog.troops[id], _entries[id])
	if _tab != 0:
		_refresh_page()


func _build_layout() -> void:
	var row := HBoxContainer.new()
	row.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 24)
	_formation.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(_formation)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 536
	side.add_theme_constant_override("separation", 12)
	row.add_child(side)
	side.add_child(_tabs)
	for title_text: String in ["Roster", "Bonuses", "Setup"]:
		var index := _tabs.get_child_count()
		var tab := button(title_text, show_tab.bind(index))
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		if index == _tab:
			tab.theme_type_variation = &"AccentButton"
		_tabs.add_child(tab)
	_roster_panel = PanelContainer.new()
	_roster_panel.size_flags_vertical = SIZE_EXPAND_FILL
	side.add_child(_roster_panel)
	_pages.size_flags_vertical = SIZE_EXPAND_FILL
	_pages.hide()
	side.add_child(_pages)
	content.add_child(row)


func _refresh_formation() -> void:
	clear(_formation)
	var save := GameState.save
	var title := HBoxContainer.new()
	_formation.add_child(title)
	var count := PlayerSave.TEAM_SIZE - save.team.count(&"")
	var header := heading("Formation   %d / %d" % [count, PlayerSave.TEAM_SIZE])
	header.size_flags_horizontal = SIZE_EXPAND_FILL
	title.add_child(header)
	_selection_buttons = HBoxContainer.new()
	title.add_child(_selection_buttons)
	var board := HBoxContainer.new()
	board.size_flags_vertical = SIZE_EXPAND_FILL
	board.add_theme_constant_override("separation", 38)
	board.alignment = BoxContainer.ALIGNMENT_CENTER
	_formation.add_child(board)
	board.add_child(_slot_column([3]))
	board.add_child(_slot_column([1, 2]))
	board.add_child(_slot_column([0]))
	if count == 0:
		_formation.add_child(label("Add at least one troop to battle.", 16, Palette.WARN))
	else:
		_formation.add_child(
			label("Enemies hit Front first, then the Middles, then Back.", 16, Palette.MUTED)
		)


func show_tab(index: int) -> void:
	if index == _tab:
		return
	if _selected >= 0:
		_selected = -1
		_update_actions()
	(_tabs.get_child(_tab) as Button).theme_type_variation = &""
	_tab = index
	(_tabs.get_child(_tab) as Button).theme_type_variation = &"AccentButton"
	_roster_panel.visible = _tab == 0
	_pages.visible = _tab != 0
	_refresh_page()


func _refresh_page() -> void:
	clear(_pages)
	if _tab == 1:
		_pages.add_child(_bonus_panel())
	elif _tab == 2:
		_pages.add_child(_setup_panel())


func _update_actions() -> void:
	clear(_selection_buttons)
	for slot: int in _slot_boxes:
		var box := _slot_boxes[slot]
		var selected := slot == _selected
		var caption := box.get_child(0) as Label
		caption.text = ("►  " if selected else "") + SLOT_NAMES[slot].to_upper()
		caption.add_theme_color_override("font_color", Palette.GOLD if selected else Palette.TEXT)
		var card := box.get_child(1) as TroopCard
		if card:
			card.selected = selected
		else:
			var text := box.find_child("SlotCaption", true, false) as Label
			text.text = "Selected" if selected else "Add troop"
	var prompt := "Choose a formation slot, then a troop."
	if _selected >= 0:
		prompt = "Choose a troop for %s." % SLOT_NAMES[_selected]
		if GameState.save.team[_selected]:
			_selection_buttons.add_child(button("Remove", set_slot.bind(_selected, &"")))
			prompt += " Click another slot to swap or move."
		else:
			prompt += " Deployed troops move here."
		_selection_buttons.add_child(button("Cancel", _select_slot.bind(_selected)))
	_prompt.text = prompt
	var team := GameState.save.team
	for id: StringName in _entries:
		var slot := team.find(id)
		_entries[id].disabled = _selected < 0 or slot == _selected
		var action := _actions[id]
		var text := ""
		if slot >= 0:
			text = SLOT_NAMES[slot]
			if _selected >= 0 and slot != _selected:
				text = ("Swap · " if team[_selected] else "Move · ") + text
		elif _selected >= 0:
			text = "Replace" if team[_selected] else "Add"
		action.text = text
		var color := Palette.GOLD if slot >= 0 else Palette.GOOD
		if action.get_theme_color("font_color") != color:
			action.add_theme_color_override("font_color", color)


func _roster() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_prompt = label("", 16, Palette.GOLD)
	box.add_child(_prompt)
	var search := LineEdit.new()
	search.name = "RosterSearch"
	search.placeholder_text = "Search by name, family, role or element"
	search.clear_button_enabled = true
	box.add_child(search)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(list)
	var ids := GameState.save.troops.keys()
	ids.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			return (
				GameState.catalog.troops[a].display_name < GameState.catalog.troops[b].display_name
			)
	)
	for id: StringName in ids:
		var troop: TroopData = GameState.catalog.troops[id]
		var entry := _entry(troop)
		_entries[id] = entry
		entry.set_meta(
			"search",
			(
				"%s %s %s %s"
				% [troop.display_name, family_name(troop.family), troop.role, troop.element]
			)
		)
		list.add_child(entry)
	var empty := label("No matches. Try another name or clear the search.", 16, Palette.MUTED)
	box.add_child(empty)
	var filter := func(query: String) -> void:
		var needle := query.strip_edges()
		var found := false
		for entry: Button in list.get_children():
			entry.visible = (
				needle.is_empty() or String(entry.get_meta("search")).containsn(needle)
			)
			found = found or entry.visible
		empty.visible = not found
		scroll.scroll_vertical = 0
	empty.visible = ids.is_empty()
	search.text_changed.connect(filter)
	return box


func _entry(troop: TroopData) -> Button:
	var save := GameState.save
	var id := troop.id
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	var entry := button("", _assign.bind(id), true)
	entry.name = "Pick_%s" % id
	entry.custom_minimum_size.y = 72
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 9)
	row.add_theme_constant_override("separation", 12)
	entry.add_child(row)
	var art := portrait(troop)
	art.custom_minimum_size.x = 72
	row.add_child(art)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	var title := label(troop.display_name, 17)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(title)
	var detail := (
		"Lv %d   %d★   ·   %s   ·   %s"
		% [owned.level, owned.stars, troop.role.capitalize(), troop.element.capitalize()]
	)
	info.add_child(label(detail, 14, Palette.MUTED))
	_actions[id] = label("", 15, Palette.GOOD)
	row.add_child(_actions[id])
	for control: Control in entry.find_children("*", "Control", true, false):
		control.mouse_filter = MOUSE_FILTER_IGNORE
	return entry


func _update_stats(troop: TroopData, entry: Button) -> void:
	var stats := StageFlow.owned_stats(GameState.save, troop.id, GameState.catalog)
	entry.tooltip_text = (
		"%s  ·  %s\nHP %d   ATK %d   DEF %d   SPD %d"
		% [troop.display_name, family_name(troop.family), stats.hp, stats.atk, stats.def, stats.spd]
	)


func _assign(id: StringName) -> void:
	var other := GameState.save.team.find(id)
	if other >= 0:
		_swap_slots(_selected, other)
	else:
		set_slot(_selected, id)


func _slot_column(slots: Array) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)
	for slot: int in slots:
		column.add_child(_slot(slot))
	return column


func _slot(slot: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	_slot_boxes[slot] = box
	var caption := label("", 15)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(caption)
	var id := GameState.save.team[slot]
	var press := _select_slot.bind(slot)
	if id:
		var card := owned_card(id)
		card.name = "Slot%d" % slot
		card.clickable = true
		card.pressed.connect(press)
		box.add_child(card)
	else:
		box.add_child(empty_slot("Add troop", SLOT_HINTS[slot], press))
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
	_selected = -1
	GameState.save.set_team_slot(slot, id)
	_forget_gear_undo()
	GameState.commit()


func _select_slot(slot: int) -> void:
	if (
		_selected >= 0
		and _selected != slot
		and (GameState.save.team[_selected] or GameState.save.team[slot])
	):
		_swap_slots(_selected, slot)
		return
	show_tab(0)
	_selected = -1 if _selected == slot else slot
	_update_actions()


func _swap_slots(slot: int, other: int) -> void:
	var save := GameState.save
	_selected = -1
	var troop := save.team[slot]
	save.set_team_slot(slot, save.team[other])
	save.set_team_slot(other, troop)
	GameState.commit()


func save_preset(index: int) -> void:
	GameState.save.save_team_preset(index)
	GameState.commit()


func load_preset(index: int) -> void:
	if GameState.save.load_team_preset(index):
		_selected = -1
		_forget_gear_undo()
		GameState.commit()


func _setup_panel() -> VBoxContainer:
	var save := GameState.save
	var catalog := GameState.catalog
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var tactic := VBoxContainer.new()
	tactic.add_child(_tactic_bar())
	var summary := label(Tactics.summary(save.tactic, catalog.balance), 16, Palette.MUTED)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tactic.add_child(summary)
	box.add_child(panel(tactic))
	box.add_child(_gear_box())
	var bar := VBoxContainer.new()
	bar.add_child(heading("Saved formations", 22))
	var can_save := StageFlow.has_team(save)
	for i in PlayerSave.PRESET_COUNT:
		var group := HBoxContainer.new()
		group.add_theme_constant_override("separation", 4)
		var has_data := save.has_team_preset(i)
		var load_btn := button("Preset %d" % (i + 1), load_preset.bind(i), not has_data)
		load_btn.text += "   Load" if has_data else "   Empty"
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
		load_btn.size_flags_horizontal = SIZE_EXPAND_FILL
		group.add_child(load_btn)
		var save_btn := button("Save %d" % (i + 1), save_preset.bind(i), not can_save)
		save_btn.custom_minimum_size = Vector2(74, 34)
		save_btn.tooltip_text = "Save current team into Preset %d" % (i + 1)
		group.add_child(save_btn)
		bar.add_child(group)
	box.add_child(panel(bar))
	return box


## How the team picks single targets. It also changes the Odds shown on Stages and the Spire.
func _tactic_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.name = "TacticBar"
	bar.tooltip_text = Tactics.summary(GameState.save.tactic, GameState.catalog.balance)
	bar.add_theme_constant_override("separation", 8)
	var caption := label("Tactic:", 16, Palette.GOLD)
	caption.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.add_child(caption)
	for id in Tactics.IDS:
		var choice := button(Tactics.display_name(id), set_tactic.bind(id))
		choice.name = "Tactic_%s" % (id if id else &"vanguard")
		choice.custom_minimum_size = Vector2(98, 34)
		choice.tooltip_text = Tactics.summary(id, GameState.catalog.balance)
		if id == GameState.save.tactic:
			choice.theme_type_variation = &"AccentButton"
		bar.add_child(choice)
	return bar


func set_tactic(id: StringName) -> void:
	if Tactics.IDS.has(id) and GameState.save.tactic != id:
		GameState.save.tactic = id
		GameState.commit()
