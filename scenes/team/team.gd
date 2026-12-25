extends Screen
## Pick up to 4 different troops and place them in Front / Middle A / Middle B / Back on the war
## table. The marching orders show what the team can do and hold its tactic, saved teams and gear.

const SIDE_WIDTH := 326.0
const TOKEN := 50.0
const TOKEN_ICONS := {&"": &"def", &"execute": &"skull", &"raid": &"spd"}
const SEAT := 36.0
## Longest line of a skill in the hover text.
const HOVER_CHARS := 60

var _table := WarTable.new()
## The team at the last refresh. A troop new to its slot lands on the table.
var _seated: Array[StringName] = []
var _slot_tiles: Dictionary[int, Control] = {}
var _prompt: Label
var _selection_buttons := HBoxContainer.new()
var _roster := HFlowContainer.new()
var _roster_scroll: ScrollContainer
var _no_matches: Label
var _role_menu: MenuButton
var _info := VBoxContainer.new()
var _gear_box := VBoxContainer.new()
var _bonuses: AcceptDialog
var _roster_levels: Dictionary[StringName, Vector2i] = {}
var _entries: Dictionary[StringName, Button] = {}
## Each roster tile's tag: the troop's slot, or what a click on it does.
var _actions: Dictionary[StringName, Label] = {}
var _lazy: LazyCards
var _selected := -1
var _query := ""
var _element: StringName
var _role: StringName
var _family: StringName
var _badge_style := Palette.panel_style(Color(Palette.INK, 0.85), Color.TRANSPARENT, 11)
## Each team troop's gear before the last Auto-Gear, for Undo. Empty when there is nothing to undo.
var _gear_undo := {}
var _gear_note := ""


func _title() -> String:
	return "Team"


func _ready() -> void:
	_bonuses = AcceptDialog.new()
	_bonuses.name = "FamilyBonuses"
	_bonuses.title = "Family bonuses"
	_bonuses.ok_button_text = "Close"
	add_child(_bonuses)
	super()


func refresh() -> void:
	if not _prompt:
		_build_layout()
	var levels: Dictionary[StringName, Vector2i] = {}
	for id: StringName in GameState.save.troops:
		var owned: PlayerSave.OwnedTroop = GameState.save.troops[id]
		levels[id] = Vector2i(owned.level, owned.stars)
	if levels != _roster_levels:
		_roster_levels = levels
		_fill_roster()
	_refresh_formation()
	_update_actions()
	_refresh_info()
	_refresh_gear_box()


func _build_layout() -> void:
	_prompt = label("", 16, Palette.MUTED)
	_selection_buttons.add_theme_constant_override("separation", 8)
	top_bar.add_child(_prompt)
	top_bar.move_child(_prompt, 1)
	top_bar.add_child(_selection_buttons)
	top_bar.move_child(_selection_buttons, 2)
	var room := WarRoom.new()
	add_child(room)
	move_child(room, _backdrop.get_index() + 1)
	_backdrop.hide()

	var row := HBoxContainer.new()
	row.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 26)
	content.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 22)
	row.add_child(left)
	left.add_child(_table)
	var drawer := TroopDrawer.new()
	drawer.size_flags_vertical = SIZE_EXPAND_FILL
	left.add_child(drawer)
	drawer.add_child(_roster_bar())
	_roster_scroll = ScrollContainer.new()
	_roster_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_roster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_roster_scroll.follow_focus = true
	drawer.add_child(_roster_scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = SIZE_EXPAND_FILL
	_roster_scroll.add_child(stack)
	_no_matches = label("No matches. Try another name or clear the filters.", 16, Palette.MUTED)
	stack.add_child(_no_matches)
	_roster.add_theme_constant_override("h_separation", 9)
	_roster.add_theme_constant_override("v_separation", 8)
	stack.add_child(_roster)

	var sheet := OrdersSheet.new()
	sheet.custom_minimum_size.x = SIDE_WIDTH
	row.add_child(sheet)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 4)
	sheet.add_child(side)
	var title := Parchment.heading("Marching orders", 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	_info.size_flags_horizontal = SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", 4)
	scroll.add_child(_info)
	_gear_box.name = "GearBox"
	_gear_box.add_theme_constant_override("separation", 6)
	side.add_child(_gear_box)


## The same diamond as in battle: Back, the Middles stacked, then Front beside the enemies.
func _refresh_formation() -> void:
	clear(_table.formation)
	for slot in SLOT_NAMES.size():
		_slot_tiles[slot] = _slot(slot)
	var middles := VBoxContainer.new()
	middles.add_theme_constant_override("separation", 10)
	middles.add_child(_slot_tiles[1])
	middles.add_child(_slot_tiles[2])
	_table.formation.add_child(_slot_tiles[3])
	_table.formation.add_child(middles)
	_table.formation.add_child(_slot_tiles[0])
	var arrow := Control.new()
	arrow.custom_minimum_size = Vector2(16, 36)
	arrow.size_flags_vertical = SIZE_SHRINK_CENTER
	arrow.tooltip_text = "The enemy side"
	arrow.draw.connect(
		func() -> void:
			var tip := PackedVector2Array([Vector2(0, 2), Vector2(14, 18), Vector2(0, 34)])
			arrow.draw_polyline(tip, Color(Palette.GOLD, 0.8), 3.0, true)
	)
	_table.formation.add_child(arrow)
	var team := GameState.save.team
	for slot in _seated.size():
		if team[slot] and team[slot] != _seated[slot]:
			_table.land(_slot_tiles[slot])
	_seated.assign(team)


func _slot(slot: int) -> Control:
	var id := GameState.save.team[slot]
	var press := _select_slot.bind(slot)
	var tile: Control
	if id:
		var card := owned_card(id, SLOT_NAMES[slot])
		card.name = "Slot%d" % slot
		card.clickable = true
		card.pressed.connect(press)
		card.tooltip_text = "%s · %s\n\n%s" % [SLOT_NAMES[slot], SLOT_HINTS[slot], _troop_text(id)]
		tile = card
	else:
		tile = empty_slot("Add troop", "%s · %s" % [SLOT_NAMES[slot], SLOT_HINTS[slot]], press)
		tile.custom_minimum_size = TroopCard.SIDEWAYS_SIZE
	tile.size_flags_vertical = SIZE_SHRINK_CENTER
	return tile


func _update_actions() -> void:
	clear(_selection_buttons)
	var team := GameState.save.team
	for slot: int in _slot_tiles:
		var is_selected := slot == _selected
		var card := _slot_tiles[slot] as TroopCard
		if card:
			card.selected = is_selected
		else:
			var text := _slot_tiles[slot].find_child("SlotCaption", true, false) as Label
			text.text = "Pick a troop" if is_selected else "Add troop"
	if _selected >= 0:
		_prompt.text = "Pick a troop for %s, or click another slot to swap." % SLOT_NAMES[_selected]
		if team[_selected]:
			_selection_buttons.add_child(button("Remove", set_slot.bind(_selected, &"")))
		_selection_buttons.add_child(button("Cancel", _select_slot.bind(_selected)))
	elif team.has(&""):
		_prompt.text = "Click a troop to add it, or choose a slot first."
	else:
		_prompt.text = "Choose a slot, then a troop."
	for id: StringName in _entries:
		var slot := team.find(id)
		_entries[id].disabled = _target_slot(id) < 0
		var text := ""
		if slot >= 0:
			text = SLOT_NAMES[slot]
			if _selected >= 0 and slot != _selected:
				text = "Swap" if team[_selected] else "Move here"
		_actions[id].text = text
		_actions[id].visible = not text.is_empty()


## The slot a click on `id` fills: the chosen one, else the first open one. -1 when neither fits.
func _target_slot(id: StringName) -> int:
	var team := GameState.save.team
	if _selected >= 0:
		return -1 if team[_selected] == id else _selected
	return -1 if team.has(id) else team.find(&"")


func _roster_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	bar.add_child(heading("Your troops", 24, Palette.TEXT))
	var search := LineEdit.new()
	search.name = "RosterSearch"
	search.placeholder_text = "Search name or family"
	search.clear_button_enabled = true
	search.size_flags_horizontal = SIZE_EXPAND_FILL
	search.size_flags_vertical = SIZE_SHRINK_CENTER
	search.text_changed.connect(
		func(query: String) -> void:
			_query = query.strip_edges()
			_filter_roster()
	)
	bar.add_child(search)
	bar.add_child(element_filter(&"", set_element_filter))
	_role_menu = menu_picker("All roles", role_items(), set_role_filter)
	bar.add_child(_role_menu)
	return bar


func set_element_filter(element: StringName) -> void:
	_element = element
	_filter_roster()


func set_role_filter(role: StringName) -> void:
	_role = role
	_role_menu.text = "%s ▾" % (String(role).capitalize() if role else "All roles")
	_filter_roster()


func set_family_filter(family: StringName) -> void:
	_family = family
	_filter_roster()


func _filter_roster() -> void:
	var found := false
	for id: StringName in _entries:
		var troop: TroopData = GameState.catalog.troops[id]
		var words := (
			"%s %s %s %s"
			% [troop.display_name, family_name(troop.family), troop.role, troop.element]
		)
		_entries[id].visible = (
			(_query.is_empty() or words.containsn(_query))
			and (not _element or troop.element == _element)
			and (not _role or troop.role == _role)
			and (not _family or troop.family == _family)
		)
		found = found or _entries[id].visible
	_no_matches.visible = not found
	_roster_scroll.scroll_vertical = 0


## Strongest first: level, then rarity, then name.
func _fill_roster() -> void:
	clear(_roster)
	_entries.clear()
	_actions.clear()
	var troops: Array[TroopData] = []
	for id: StringName in GameState.save.troops:
		troops.append(GameState.catalog.troops[id])
	troops.sort_custom(
		func(a: TroopData, b: TroopData) -> bool:
			var level_a: int = GameState.save.troops[a.id].level
			var level_b: int = GameState.save.troops[b.id].level
			if level_a != level_b:
				return level_a > level_b
			if a.rarity != b.rarity:
				return TroopData.RARITIES.find(a.rarity) > TroopData.RARITIES.find(b.rarity)
			return a.display_name < b.display_name
	)
	if _lazy:
		_lazy.free()
	_lazy = LazyCards.new(_roster_scroll)
	for troop in troops:
		var entry := empty_tile(_assign.bind(troop.id), true)
		entry.name = "Pick_%s" % troop.id
		# Written on hover, because writing every troop's skills would slow down each refresh.
		entry.mouse_entered.connect(func() -> void: entry.tooltip_text = _troop_text(troop.id))
		var tag := gold_tag("")
		tag.position = Vector2(4, 4)
		tag.mouse_filter = MOUSE_FILTER_IGNORE
		entry.add_child(tag)
		_actions[troop.id] = tag
		_entries[troop.id] = entry
		_roster.add_child(entry)
		_lazy.add(entry, _fill_entry.bind(entry, troop))
	_filter_roster()


func _fill_entry(entry: Button, troop: TroopData) -> void:
	fill_tile(entry, troop)
	var level := label("Lv %d" % GameState.save.troops[troop.id].level, 13)
	level.add_theme_font_override("font", Palette.BOLD_FONT)
	level.add_theme_color_override("font_outline_color", Palette.INK)
	level.add_theme_constant_override("outline_size", 5)
	level.position = Vector2(7, TILE_ART - 22)
	level.mouse_filter = MOUSE_FILTER_IGNORE
	entry.add_child(level)
	var badge := Panel.new()
	badge.add_theme_stylebox_override("panel", _badge_style)
	badge.position = Vector2(TILE.x - 25, TILE_ART - 25)
	badge.size = Vector2(22, 22)
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	center_icon(badge, troop.family, 16)
	entry.add_child(badge)
	entry.move_child(_actions[troop.id], -1)


## The hover text: name, stats and skills.
func _troop_text(id: StringName) -> String:
	var troop: TroopData = GameState.catalog.troops[id]
	var stats := StageFlow.owned_stats(GameState.save, id, GameState.catalog)
	var lines := PackedStringArray(
		[
			(
				"%s  ·  %s  ·  %s"
				% [troop.display_name, family_name(troop.family), String(troop.role).capitalize()]
			),
			"HP %d   ATK %d   DEF %d   SPD %d" % [stats.hp, stats.atk, stats.def, stats.spd]
		]
	)
	var skills := {"Skill 1": troop.skill_1, "Skill 2": troop.skill_2, "Passive": troop.passive}
	for kind: String in skills:
		var skill: SkillData = skills[kind]
		if skill:
			var cooldown := " (CD %d)" % skill.cooldown if skill.cooldown > 0 else ""
			lines.append("\n%s · %s%s" % [kind, skill.display_name, cooldown])
			lines.append(_wrap(SkillText.describe(skill)))
	return "\n".join(lines)


## Tooltips never wrap by themselves, so a long skill would run off the screen.
static func _wrap(text: String) -> String:
	var lines := PackedStringArray([""])
	for word in text.split(" "):
		if lines[-1] and lines[-1].length() + word.length() >= HOVER_CHARS:
			lines.append("")
		lines[-1] += (" " if lines[-1] else "") + word
	return "\n".join(lines)


func _assign(id: StringName) -> void:
	var slot := _target_slot(id)
	var other := GameState.save.team.find(id)
	if other >= 0:
		_swap_slots(slot, other)
	else:
		set_slot(slot, id)


## The side panel: win chance, totals, family bonuses, tactic and saved teams.
func _refresh_info() -> void:
	clear(_info)
	var save := GameState.save
	if not StageFlow.has_team(save):
		# No family rows are shown, so nothing could turn this filter off.
		set_family_filter(&"")
		var empty := label("Add at least one troop to battle.", 17, Palette.WARN)
		_info.add_child(empty)
	else:
		var stage := StageFlow.first_uncleared(save, GameState.catalog)
		if stage:
			var title := "Next: %s" % stage.display_name.split(" ", false, 1)[-1]
			_info.add_child(heading(title, 22))
			var odds := StagePanel.odds_note(stage)
			for line: Label in odds.find_children("*", "Label", true, false):
				line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_info.add_child(odds)
		_info.add_child(_totals_row())
		_info.add_child(HSeparator.new())
		_add_bonuses()
	_info.add_child(HSeparator.new())
	_info.add_child(heading("Target first", 22, Palette.TEXT))
	_info.add_child(_tactic_bar())
	var summary := label(Tactics.summary(save.tactic, GameState.catalog.balance), 14, Palette.MUTED)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_child(summary)
	_info.add_child(HSeparator.new())
	_info.add_child(_preset_bar())
	Parchment.ink(_info)


func _totals_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "TeamTotals"
	var totals := _team_totals()
	for i in totals.size():
		row.add_child(stat_cell(STAT_ROWS[i][1], _format_amount(totals[i])))
	return row


## The families on the team, each with its running bonus or the one it is closest to. Clicking one
## shows only its troops; it stays listed until it is clicked again.
func _add_bonuses() -> void:
	var head := HBoxContainer.new()
	var title := heading("Family bonuses", 22, Palette.TEXT)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(button("See all", show_bonuses))
	_info.add_child(head)
	var counts := _family_counts()
	var group := ButtonGroup.new()
	group.allow_unpress = true
	for family: FamilyData in GameState.catalog.balance.families:
		var count: int = counts.get(family.id, 0)
		if (count == 0 and family.id != _family) or family.bonuses.is_empty():
			continue
		var active := family.active_bonuses(count)
		var texts := PackedStringArray()
		var needed := count
		for bonus in active:
			texts.append(SkillText.family_bonus(bonus))
		if active.is_empty():
			needed = family.bonuses[0].members
			texts.append(SkillText.family_bonus(family.bonuses[0]))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(GameIcon.make(family.id, 18))
		var name_label := label(family.display_name, 16)
		name_label.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(name_label)
		var state := "On" if active else "%d of %d" % [count, needed]
		row.add_child(label(state, 15, Palette.GOOD if active else Palette.MUTED))
		var gain := label("\n".join(texts), 15, Palette.GOOD if active else Palette.MUTED)
		gain.custom_minimum_size.x = 84
		gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(gain)
		var toggle := _family_toggle(family, row, group)
		toggle.custom_minimum_size.y = 24.0 * texts.size()
		_info.add_child(toggle)


func _family_toggle(family: FamilyData, row: HBoxContainer, group: ButtonGroup) -> Button:
	var on_press := func() -> void: set_family_filter(&"" if _family == family.id else family.id)
	var toggle := empty_tile(on_press)
	toggle.name = "Family_%s" % family.id
	toggle.toggle_mode = true
	toggle.button_pressed = family.id == _family
	toggle.button_group = group
	toggle.add_theme_stylebox_override("hover_pressed", toggle.get_theme_stylebox("pressed"))
	toggle.custom_minimum_size = Vector2(0, 24)
	toggle.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	toggle.tooltip_text = "Show only your %s troops" % family.display_name
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	toggle.add_child(row)
	return toggle


func _family_counts() -> Dictionary:
	var counts := {}
	for id: StringName in GameState.save.team:
		if id:
			var family: StringName = GameState.catalog.troops[id].family
			counts[family] = counts.get(family, 0) + 1
	return counts


func show_bonuses() -> void:
	clear(_bonuses)
	_bonuses.add_child(_bonus_list())
	_bonuses.popup_centered(Vector2i(560, 560))


## Every family, the ones on the team first, and which bonuses they turn on.
func _bonus_list() -> ScrollContainer:
	var counts := _family_counts()
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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
	return scroll


## Auto-Gear and its Undo, with a note on what the last use changed.
func _refresh_gear_box() -> void:
	clear(_gear_box)
	if _gear_note:
		var note := label(_gear_note, 14, Palette.MUTED)
		note.name = "GearNote"
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_gear_box.add_child(note)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	var auto := accent_button("Equip best gear", auto_gear, not StageFlow.has_team(GameState.save))
	auto.name = "AutoGear"
	auto.size_flags_horizontal = SIZE_EXPAND_FILL
	auto.custom_minimum_size.y = 48
	auto.tooltip_text = (
		"Equip the best free gear on your team: highest tier, then enhancement.\n"
		+ "The highest-level troop picks first. Benched troops keep their gear."
	)
	buttons.add_child(auto)
	var undo := button("Undo", undo_gear, _gear_undo.is_empty())
	undo.name = "UndoGear"
	buttons.add_child(undo)
	_gear_box.add_child(buttons)
	Parchment.ink(_gear_box)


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


## A button to load each saved team, and a menu that says which one to overwrite.
func _preset_bar() -> HBoxContainer:
	var save := GameState.save
	var catalog := GameState.catalog
	var bar := HBoxContainer.new()
	bar.name = "SavedTeams"
	bar.add_theme_constant_override("separation", 6)
	var title := heading("Saved", 20, Palette.TEXT)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(title)
	var slots: Array = []
	for i in PlayerSave.PRESET_COUNT:
		var has_data := save.has_team_preset(i)
		slots.append([i, "%s Team %d" % ["Replace" if has_data else "Save as", i + 1]])
		var load_button := _token(SEAT, has_data, load_preset.bind(i))
		load_button.disabled = not has_data
		load_button.text = str(i + 1)
		load_button.accessibility_name = "Team %d" % (i + 1)
		load_button.name = "Preset%d" % (i + 1)
		load_button.tooltip_text = "Nothing saved here yet"
		if has_data:
			var names := PackedStringArray()
			for slot in PlayerSave.TEAM_SIZE:
				var id: StringName = save.team_presets[i][slot]
				if catalog.troops.has(id):
					names.append("%s: %s" % [SLOT_NAMES[slot], catalog.troops[id].display_name])
			load_button.tooltip_text = "Use this team:\n" + "\n".join(names)
		bar.add_child(load_button)
	var saver := menu_picker("Save", slots, save_preset)
	saver.name = "SavePreset"
	saver.disabled = not StageFlow.has_team(save)
	bar.add_child(saver)
	return bar


## How the team picks single targets. It also changes the Odds shown on Stages and the Spire.
func _tactic_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.name = "TacticBar"
	bar.add_theme_constant_override("separation", 6)
	for id in Tactics.IDS:
		var chosen := id == GameState.save.tactic
		var spot := VBoxContainer.new()
		spot.size_flags_horizontal = SIZE_EXPAND_FILL
		spot.add_theme_constant_override("separation", 0)
		bar.add_child(spot)
		var choice := _token(TOKEN, chosen, set_tactic.bind(id))
		choice.name = "Tactic_%s" % (id if id else &"vanguard")
		choice.accessibility_name = Tactics.display_name(id)
		center_icon(choice, TOKEN_ICONS[id], 26, Parchment.ACCENT if chosen else Parchment.SOFT)
		spot.add_child(choice)
		var caption := label(
			Tactics.display_name(id), 15, Palette.TEXT if chosen else Palette.MUTED
		)
		caption.add_theme_font_override("font", Palette.BOLD_FONT)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		spot.add_child(caption)
		choice.tooltip_text = Tactics.summary(id, GameState.catalog.balance)
		if chosen:
			choice.theme_type_variation = &"AccentButton"
	return bar


## A round wooden token, gilded with a red rim when `lit`. A disabled one is only an outline.
func _token(px: float, lit: bool, on_press: Callable) -> Button:
	var token := button("", on_press)
	token.custom_minimum_size = Vector2(px, px)
	token.size_flags_horizontal = SIZE_SHRINK_CENTER
	token.size_flags_vertical = SIZE_SHRINK_CENTER
	token.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var face := StyleBoxFlat.new()
		face.bg_color = Palette.PAPER if lit else Color("cfa665")
		if state in ["hover", "focus"]:
			face.bg_color = Palette.GOLD_LIT
		face.border_color = Parchment.ACCENT if lit else Palette.GOLD_DEEP
		face.set_border_width_all(3 if lit else 2)
		face.set_corner_radius_all(int(px / 2))
		if state == "disabled":
			face.bg_color = Color.TRANSPARENT
			face.border_color = Color(Parchment.SOFT, 0.45)
		else:
			face.shadow_color = Color(Parchment.INK, 0.3)
			face.shadow_size = 3
			face.shadow_offset = Vector2(0, 2)
		token.add_theme_stylebox_override(state, face)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		token.add_theme_color_override(state, Parchment.INK)
	token.add_theme_color_override("font_disabled_color", Color(Parchment.SOFT, 0.7))
	return token


func set_tactic(id: StringName) -> void:
	if Tactics.IDS.has(id) and GameState.save.tactic != id:
		GameState.save.tactic = id
		GameState.commit()
