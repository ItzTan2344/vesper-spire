extends Screen
## Collection and troop details: level up, star up, skill upgrades and gear.

const SORT_MODES := [
	[&"rarity", "Rarity"],
	[&"level", "Level"],
	[&"name", "Name"],
]

const UPGRADE_MODES := [
	[&"", "Any troop"],
	[&"level", "Level up"],
	[&"star", "Star up"],
	[&"skill", "Skill up"],
]

var selected: StringName
var sort_mode: StringName = &"rarity"
var filter_family: StringName = &""
var filter_element: StringName = &""
var filter_role: StringName = &""
var filter_upgrade: StringName = &""
var filter_favorites := false
var filter_query := ""

var _closed_info := {}
var _search_edit: LineEdit
var _grid_holder: ScrollContainer
var _confirm: ConfirmationDialog
var _gear_picker: AcceptDialog
var _gear_preview: ConfirmationDialog
var _comparison: AcceptDialog
var _list_scroll: ScrollContainer
var _details_scroll: ScrollContainer
var _details: VBoxContainer
var _cards := {}
var _last_selected: StringName


func _title() -> String:
	return "Troops"


func _ready() -> void:
	_confirm = ConfirmationDialog.new()
	_confirm.title = "Star up"
	add_child(_confirm)
	_gear_picker = AcceptDialog.new()
	_gear_picker.name = "GearPicker"
	_gear_picker.ok_button_text = "Close"
	_gear_picker.min_size = Vector2i(700, 460)
	add_child(_gear_picker)
	_gear_preview = ConfirmationDialog.new()
	_gear_preview.name = "GearPreview"
	add_child(_gear_preview)
	_comparison = AcceptDialog.new()
	_comparison.name = "TroopComparison"
	_comparison.title = "Troop comparison"
	_comparison.ok_button_text = "Close"
	_comparison.min_size = Vector2i(700, 0)
	add_child(_comparison)
	if GameState.pending_troop_id:
		selected = GameState.pending_troop_id
		GameState.pending_troop_id = &""
	super()


func refresh() -> void:
	var scroll_position := _list_scroll.scroll_vertical if is_instance_valid(_list_scroll) else 0
	var details_scroll_pos := (
		_details_scroll.scroll_vertical
		if is_instance_valid(_details_scroll) and _last_selected == selected
		else 0
	)
	clear(content)
	_cards.clear()
	_details = null
	var save := GameState.save
	var catalog := GameState.catalog
	var all_ids: Array = save.troops.keys()
	if all_ids.is_empty():
		selected = &""
		_last_selected = &""
		var empty := label("No troops owned.", 22, Palette.MUTED)
		empty.size_flags_vertical = SIZE_EXPAND_FILL
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		content.add_child(empty)
		return
	var ids := _filtered_sorted_ids(all_ids, save, catalog)
	if not selected or not save.troops.has(selected):
		selected = ids[0] if not ids.is_empty() else all_ids[0]
	elif not ids.is_empty() and not ids.has(selected):
		selected = ids[0]
		details_scroll_pos = 0

	var split := HBoxContainer.new()
	split.size_flags_vertical = SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 20)
	content.add_child(split)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 500
	left.add_theme_constant_override("separation", 8)
	split.add_child(left)
	_search_edit = LineEdit.new()
	_search_edit.name = "TroopSearch"
	_search_edit.placeholder_text = "Search troops by name..."
	_search_edit.clear_button_enabled = true
	_search_edit.text = filter_query
	_search_edit.text_changed.connect(_on_search_changed)
	left.add_child(_search_edit)
	left.add_child(_filter_bar(catalog))
	_list_scroll = ScrollContainer.new()
	_list_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(_list_scroll)
	_grid_holder = _list_scroll
	_populate_grid(ids, save, scroll_position)

	_details_scroll = ScrollContainer.new()
	_details_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(_details_scroll)
	_details = VBoxContainer.new()
	_details.size_flags_horizontal = SIZE_EXPAND_FILL
	_details.add_theme_constant_override("separation", 12)
	_details_scroll.add_child(_details)
	_fill_details(_details, selected)
	_last_selected = selected
	_details_scroll.set_deferred("scroll_vertical", details_scroll_pos)


func select(id: StringName) -> void:
	if _cards.has(id) and is_instance_valid(_details):
		if _cards.has(selected):
			(_cards[selected] as TroopCard).selected = false
		var changed_selection := selected != id
		selected = id
		_last_selected = id
		(_cards[selected] as TroopCard).selected = true
		clear(_details)
		_fill_details(_details, selected)
		if changed_selection:
			_details_scroll.set_deferred("scroll_vertical", 0)
		return
	selected = id
	refresh()


func set_sort(mode: StringName) -> void:
	sort_mode = mode
	refresh()


func set_family_filter(id: StringName) -> void:
	filter_family = id
	refresh()


func set_element_filter(id: StringName) -> void:
	filter_element = id
	refresh()


func set_role_filter(id: StringName) -> void:
	filter_role = id
	refresh()


func set_upgrade_filter(id: StringName) -> void:
	filter_upgrade = id
	refresh()


func clear_filters() -> void:
	filter_family = &""
	filter_element = &""
	filter_role = &""
	filter_upgrade = &""
	filter_favorites = false
	filter_query = ""
	refresh()


func _on_search_changed(value: String) -> void:
	filter_query = value
	if not is_instance_valid(_grid_holder):
		return
	var save := GameState.save
	var catalog := GameState.catalog
	var ids := _filtered_sorted_ids(save.troops.keys(), save, catalog)
	if not ids.is_empty() and not ids.has(selected):
		selected = ids[0]
		_last_selected = selected
		if is_instance_valid(_details):
			clear(_details)
			_fill_details(_details, selected)
			_details_scroll.set_deferred("scroll_vertical", 0)
	_populate_grid(ids, save, 0)


func _populate_grid(ids: Array, save: PlayerSave, scroll_position: int) -> void:
	clear(_grid_holder)
	_cards.clear()
	if ids.is_empty():
		var none := label("No troops match the active filters.", 17, Palette.MUTED)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_grid_holder.add_child(none)
		return
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var grid_margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		grid_margin.add_theme_constant_override("margin_" + side, 8)
	grid_margin.add_child(grid)
	_grid_holder.add_child(grid_margin)
	for id: StringName in ids:
		var card := owned_card(id)
		card.set_team_slot(save.team.find(id))
		card.clickable = true
		card.selected = id == selected
		card.pressed.connect(select.bind(id), CONNECT_DEFERRED)
		grid.add_child(card)
		_cards[id] = card
	_grid_holder.set_deferred("scroll_vertical", scroll_position)


func _filtered_sorted_ids(all_ids: Array, save: PlayerSave, catalog: Catalog) -> Array:
	var needle := filter_query.strip_edges()
	var ids: Array = []
	for id: StringName in all_ids:
		var troop: TroopData = catalog.troops[id]
		if not needle.is_empty() and not troop.display_name.containsn(needle):
			continue
		if filter_favorites and not save.troops[id].favorite:
			continue
		if filter_family and troop.family != filter_family:
			continue
		if filter_element and troop.element != filter_element:
			continue
		if filter_role and troop.role != filter_role:
			continue
		if not _matches_upgrade(id, save, catalog):
			continue
		ids.append(id)
	ids.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			var ta: TroopData = catalog.troops[a]
			var tb: TroopData = catalog.troops[b]
			match sort_mode:
				&"level":
					var la: int = save.troops[a].level
					var lb: int = save.troops[b].level
					if la != lb:
						return la > lb
				&"name":
					if ta.display_name != tb.display_name:
						return ta.display_name < tb.display_name
			var ra := TroopData.RARITIES.find(ta.rarity)
			var rb := TroopData.RARITIES.find(tb.rarity)
			return ra > rb or (ra == rb and String(a) < String(b))
	)
	return ids


func _matches_upgrade(id: StringName, save: PlayerSave, catalog: Catalog) -> bool:
	match filter_upgrade:
		&"level":
			return Upgrades.can_level_up(save, id, catalog.balance)
		&"star":
			return Upgrades.can_star_up(save, id, catalog.balance)
		&"skill":
			return (
				Upgrades.can_skill_up(save, id, 0, catalog)
				or Upgrades.can_skill_up(save, id, 1, catalog)
			)
	return true


func _filter_bar(catalog: Catalog) -> HFlowContainer:
	var bar := HFlowContainer.new()
	bar.name = "FilterBar"
	bar.add_theme_constant_override("h_separation", 6)
	bar.add_theme_constant_override("v_separation", 6)

	var sort_label := "Rarity"
	for entry: Array in SORT_MODES:
		if entry[0] == sort_mode:
			sort_label = entry[1]
	bar.add_child(_menu_picker("Sort: %s" % sort_label, SORT_MODES, set_sort))

	var fam_items: Array = [[&"", "All families"]]
	for fam: FamilyData in catalog.balance.families:
		fam_items.append([fam.id, fam.display_name])
	var fam_text := family_name(filter_family) if filter_family else "All"
	bar.add_child(_menu_picker("Family: %s" % fam_text, fam_items, set_family_filter))

	var elem_items: Array = [[&"", "All elements"]]
	for elem: StringName in Palette.ELEMENTS.keys():
		elem_items.append([elem, String(elem).capitalize()])
	var elem_text := String(filter_element).capitalize() if filter_element else "All"
	bar.add_child(_menu_picker("Elem: %s" % elem_text, elem_items, set_element_filter))

	var role_items: Array = [[&"", "All roles"]]
	for role: StringName in TroopData.ROLES:
		role_items.append([role, String(role).capitalize()])
	var role_text := String(filter_role).capitalize() if filter_role else "All"
	bar.add_child(_menu_picker("Role: %s" % role_text, role_items, set_role_filter))

	var favorites := button(
		"Favorites only",
		func() -> void:
			filter_favorites = not filter_favorites
			refresh()
	)
	favorites.toggle_mode = true
	favorites.button_pressed = filter_favorites
	bar.add_child(favorites)
	var upgrade_text := "Ready for…"
	for entry: Array in UPGRADE_MODES:
		if filter_upgrade and entry[0] == filter_upgrade:
			upgrade_text = "Ready: %s" % entry[1]
	var upgrade := _menu_picker(upgrade_text, UPGRADE_MODES, set_upgrade_filter)
	upgrade.name = "UpgradeFilter"
	bar.add_child(upgrade)
	if (
		filter_family
		or filter_element
		or filter_role
		or filter_upgrade
		or filter_favorites
		or not filter_query.is_empty()
	):
		var reset := button("Reset", clear_filters)
		reset.custom_minimum_size.y = 32
		bar.add_child(reset)
	return bar


func _menu_picker(caption: String, items: Array, on_pick: Callable) -> MenuButton:
	var menu := MenuButton.new()
	menu.text = "%s ▾" % caption
	menu.flat = false
	menu.custom_minimum_size.y = 32
	var popup := menu.get_popup()
	for i in items.size():
		popup.add_item(items[i][1], i)
	popup.id_pressed.connect(func(idx: int) -> void: on_pick.call(items[idx][0]))
	return menu


func _fill_details(box: VBoxContainer, id: StringName) -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var balance := catalog.balance
	var troop: TroopData = catalog.troops[id]
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	var built := StageFlow.owned_troop(save, id, catalog)
	var stats := built.base_stats
	var level_cap := Upgrades.level_cap(owned, balance)

	var extra_tags: Array[Control] = []
	var team_slot := save.team.find(id)
	if team_slot != -1:
		extra_tags.append(
			chip_panel(&"def", "In team · %s" % SLOT_NAMES[team_slot], 15, Palette.GOLD)
		)
	var progress := HBoxContainer.new()
	progress.add_theme_constant_override("separation", 3)
	GameIcon.add_stars(progress, owned.stars, balance.max_stars, 22)
	var spacer := Control.new()
	spacer.custom_minimum_size.x = 12
	progress.add_child(spacer)
	progress.add_child(label("Lv %d / %d" % [owned.level, level_cap], 18))
	var favorite := button(
		"Remove favorite" if owned.favorite else "Add to favorites",
		func() -> void:
			owned.favorite = not owned.favorite
			GameState.commit()
	)
	var header_actions := HFlowContainer.new()
	header_actions.add_theme_constant_override("h_separation", 8)
	header_actions.add_child(favorite)
	header_actions.add_child(
		button("Compare stats", _compare_troops.bind(id), save.troops.size() < 2)
	)
	box.add_child(hero_header(troop, extra_tags, [progress, header_actions]))
	box.add_child(_star_progress(owned, balance))

	box.add_child(panel(stat_grid(stats)))

	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 10)
	actions.add_theme_constant_override("v_separation", 8)
	box.add_child(actions)
	var level_text := "Max level"
	if owned.level < level_cap:
		var level_cost := Upgrades.level_cost(owned.level, balance)
		level_text = (
			"Level up (%d XP potion%s, %d Gold)"
			% [level_cost.potions, "" if level_cost.potions == 1 else "s", level_cost.gold]
		)
	elif owned.stars < balance.max_stars:
		level_text = "Level cap (star up to raise)"
	var level_button := accent_button(
		level_text,
		_do.bind(Upgrades.level_up.bind(save, id, balance)),
		not Upgrades.can_level_up(save, id, balance)
	)
	if owned.level >= level_cap:
		level_button.add_theme_color_override("font_disabled_color", Palette.MUTED)
	level_button.custom_minimum_size.y = 48
	actions.add_child(level_button)
	var p5 := Upgrades.level_up_preview(save, id, 5, balance)
	var x5_button := button(
		"×5" if p5.levels == 5 or p5.levels == 0 else "+%d" % p5.levels,
		_do_many.bind(Upgrades.level_up_many.bind(save, id, 5, balance)),
		p5.levels == 0
	)
	x5_button.custom_minimum_size = Vector2(64, 48)
	if p5.levels > 0:
		x5_button.tooltip_text = (
			"Gain +%d level%s (to Lv %d): %d XP potions, %d Gold"
			% [
				p5.levels,
				"" if p5.levels == 1 else "s",
				owned.level + p5.levels,
				p5.potions,
				p5.gold,
			]
		)
	actions.add_child(x5_button)
	var pmax := Upgrades.level_up_preview(save, id, -1, balance)
	var max_button := button(
		"Max (+%d)" % pmax.levels if pmax.levels > 0 else "Max",
		_do_many.bind(Upgrades.level_up_many.bind(save, id, -1, balance)),
		pmax.levels == 0
	)
	max_button.custom_minimum_size = Vector2(96, 48)
	if pmax.levels > 0:
		max_button.tooltip_text = (
			"Level up to Lv %d: %d XP potions, %d Gold"
			% [owned.level + pmax.levels, pmax.potions, pmax.gold]
		)
	actions.add_child(max_button)
	var star_cost := Upgrades.star_cost(owned, balance)
	var star_text := "Max stars"
	if not star_cost.is_empty():
		star_text = "Star up (%s)" % _format_star_cost(star_cost)
	var star_button := button(
		star_text, confirm_star_up.bind(id), not Upgrades.can_star_up(save, id, balance)
	)
	star_button.custom_minimum_size.y = 48
	actions.add_child(star_button)

	var skills_box := VBoxContainer.new()
	skills_box.add_theme_constant_override("separation", 8)
	skills_box.add_child(heading("Skills", 22))
	var skills: Array[SkillData] = [troop.skill_1, troop.skill_2]
	for i in skills.size():
		var holder := VBoxContainer.new()
		holder.add_theme_constant_override("separation", 4)
		skills_box.add_child(holder)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		holder.add_child(row)
		var skill_level: int = owned.skill_levels[i]
		var name_label := label("%d · %s" % [i + 1, skills[i].display_name], 18)
		name_label.add_theme_font_override("font", Palette.BOLD_FONT)
		name_label.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(name_label)
		row.add_child(_info_toggle(holder, id, skills[i]))
		if not Upgrades.skill_scales(skills[i]):
			row.add_child(label("Cooldown %d" % skills[i].cooldown, 16, Palette.MUTED))
			continue
		row.add_child(
			label(
				(
					"Lv %d/%d   Cooldown %d"
					% [skill_level, balance.skill_max_level, skills[i].cooldown]
				),
				16,
				Palette.MUTED
			)
		)
		if skill_level < balance.skill_max_level:
			row.add_child(
				button(
					"Upgrade (%d Gold)" % Upgrades.skill_cost(skill_level, balance),
					_do.bind(Upgrades.skill_up.bind(save, id, i, catalog)),
					not Upgrades.can_skill_up(save, id, i, catalog)
				)
			)
		else:
			row.add_child(label("MAX", 16, Palette.GOLD))
	var passive_holder := VBoxContainer.new()
	passive_holder.add_theme_constant_override("separation", 4)
	skills_box.add_child(passive_holder)
	var passive := HBoxContainer.new()
	passive.add_theme_constant_override("separation", 8)
	passive.add_child(GameIcon.make(troop.family, 18))
	var passive_name := label("Passive · %s" % troop.passive.display_name, 18, Palette.GOLD)
	passive_name.size_flags_horizontal = SIZE_EXPAND_FILL
	passive.add_child(passive_name)
	passive.add_child(_info_toggle(passive_holder, id, troop.passive))
	passive_holder.add_child(passive)
	passive_holder.move_child(passive, 0)
	box.add_child(panel(skills_box))

	var gear_box := VBoxContainer.new()
	gear_box.add_theme_constant_override("separation", 8)
	gear_box.add_child(heading("Gear", 22))
	for slot in SLOTS:
		gear_box.add_child(_gear_row(id, slot))
	var worn_gear: Array[GearData] = []
	for uid: int in owned.gear.values():
		worn_gear.append(Upgrades.gear_piece(save, uid, catalog))
	for entry in Leveling.active_gear_sets(worn_gear):
		var gear_set: GearSetData = entry.set
		var count: int = entry.count
		var b2 := stat_bonus_text(gear_set.bonus_2) if gear_set.bonus_2 else ""
		var b3 := stat_bonus_text(gear_set.bonus_3) if gear_set.bonus_3 else ""
		var set_line := "%s (%d/3)  ·  2pc: %s  ·  3pc: %s" % [gear_set.display_name, count, b2, b3]
		var set_label := label(set_line, 15, Palette.GOOD if count >= 2 else Palette.MUTED)
		set_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		gear_box.add_child(set_label)
	box.add_child(panel(gear_box))


func _compare_troops(id: StringName) -> void:
	var catalog := GameState.catalog
	var candidates := GameState.save.troops.keys()
	candidates.erase(id)
	if candidates.is_empty():
		return
	candidates.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			return catalog.troops[a].display_name < catalog.troops[b].display_name
	)
	clear(_comparison)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_comparison.add_child(box)
	var picker_row := HBoxContainer.new()
	picker_row.add_child(label("Compare with", 17, Palette.MUTED))
	var picker := OptionButton.new()
	picker.name = "CompareWith"
	picker.size_flags_horizontal = SIZE_EXPAND_FILL
	for candidate_id: StringName in candidates:
		picker.add_item(catalog.troops[candidate_id].display_name)
		picker.set_item_metadata(picker.item_count - 1, candidate_id)
	picker_row.add_child(picker)
	box.add_child(picker_row)
	box.add_child(label("Current gear and levels · before battle bonuses", 16, Palette.MUTED))
	var table := GridContainer.new()
	table.columns = 3
	table.add_theme_constant_override("h_separation", 22)
	table.add_theme_constant_override("v_separation", 6)
	box.add_child(panel(table))
	picker.item_selected.connect(
		func(index: int) -> void: _fill_comparison(table, id, picker.get_item_metadata(index))
	)
	_fill_comparison(table, id, candidates[0])
	_comparison.popup_centered()


func _fill_comparison(table: GridContainer, left_id: StringName, right_id: StringName) -> void:
	clear(table)
	var save := GameState.save
	var catalog := GameState.catalog
	var left := StageFlow.owned_troop(save, left_id, catalog)
	var right := StageFlow.owned_troop(save, right_id, catalog)
	table.add_child(label("Stat", 17, Palette.MUTED))
	for troop: TroopData in [left, right]:
		var header := VBoxContainer.new()
		header.size_flags_horizontal = SIZE_EXPAND_FILL
		var level: int = save.troops[troop.id].level
		header.add_child(heading(troop.display_name, 20, Palette.rarity(troop.rarity)))
		var context := (
			"Lv %d · %s · %s" % [level, troop.element.capitalize(), troop.role.capitalize()]
		)
		header.add_child(label(context, 16, Palette.MUTED))
		table.add_child(header)
	var left_stats := stat_values(left.base_stats)
	var right_stats := stat_values(right.base_stats)
	for i in STAT_ROWS.size():
		var color := Palette.GOLD if left_stats[i] != right_stats[i] else Palette.TEXT
		table.add_child(label(STAT_ROWS[i][1], 17, Palette.MUTED))
		table.add_child(label(left_stats[i], 17, color))
		table.add_child(label(right_stats[i], 17, color))


## An "i" button that toggles the skill's description inside `holder` (visible by default).
## Collapsed skills stay collapsed across refreshes (`_closed_info`).
func _info_toggle(holder: VBoxContainer, id: StringName, skill: SkillData) -> Button:
	var key := "%s/%s" % [id, skill.id]
	var description := label(SkillText.describe(skill), 15, Palette.MUTED)
	description.name = "SkillInfo"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD
	description.visible = not _closed_info.has(key)
	holder.add_child(description)
	var toggle := Button.new()
	toggle.text = "i"
	toggle.toggle_mode = true
	toggle.button_pressed = description.visible
	toggle.tooltip_text = "Toggle skill description"
	toggle.custom_minimum_size = Vector2(36, 0)
	toggle.size_flags_vertical = SIZE_SHRINK_CENTER
	toggle.toggled.connect(
		func(on: bool) -> void:
			description.visible = on
			if on:
				_closed_info.erase(key)
			else:
				_closed_info[key] = true
	)
	return toggle


static func _format_star_cost(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	var dupes: int = cost.get("dupes", 0)
	var shards: int = cost.get("shards", 0)
	if dupes > 0:
		parts.append("%d dupe%s" % [dupes, "" if dupes == 1 else "s"])
	if shards > 0:
		parts.append("%d shard%s" % [shards, "" if shards == 1 else "s"])
	return " + ".join(parts)


## Duplicates as a big number with a bar toward the next star.
func _star_progress(owned: PlayerSave.OwnedTroop, balance: BalanceData) -> PanelContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var count := VBoxContainer.new()
	count.add_theme_constant_override("separation", 0)
	row.add_child(count)
	count.add_child(label("DUPLICATES", 13, Palette.MUTED))
	var number := heading(str(owned.dupes), 40, Palette.GOLD if owned.dupes else Palette.MUTED)
	number.name = "DupeCount"
	count.add_child(number)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	row.add_child(column)
	var cost := Upgrades.star_cost(owned, balance)
	if cost.is_empty():
		column.add_child(label("Max stars. Extra duplicates turn into Crystals.", 17, Palette.GOLD))
	else:
		var needed: int = cost.dupes + cost.shards
		var is_ready := owned.dupes >= needed
		var caption := (
			"%d / %d duplicates for %d★" % [mini(owned.dupes, needed), needed, owned.stars + 1]
		)
		var shards := GameState.save.universal_shards
		if not is_ready and shards >= cost.shards:
			caption += "  ·  %d universal shards cover the rest" % cost.shards
		elif not is_ready:
			caption += "  ·  or %d universal shards (have %d)" % [cost.shards, shards]
		column.add_child(label(caption, 17, Palette.GOOD if is_ready else Palette.TEXT))
		var bar := ProgressBar.new()
		bar.custom_minimum_size.y = 12
		bar.show_percentage = false
		bar.max_value = needed
		bar.value = owned.dupes
		if is_ready:
			bar.modulate = Palette.GOOD
		column.add_child(bar)
	if owned.boss_shards:
		var next := "Crystals" if cost.is_empty() else "duplicate"
		var text := (
			"Boss shards %d / %d (next: %s)"
			% [owned.boss_shards, balance.boss_shards_per_dupe, next]
		)
		column.add_child(label(text, 15, Palette.MUTED))
	return panel(row)


func _gear_row(id: StringName, slot: StringName) -> HBoxContainer:
	var save := GameState.save
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(GameIcon.make(SLOT_ICONS[slot], 20))
	var slot_label := label(String(slot).capitalize(), 17)
	slot_label.custom_minimum_size.x = 76
	row.add_child(slot_label)
	var worn_uid: int = save.troops[id].gear.get(slot, 0)
	var caption := "Browse %s" % slot
	if worn_uid:
		caption = _gear_caption(worn_uid)
	var browse := button(caption, _browse_gear.bind(id, slot))
	browse.name = "%sGear" % String(slot).capitalize()
	browse.size_flags_horizontal = SIZE_EXPAND_FILL
	browse.clip_text = true
	browse.tooltip_text = caption
	row.add_child(browse)
	if worn_uid:
		row.add_child(_enhance_button(worn_uid))
	return row


func _browse_gear(id: StringName, slot: StringName) -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var worn_uid: int = save.troops[id].gear.get(slot, 0)
	clear(_gear_picker)
	var body := VBoxContainer.new()
	_gear_picker.add_child(body)

	var filters := HBoxContainer.new()
	body.add_child(filters)
	var search := LineEdit.new()
	search.name = "GearSearch"
	search.placeholder_text = "Search gear, stats, sets or wearers"
	search.clear_button_enabled = true
	search.size_flags_horizontal = SIZE_EXPAND_FILL
	filters.add_child(search)
	var free_only := CheckBox.new()
	free_only.text = "Unequipped only"
	filters.add_child(free_only)

	if worn_uid:
		body.add_child(button("Unequip current %s" % slot, _choose_gear.bind(id, slot, 0)))

	var empty := label("No matching gear.", 17, Palette.MUTED)
	body.add_child(empty)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	body.add_child(scroll)
	var options := VBoxContainer.new()
	options.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(options)
	var free_buttons: Dictionary[Button, bool] = {}
	var uids: Array = save.gear.keys()
	uids.sort()
	for uid: int in uids:
		var piece: GearData = catalog.gear[save.gear[uid]]
		if piece.slot != slot or uid == worn_uid:
			continue
		var wearer := save.gear_owner(uid)
		var caption := _gear_caption(uid)
		if wearer:
			caption += "  ·  On %s" % catalog.troops[wearer].display_name
		var option := button(caption, _choose_gear.bind(id, slot, uid))
		option.name = "GearCopy%d" % uid
		option.alignment = HORIZONTAL_ALIGNMENT_LEFT
		option.clip_text = true
		option.tooltip_text = caption
		options.add_child(option)
		if not wearer:
			free_buttons[option] = true
	var filter := func(_value: Variant) -> void:
		var query := search.text.strip_edges()
		var has_matches := false
		for option: Button in options.get_children():
			option.visible = (
				(not free_only.button_pressed or option in free_buttons)
				and (query.is_empty() or option.text.containsn(query))
			)
			has_matches = has_matches or option.visible
		empty.visible = not has_matches
		scroll.scroll_vertical = 0
	search.text_changed.connect(filter)
	free_only.toggled.connect(filter)
	filter.call(null)
	_gear_picker.title = "%s · %s gear" % [catalog.troops[id].display_name, slot.capitalize()]
	_gear_picker.popup_centered(_gear_picker.min_size)
	search.grab_focus()


func _gear_caption(uid: int) -> String:
	var save := GameState.save
	var piece := Upgrades.gear_piece(save, uid, GameState.catalog)
	var level := Upgrades.gear_level(save, uid)
	var plus := " +%d" % level if level else ""
	var set_tag := " [%s]" % piece.gear_set.display_name if piece.gear_set else ""
	return "%s%s%s  T%d  %s" % [piece.display_name, plus, set_tag, piece.tier, gear_stats(piece)]


func _choose_gear(id: StringName, slot: StringName, uid: int) -> void:
	_gear_picker.hide()
	_preview_gear(id, slot, uid)


## "Enhance" for the worn copy `uid`: shows the next level's cost and spends the Gold on a press.
func _enhance_button(uid: int) -> Button:
	var save := GameState.save
	var catalog := GameState.catalog
	var cost := Upgrades.gear_cost(save, uid, catalog)
	var level := Upgrades.gear_level(save, uid)
	var text := "Max +%d" % level if cost < 0 else "Enhance +%d (%d Gold)" % [level + 1, cost]
	var enhance := button(text, _do.bind(Upgrades.enhance_gear.bind(save, uid, catalog)))
	enhance.name = "EnhanceGear"
	enhance.disabled = not Upgrades.can_enhance_gear(save, uid, catalog)
	enhance.tooltip_text = (
		"+%d%% of the piece's HP, ATK and DEF per level, up to +%d."
		% [roundi(catalog.balance.gear_bonus_per_level * 100), catalog.balance.gear_max_level]
	)
	return enhance


func _preview_gear(id: StringName, slot: StringName, uid: int) -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var current := StageFlow.owned_troop(save, id, catalog)
	var proposed := StageFlow.owned_troop(save, id, catalog, slot, uid)
	var before := stat_values(current.base_stats)
	var after := stat_values(proposed.base_stats)
	var lines := PackedStringArray()
	for i in STAT_ROWS.size():
		if before[i] != after[i]:
			lines.append("%s   %s → %s" % [STAT_ROWS[i][1], before[i], after[i]])
	var wearer := save.gear_owner(uid) if uid else &""
	var change := "Unequip %s" % String(slot).capitalize()
	if uid:
		change = "Equip %s" % catalog.gear[save.gear[uid]].display_name
	var detail := "\n".join(lines) if not lines.is_empty() else "Stats stay the same."
	if wearer and wearer != id:
		detail += "\n\nMoves gear from %s." % catalog.troops[wearer].display_name
	_gear_preview.title = change
	_gear_preview.ok_button_text = "Equip" if uid else "Unequip"
	_gear_preview.dialog_text = "%s\n\n%s" % [current.display_name, detail]
	for connection in _gear_preview.confirmed.get_connections():
		_gear_preview.confirmed.disconnect(connection.callable)
	_gear_preview.confirmed.connect(set_gear.bind(id, slot, uid), CONNECT_ONE_SHOT)
	_gear_preview.reset_size()
	_gear_preview.popup_centered()


## `uid` 0 takes the slot's gear off.
func set_gear(id: StringName, slot: StringName, uid: int) -> void:
	if uid:
		Upgrades.equip(GameState.save, id, uid, GameState.catalog)
	else:
		Upgrades.unequip(GameState.save, id, slot)
	GameState.commit()


func confirm_star_up(id: StringName) -> void:
	var cost := Upgrades.star_cost(GameState.save.troops[id], GameState.catalog.balance)
	_confirm.dialog_text = (
		"Spend %s to star up %s?"
		% [_format_star_cost(cost), GameState.catalog.troops[id].display_name]
	)
	for connection in _confirm.confirmed.get_connections():
		_confirm.confirmed.disconnect(connection.callable)
	_confirm.confirmed.connect(
		_do.bind(Upgrades.star_up.bind(GameState.save, id, GameState.catalog.balance))
	)
	_confirm.popup_centered()


func _do(action: Callable) -> void:
	if action.call():
		Sfx.play(&"upgrade")
		GameState.commit()


func _do_many(action: Callable) -> void:
	if action.call() > 0:
		Sfx.play(&"upgrade")
		GameState.commit()
