extends Screen
## Read-only reference of all game content: troops, gear, families and status effects,
## plus the player's lifetime records.
## Every troop shows from the start; owned ones are marked (Updates/003-index.md).

const TABS := ["Troops", "Gear", "Families", "Status effects", "Records"]
const UNOWNED_FADE := Color(1, 1, 1, 0.45)

var tab := 0
var selected: StringName


func _title() -> String:
	return "Index"


func refresh() -> void:
	clear(content)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	content.add_child(tabs)
	var group := ButtonGroup.new()
	for i in TABS.size():
		var tab_button := button(TABS[i], show_tab.bind(i))
		tab_button.toggle_mode = true
		tab_button.button_group = group
		tab_button.button_pressed = i == tab
		tab_button.custom_minimum_size.y = 42
		tabs.add_child(tab_button)
	match tab:
		0:
			_troops_tab()
		1:
			_gear_tab()
		2:
			_families_tab()
		3:
			_status_tab()
		4:
			_records_tab()


func show_tab(index: int) -> void:
	tab = index
	refresh()


## Opens the Troops tab on troop `id`.
func show_troop(id: StringName) -> void:
	selected = id
	show_tab(0)


func _troops_tab() -> void:
	var catalog := GameState.catalog
	var ids: Array = catalog.troops.keys()
	ids.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			var ra := TroopData.RARITIES.find(catalog.troops[a].rarity)
			var rb := TroopData.RARITIES.find(catalog.troops[b].rarity)
			return ra > rb or (ra == rb and String(a) < String(b))
	)
	if not selected or not catalog.troops.has(selected):
		selected = ids[0]
	var owned := GameState.save.troops

	var split := HBoxContainer.new()
	split.size_flags_vertical = SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 20)
	content.add_child(split)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 500
	split.add_child(left)
	var count := ids.filter(func(id: StringName) -> bool: return owned.has(id)).size()
	var collected := label("%d / %d collected" % [count, ids.size()], 18, Palette.GOLD)
	collected.name = "Collected"
	left.add_child(collected)
	var list := _scroll(left)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	margin.add_child(grid)
	list.add_child(margin)
	for id: StringName in ids:
		var card := TroopCard.new()
		var troop: TroopData = catalog.troops[id]
		card.setup_troop(troop, troop.base_stats, 1, 0, catalog.balance.max_stars)
		card.clickable = true
		card.selected = id == selected
		if not owned.has(id):
			card.modulate = UNOWNED_FADE
		card.pressed.connect(select.bind(id), CONNECT_DEFERRED)
		grid.add_child(card)

	var details := VBoxContainer.new()
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 12)
	_scroll(split).add_child(details)
	_troop_details(details, catalog.troops[selected], owned.has(selected))


func select(id: StringName) -> void:
	selected = id
	refresh()


func _troop_details(box: VBoxContainer, troop: TroopData, is_owned: bool) -> void:
	var header := VBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	header.add_child(heading(troop.display_name, 34, Palette.rarity(troop.rarity)))
	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 8)
	header.add_child(tags)
	tags.add_child(
		chip_panel(&"crystals", String(troop.rarity).capitalize(), 15, Palette.rarity(troop.rarity))
	)
	tags.add_child(chip_panel(ROLE_ICONS[troop.role], String(troop.role).capitalize(), 15))
	tags.add_child(chip_panel(troop.element, String(troop.element).capitalize(), 15))
	tags.add_child(chip_panel(troop.family, family_name(troop.family), 15))
	var status := chip_panel(
		&"check" if is_owned else &"lock",
		"Owned" if is_owned else "Not owned yet",
		15,
		Palette.GOOD if is_owned else Palette.MUTED
	)
	status.name = "OwnedChip"
	tags.add_child(status)
	box.add_child(panel(header, Palette.rarity(troop.rarity)))
	_add_recruitment_sources(box, troop)

	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	stats.add_child(heading("Base stats (Lv 1, 0★)", 22))
	stats.add_child(stat_grid(troop.base_stats))
	box.add_child(panel(stats))

	var skills := VBoxContainer.new()
	skills.add_theme_constant_override("separation", 6)
	skills.add_child(heading("Skills", 22))
	var list: Array[SkillData] = [troop.skill_1, troop.skill_2]
	for i in list.size():
		var row := _skill_entry(
			skills, "%d · %s" % [i + 1, list[i].display_name], list[i], Palette.TEXT
		)
		row.add_child(label("Cooldown %d" % list[i].cooldown, 16, Palette.MUTED))
	_skill_entry(skills, "Passive · %s" % troop.passive.display_name, troop.passive, Palette.GOLD)
	box.add_child(panel(skills))


func _add_recruitment_sources(box: VBoxContainer, troop: TroopData) -> void:
	var catalog := GameState.catalog
	var sources := HFlowContainer.new()
	if catalog.balance.starter_team.has(troop):
		sources.add_child(label("Starter troop", 16, Palette.MUTED))
	if catalog.banner.pool.has(troop):
		sources.add_child(
			button(
				catalog.banner.display_name,
				GameState.change_screen.bind("res://scenes/summon/summon.tscn")
			)
		)
	for stage in catalog.stages:
		if stage.boss_troop == troop:
			sources.add_child(label("First clear", 16, Palette.MUTED))
			sources.add_child(button(stage.display_name, _open_stage_preview.bind(stage)))
	if sources.get_child_count() == 0:
		sources.free()
		return
	var section := VBoxContainer.new()
	section.add_child(heading("How to recruit", 22))
	section.add_child(sources)
	box.add_child(panel(section))


## A skill name row followed by its description.
## Returns the name row, so callers can add to it.
func _skill_entry(
	box: VBoxContainer, title: String, skill: SkillData, color: Color
) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var name_label := label(title, 18, color)
	name_label.add_theme_font_override("font", Palette.BOLD_FONT)
	name_label.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(name_label)
	box.add_child(row)
	var text := label(SkillText.describe(skill), 16, Palette.MUTED)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(text)
	return row


func _gear_tab() -> void:
	var catalog := GameState.catalog
	var pieces: Array = catalog.gear.values()
	pieces.sort_custom(
		func(a: GearData, b: GearData) -> bool:
			var sa := SLOTS.find(a.slot)
			var sb := SLOTS.find(b.slot)
			return sa < sb or (sa == sb and a.tier < b.tier)
	)
	var copies := {}
	for gear_id: StringName in GameState.save.gear.values():
		copies[gear_id] = copies.get(gear_id, 0) + 1
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_scroll(content).add_child(grid)
	for piece: GearData in pieces:
		var box := VBoxContainer.new()
		box.custom_minimum_size.x = 380
		box.add_theme_constant_override("separation", 4)
		var title := HBoxContainer.new()
		title.add_theme_constant_override("separation", 8)
		title.add_child(GameIcon.make(SLOT_ICONS[piece.slot], 22))
		title.add_child(heading(piece.display_name, 20, Palette.TEXT))
		box.add_child(title)
		box.add_child(
			label("Tier %d %s" % [piece.tier, String(piece.slot).capitalize()], 15, Palette.MUTED)
		)
		box.add_child(label(gear_stats(piece), 17, Palette.GOLD))
		if piece.gear_set:
			var gs := piece.gear_set
			var set_text := (
				"Set: %s  (2pc: %s · 3pc: %s)"
				% [
					gs.display_name,
					stat_bonus_text(gs.bonus_2) if gs.bonus_2 else "",
					stat_bonus_text(gs.bonus_3) if gs.bonus_3 else "",
				]
			)
			var set_label := label(set_text, 14, Palette.GOOD)
			set_label.autowrap_mode = TextServer.AUTOWRAP_WORD
			box.add_child(set_label)
		var sources := catalog.gear_sources(piece.id)
		box.add_child(
			label("Drops from: " + ("nowhere yet" if sources.is_empty() else ""), 15, Palette.MUTED)
		)
		var stage_links := HFlowContainer.new()
		for stage in sources:
			stage_links.add_child(button(stage.display_name, _open_stage_preview.bind(stage)))
		box.add_child(stage_links)
		var have: int = copies.get(piece.id, 0)
		box.add_child(label("Owned: %d" % have, 15, Palette.GOOD if have else Palette.MUTED))
		grid.add_child(panel(box))


func _open_stage_preview(stage: StageData) -> void:
	GameState.pending_stage_preview = stage
	GameState.change_screen("res://scenes/stages/stages.tscn")


func _families_tab() -> void:
	var catalog := GameState.catalog
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	_scroll(content).add_child(column)
	for family: FamilyData in catalog.balance.families:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		var title := HBoxContainer.new()
		title.add_theme_constant_override("separation", 8)
		title.add_child(GameIcon.make(family.id, 26))
		title.add_child(heading(family.display_name, 24))
		box.add_child(title)
		box.add_child(label("Team bonuses (only family members get them):", 15, Palette.MUTED))
		for bonus in family.bonuses:
			box.add_child(
				label("%d members: %s" % [bonus.members, SkillText.family_bonus(bonus)], 17)
			)
		var members := HFlowContainer.new()
		members.add_theme_constant_override("h_separation", 8)
		members.add_theme_constant_override("v_separation", 8)
		box.add_child(members)
		var ids: Array = catalog.troops.keys().filter(
			func(id: StringName) -> bool: return catalog.troops[id].family == family.id
		)
		ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
		for id: StringName in ids:
			var troop: TroopData = catalog.troops[id]
			var link := button(troop.display_name, show_troop.bind(id))
			link.add_theme_color_override("font_color", Palette.rarity(troop.rarity))
			members.add_child(link)
		column.add_child(panel(box))


func _status_tab() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	for status: EffectData.Status in SkillText.STATUS_INFO:
		var info: Array = SkillText.STATUS_INFO[status]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var title := label(info[0], 18, Palette.GOLD)
		title.add_theme_font_override("font", Palette.BOLD_FONT)
		title.custom_minimum_size.x = 140
		row.add_child(title)
		var text := label(info[1], 17)
		text.size_flags_horizontal = SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD
		row.add_child(text)
		box.add_child(row)
	box.add_child(divider())
	var rules := label(SkillText.STATUS_RULES, 16, Palette.MUTED)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(rules)
	content.add_child(panel(box))


func _records_tab() -> void:
	var grid := GridContainer.new()
	grid.name = "RecordsGrid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 10)
	for row: Array in Records.rows(GameState.save, GameState.catalog):
		grid.add_child(label(row[0], 18, Palette.MUTED))
		var value := label(row[1], 18, Palette.GOLD)
		value.add_theme_font_override("font", Palette.BOLD_FONT)
		grid.add_child(value)
	content.add_child(panel(grid))


## A vertical-only ScrollContainer that fills the rest of `parent`.
static func _scroll(parent: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	return scroll
