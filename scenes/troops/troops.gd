extends Screen
## The collection as cards, with the picked troop in the side panel: level up, star up, skill
## upgrades, gear and compare on one page.

const SIDE_WIDTH := 504.0
const FADE_SHADER := preload("res://assets/shaders/art_fade.gdshader")
const HERO_ART := Vector2(300, 176)

const SORT_MODES := [
	[&"rarity", "Rarity"],
	[&"level", "Level"],
	[&"name", "Name"],
]

## The quick filters: [id, name]. Several can be on at once.
const QUICK_FILTERS := [
	[&"level", "Can level up"],
	[&"star", "Can star up"],
	[&"skill", "Can skill up"],
	[&"team", "In team"],
	[&"favorite", "Favorites"],
]
## Room for the full names in one line.
const STAT_NAMES := ["HP", "ATK", "DEF", "SPD", "Crit", "Crit DMG", "Effect", "Resist"]

var selected: StringName
var sort_mode: StringName = &"rarity"
var filter_family: StringName = &""
var filter_element: StringName = &""
var filter_role: StringName = &""
## The quick filters that are on, as id → true.
var quick := {}
var filter_query := ""

var _search_edit: LineEdit
var _grid_holder: ScrollContainer
var _confirm: ConfirmationDialog
var _gear_picker: AcceptDialog
var _gear_preview: ConfirmationDialog
var _comparison: TroopComparison
var _list_scroll: ScrollContainer
var _all_chip: Button
var _details_scroll: ScrollContainer
var _details: VBoxContainer
## Troop id -> its place in the grid. Cards are built when they come into view.
var _holders := {}
var _cards := {}
var _ring: Panel
var _last_selected: StringName
var _side: Panel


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
	_comparison = TroopComparison.new()
	add_child(_comparison)
	if GameState.pending_troop_id:
		selected = GameState.pending_troop_id
		GameState.pending_troop_id = &""
	super()


func refresh() -> void:
	if not _side:
		_side = add_side_panel(SIDE_WIDTH)
	var scroll_position := _list_scroll.scroll_vertical if is_instance_valid(_list_scroll) else 0
	var details_scroll_pos := (
		_details_scroll.scroll_vertical
		if is_instance_valid(_details_scroll) and _last_selected == selected
		else 0
	)
	clear(content)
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
	split.add_theme_constant_override("separation", 48)
	content.add_child(split)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	split.add_child(left)
	left.add_child(_filter_bar(catalog))
	left.add_child(_quick_bar())
	_list_scroll = ScrollContainer.new()
	_list_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(_list_scroll)
	_grid_holder = _list_scroll
	_populate_grid(ids, scroll_position)

	_details = VBoxContainer.new()
	_details.custom_minimum_size.x = SIDE_WIDTH - 48
	_details.add_theme_constant_override("separation", 10)
	split.add_child(_details)
	_fill_details(_details, selected)
	_last_selected = selected
	_details_scroll.set_deferred("scroll_vertical", details_scroll_pos)


func select(id: StringName) -> void:
	if _holders.has(id) and is_instance_valid(_details):
		var changed_selection := selected != id
		selected = id
		_last_selected = id
		_mark(id)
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


func toggle_quick(id: StringName) -> void:
	if not quick.erase(id):
		quick[id] = true
	refresh()


func clear_filters() -> void:
	filter_family = &""
	filter_element = &""
	filter_role = &""
	quick.clear()
	filter_query = ""
	refresh()


func _is_filtered() -> bool:
	return bool(
		filter_family or filter_element or filter_role or not quick.is_empty() or filter_query
	)


func _on_search_changed(value: String) -> void:
	filter_query = value
	_all_chip.set_pressed_no_signal(not _is_filtered())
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
	_populate_grid(ids, 0)


## Rings the picked card in cream: gold would vanish on a Legendary's frame.
func _mark(id: StringName) -> void:
	if is_instance_valid(_ring):
		_ring.free()
	_ring = Panel.new()
	_ring.name = "PickedRing"
	_ring.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ring.mouse_filter = MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = Palette.TEXT
	style.set_border_width_all(2)
	style.set_corner_radius_all(11)
	style.set_expand_margin_all(4)
	_ring.add_theme_stylebox_override("panel", style)
	_holders[id].add_child(_ring)


func _populate_grid(ids: Array, scroll_position: int) -> void:
	clear(_grid_holder)
	# Cards already seen come back at once, so a level-up doesn't make them blink.
	var seen := _cards.duplicate()
	_cards.clear()
	_holders.clear()
	if ids.is_empty():
		var none := label("No troops match the active filters.", 17, Palette.MUTED)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_grid_holder.add_child(none)
		return
	var grid := HFlowContainer.new()
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 12)
	var grid_margin := MarginContainer.new()
	grid_margin.size_flags_horizontal = SIZE_EXPAND_FILL
	for side in ["left", "top", "right", "bottom"]:
		grid_margin.add_theme_constant_override("margin_" + side, 4)
	grid_margin.add_child(grid)
	_grid_holder.add_child(grid_margin)
	var lazy := LazyCards.new(_grid_holder)
	for id: StringName in ids:
		var holder := Control.new()
		holder.custom_minimum_size = TroopCard.SIZE
		holder.mouse_filter = MOUSE_FILTER_IGNORE
		grid.add_child(holder)
		_holders[id] = holder
		if seen.has(id):
			_build_card(id)
		else:
			lazy.add(holder, _build_card.bind(id))
		if id == selected:
			_mark(id)
	if scroll_position > 0:
		_restore_scroll(grid_margin, scroll_position)


## The new list has no height until it is laid out, which would pull the scroll back to the top.
## So it is held tall enough for one frame.
func _restore_scroll(list: Control, place: int) -> void:
	var bar := _list_scroll.get_v_scroll_bar()
	list.custom_minimum_size.y = place + get_viewport_rect().size.y
	bar.max_value = list.custom_minimum_size.y
	_list_scroll.scroll_vertical = place
	await get_tree().process_frame
	if is_instance_valid(list):
		list.custom_minimum_size.y = 0


func _build_card(id: StringName) -> void:
	var card := owned_card(id)
	card.set_team_slot(GameState.save.team.find(id))
	card.clickable = true
	card.pressed.connect(select.bind(id), CONNECT_DEFERRED)
	_holders[id].add_child(card)
	_holders[id].move_child(card, 0)
	_cards[id] = card


func _filtered_sorted_ids(all_ids: Array, save: PlayerSave, catalog: Catalog) -> Array:
	var needle := filter_query.strip_edges()
	var ids: Array = []
	for id: StringName in all_ids:
		var troop: TroopData = catalog.troops[id]
		if not needle.is_empty() and not troop.display_name.containsn(needle):
			continue
		if filter_family and troop.family != filter_family:
			continue
		if filter_element and troop.element != filter_element:
			continue
		if filter_role and troop.role != filter_role:
			continue
		if not quick.keys().all(
			func(filter: StringName) -> bool: return _matches_quick(filter, id, save, catalog)
		):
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


func _matches_quick(filter: StringName, id: StringName, save: PlayerSave, catalog: Catalog) -> bool:
	match filter:
		&"team":
			return save.team.has(id)
		&"favorite":
			return save.troops[id].favorite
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


func _filter_bar(catalog: Catalog) -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.name = "FilterBar"
	bar.add_theme_constant_override("separation", 6)
	_search_edit = LineEdit.new()
	_search_edit.name = "TroopSearch"
	_search_edit.placeholder_text = "Search"
	_search_edit.clear_button_enabled = true
	_search_edit.text = filter_query
	_search_edit.size_flags_horizontal = SIZE_EXPAND_FILL
	_search_edit.size_flags_vertical = SIZE_SHRINK_CENTER
	_search_edit.text_changed.connect(_on_search_changed)
	bar.add_child(_search_edit)
	bar.add_child(element_filter(filter_element, set_element_filter))

	var role_text := String(filter_role).capitalize() if filter_role else "Role"
	bar.add_child(_fixed_width(menu_picker(role_text, role_items(), set_role_filter), 98))
	var families: Array = [[&"", "All families"]]
	for family: FamilyData in catalog.balance.families:
		families.append([family.id, family.display_name])
	var family_text := family_name(filter_family) if filter_family else "Family"
	bar.add_child(_fixed_width(menu_picker(family_text, families, set_family_filter), 104))
	var sort_text := ""
	for entry: Array in SORT_MODES:
		if entry[0] == sort_mode:
			sort_text = "By %s" % String(entry[1]).to_lower()
	var sorter := _fixed_width(menu_picker(sort_text, SORT_MODES, set_sort), 104)
	sorter.tooltip_text = "Sort order"
	bar.add_child(sorter)
	return bar


## Long names are cut instead of pushing the bar wider than the cards.
func _fixed_width(menu: MenuButton, width: float) -> MenuButton:
	menu.custom_minimum_size.x = width
	menu.clip_text = true
	menu.tooltip_text = menu.text.trim_suffix(" ▾")
	menu.add_theme_font_size_override("font_size", 16)
	return menu


## "All" clears every filter. The others show how many troops they match.
func _quick_bar() -> HFlowContainer:
	var save := GameState.save
	var catalog := GameState.catalog
	var bar := HFlowContainer.new()
	bar.name = "QuickFilters"
	bar.add_theme_constant_override("h_separation", 5)
	bar.add_theme_constant_override("v_separation", 6)
	_all_chip = _quick_chip("All %d" % save.troops.size(), clear_filters, not _is_filtered())
	bar.add_child(_all_chip)
	for entry: Array in QUICK_FILTERS:
		var id: StringName = entry[0]
		var count: int = save.troops.keys().reduce(
			func(sum: int, troop_id: StringName) -> int:
				return sum + int(_matches_quick(id, troop_id, save, catalog)),
			0
		)
		var chip := _quick_chip("%s %d" % [entry[1], count], toggle_quick.bind(id), quick.has(id))
		chip.name = "Quick_%s" % id
		bar.add_child(chip)
	return bar


func _quick_chip(caption: String, on_pressed: Callable, is_on: bool) -> Button:
	var chip := button(caption, on_pressed)
	chip.toggle_mode = true
	chip.button_pressed = is_on
	chip.add_theme_font_size_override("font_size", 14)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var style: StyleBox = get_theme_stylebox(state, &"Button").duplicate()
		style.content_margin_left = 11
		style.content_margin_right = 11
		style.content_margin_top = 5
		style.content_margin_bottom = 5
		chip.add_theme_stylebox_override(state, style)
	return chip


## Name, stats, level and stars stay put above the skills, and gear below them. Only the skills
## scroll, when their text is long.
func _fill_details(box: VBoxContainer, id: StringName) -> void:
	var troop: TroopData = GameState.catalog.troops[id]
	box.add_child(_hero(troop))
	var stats := HBoxContainer.new()
	stats.name = "Stats"
	stats.add_theme_constant_override("separation", 0)
	var values := stat_values(StageFlow.owned_stats(GameState.save, id, GameState.catalog))
	for i in values.size():
		var cell := stat_cell(STAT_NAMES[i], values[i])
		cell.tooltip_text = STAT_ROWS[i][1]
		stats.add_child(cell)
	box.add_child(stats)
	box.add_child(HSeparator.new())
	box.add_child(_level_row(id))
	box.add_child(_star_row(id))
	box.add_child(HSeparator.new())
	_details_scroll = ScrollContainer.new()
	_details_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_details_scroll)
	_details_scroll.add_child(_skill_list(id))
	_add_gear(box, id)


func _hero(troop: TroopData) -> Control:
	var save := GameState.save
	var owned: PlayerSave.OwnedTroop = save.troops[troop.id]
	var hero := Control.new()
	hero.name = "HeroShowcase"
	hero.custom_minimum_size.y = 142
	var art := portrait(troop)
	art.name = "HeroPortrait"
	art.set_anchors_preset(PRESET_TOP_RIGHT)
	art.offset_left = 24 - HERO_ART.x
	art.offset_right = 24
	art.offset_top = -14
	art.offset_bottom = HERO_ART.y - 14
	var picture := art.get_child(0) as TextureRect
	if picture:
		var fade := ShaderMaterial.new()
		fade.shader = FADE_SHADER
		fade.set_shader_parameter("rect_size", HERO_ART)
		fade.set_shader_parameter("fade", Vector4(110, 24, 30, 90))
		picture.material = fade
	hero.add_child(art)

	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_END
	info.add_theme_constant_override("separation", 4)
	info.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hero.add_child(info)
	var team_slot := save.team.find(troop.id)
	if team_slot >= 0:
		var place := label("In team · %s" % SLOT_NAMES[team_slot], 15, Palette.GOLD)
		place.add_theme_font_override("font", Palette.BOLD_FONT)
		info.add_child(place)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	info.add_child(line)
	var title := heading(short_name(troop), 32)
	title.tooltip_text = troop.display_name
	title.mouse_filter = MOUSE_FILTER_PASS
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(title)
	var favorite := button(
		"",
		func() -> void:
			owned.favorite = not owned.favorite
			GameState.commit()
	)
	favorite.name = "Favorite"
	favorite.custom_minimum_size = Vector2(40, 38)
	favorite.size_flags_vertical = SIZE_SHRINK_CENTER
	favorite.tooltip_text = "Remove favorite" if owned.favorite else "Add to favorites"
	center_icon(favorite, &"hp", 18, Palette.ELITE if owned.favorite else Palette.MUTED)
	line.add_child(favorite)
	var compare := button("Compare", _comparison.compare.bind(troop.id), save.troops.size() < 2)
	compare.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(compare)

	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 5)
	info.add_child(tags)
	var gems := HBoxContainer.new()
	gems.name = "HeroGems"
	gems.add_theme_constant_override("separation", 1)
	var rarity_color := Palette.rarity(troop.rarity)
	for _i in int(Palette.RARITY_GEMS.get(troop.rarity, 1)):
		gems.add_child(GameIcon.make(&"rarity_gem", 14, rarity_color))
	tags.add_child(gems)
	tags.add_child(label(String(troop.rarity).capitalize(), 16, rarity_color))
	for tag: Array in [
		[ROLE_ICONS[troop.role], String(troop.role).capitalize()],
		[troop.element, String(troop.element).capitalize()],
		[troop.family, family_name(troop.family)],
	]:
		var gap := Control.new()
		gap.custom_minimum_size.x = 4
		tags.add_child(gap)
		tags.add_child(GameIcon.make(tag[0], 16))
		tags.add_child(label(tag[1], 16))
	return hero


func _level_row(id: StringName) -> HBoxContainer:
	var save := GameState.save
	var balance := GameState.catalog.balance
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	var level_cap := Upgrades.level_cap(owned, balance)
	var row := HBoxContainer.new()
	row.name = "LevelRow"
	row.add_theme_constant_override("separation", 8)
	var column := _progress_column(row, owned.level, level_cap)
	var line := column.get_child(0) as HBoxContainer
	var caption := label("Level %d of %d" % [owned.level, level_cap], 17)
	caption.add_theme_font_override("font", Palette.BOLD_FONT)
	caption.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(caption)
	if owned.level < level_cap:
		var cost := Upgrades.level_cost(owned.level, balance)
		_add_price(line, &"xp_potions", cost.potions, save.xp_potions)
		_add_price(line, &"gold", cost.gold, save.gold)
	else:
		var is_max := owned.stars >= balance.max_stars
		line.add_child(label("Max level" if is_max else "Star up to raise", 15, Palette.GOLD))
	row.add_child(
		accent_button(
			"Level up",
			_do.bind(Upgrades.level_up.bind(save, id, balance)),
			not Upgrades.can_level_up(save, id, balance)
		)
	)
	for count: int in [5, -1]:
		var plan := Upgrades.level_up_preview(save, id, count, balance)
		var many := button(
			"Max" if count < 0 else "+%d" % (plan.levels if plan.levels else count),
			_do.bind(Upgrades.level_up_many.bind(save, id, count, balance)),
			plan.levels == 0
		)
		if plan.levels:
			many.tooltip_text = (
				"To level %d: %d XP potions, %d Gold"
				% [owned.level + plan.levels, plan.potions, plan.gold]
			)
		row.add_child(many)
	for action: Control in row.get_children().slice(1):
		action.size_flags_vertical = SIZE_SHRINK_CENTER
	return row


## Stars, and duplicates toward the next one.
func _star_row(id: StringName) -> HBoxContainer:
	var save := GameState.save
	var balance := GameState.catalog.balance
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	var cost := Upgrades.star_cost(owned, balance)
	var needed: int = cost.dupes + cost.shards if cost else 0
	var row := HBoxContainer.new()
	row.name = "StarRow"
	row.add_theme_constant_override("separation", 8)
	var column := _progress_column(row, owned.dupes if cost else 1, needed if cost else 1)
	var line := column.get_child(0) as HBoxContainer
	var stars := HBoxContainer.new()
	stars.size_flags_horizontal = SIZE_EXPAND_FILL
	stars.add_theme_constant_override("separation", 2)
	GameIcon.add_stars(stars, owned.stars, balance.max_stars, 18)
	line.add_child(stars)
	var caption := "Max stars"
	var tone := Palette.GOLD
	var detail := "Extra duplicates turn into Crystals."
	if cost:
		var is_ready := owned.dupes >= needed
		caption = "%d of %d duplicates" % [owned.dupes, needed]
		if is_ready:
			caption = "%d duplicates, needs %d" % [owned.dupes, needed]
		tone = Palette.GOOD if is_ready else Palette.MUTED
		detail = "Star up costs %s." % _format_star_cost(cost)
		if not is_ready:
			if save.universal_shards >= cost.shards:
				caption = "%d universal shards cover it" % cost.shards
				tone = Palette.GOOD
			detail += (
				"\n%d universal shards can stand in for missing duplicates (you have %d)."
				% [cost.shards, save.universal_shards]
			)
		if is_ready:
			(column.get_child(1) as ProgressBar).modulate = Palette.GOOD
	line.add_child(label(caption, 15, tone))
	column.tooltip_text = detail
	if owned.boss_shards:
		var next := "duplicate" if cost else "Crystals"
		var text := (
			"Boss shards %d of %d, next: %s"
			% [owned.boss_shards, balance.boss_shards_per_dupe, next]
		)
		column.add_child(label(text, 14, Palette.MUTED))
	var star_up := button(
		"Star up", confirm_star_up.bind(id), not Upgrades.can_star_up(save, id, balance)
	)
	star_up.custom_minimum_size.x = 150
	star_up.size_flags_vertical = SIZE_SHRINK_CENTER
	star_up.tooltip_text = detail
	row.add_child(star_up)
	return row


## Adds to `row` a column with an empty line of text over a bar.
func _progress_column(row: HBoxContainer, value: int, goal: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 5)
	column.mouse_filter = MOUSE_FILTER_STOP
	row.add_child(column)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 5)
	line.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(line)
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 8
	bar.show_percentage = false
	bar.max_value = goal
	bar.value = value
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(bar)
	return column


func _add_price(line: HBoxContainer, currency: StringName, amount: int, owned: int) -> void:
	line.add_child(GameIcon.make(currency, 16))
	line.add_child(
		label(_format_amount(amount), 15, Palette.MUTED if owned >= amount else Palette.BAD)
	)


func _skill_list(id: StringName) -> VBoxContainer:
	var troop: TroopData = GameState.catalog.troops[id]
	var list := VBoxContainer.new()
	list.name = "Skills"
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 9)
	var skills: Array[SkillData] = [troop.skill_1, troop.skill_2, troop.passive]
	for i in skills.size():
		var entry := VBoxContainer.new()
		entry.add_theme_constant_override("separation", 0)
		list.add_child(entry)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		entry.add_child(row)
		var title := label(skills[i].display_name, 17)
		title.add_theme_font_override("font", Palette.BOLD_FONT)
		title.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(title)
		if skills[i] == troop.passive:
			row.add_child(label("Passive", 15, Palette.MUTED))
		else:
			_add_skill_level(row, id, i, skills[i])
		var text := label(SkillText.describe(skills[i]), 15, Palette.MUTED)
		text.name = "SkillInfo"
		text.autowrap_mode = TextServer.AUTOWRAP_WORD
		entry.add_child(text)
	return list


## How often the skill comes up, its level and the button that raises it.
func _add_skill_level(row: HBoxContainer, id: StringName, index: int, skill: SkillData) -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var balance := catalog.balance
	var pace := "every turn" if skill.cooldown <= 1 else "every %d turns" % skill.cooldown
	if not Upgrades.skill_scales(skill):
		row.add_child(label(pace.left(1).to_upper() + pace.substr(1), 15, Palette.MUTED))
		return
	var level: int = save.troops[id].skill_levels[index]
	var max_level := balance.skill_max_level
	if level >= max_level:
		row.add_child(label("Max level, %s" % pace, 15, Palette.GOLD))
		return
	row.add_child(label("Lv %d of %d, %s" % [level, max_level, pace], 15, Palette.MUTED))
	var upgrade := button(
		_format_amount(Upgrades.skill_cost(level, balance)),
		_do.bind(Upgrades.skill_up.bind(save, id, index, catalog)),
		not Upgrades.can_skill_up(save, id, index, catalog)
	)
	upgrade.name = "Upgrade"
	upgrade.tooltip_text = "Upgrade to level %d for Gold" % (level + 1)
	upgrade.add_theme_font_size_override("font_size", 15)
	row.add_child(_slim(with_icon(upgrade, &"gold", 16)))


## Trims a button's height so it fits in a line of text.
func _slim(target: Button) -> Button:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style := target.get_theme_stylebox(state).duplicate() as StyleBox
		style.content_margin_top = 2
		style.content_margin_bottom = 3
		target.add_theme_stylebox_override(state, style)
	target.size_flags_vertical = SIZE_SHRINK_CENTER
	return target


func _add_gear(box: VBoxContainer, id: StringName) -> void:
	var save := GameState.save
	var worn_gear: Array[GearData] = []
	for uid: int in save.troops[id].gear.values():
		worn_gear.append(Upgrades.gear_piece(save, uid, GameState.catalog))
	for entry in Leveling.active_gear_sets(worn_gear):
		var gear_set: GearSetData = entry.set
		var count: int = entry.count
		var parts := PackedStringArray(["%s set, %d of 3" % [gear_set.display_name, count]])
		if gear_set.bonus_2:
			parts.append("2 pieces: %s" % stat_bonus_text(gear_set.bonus_2))
		if gear_set.bonus_3:
			parts.append("3 pieces: %s" % stat_bonus_text(gear_set.bonus_3))
		var line := label("   ".join(parts), 14, Palette.GOOD if count >= 2 else Palette.MUTED)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD
		box.add_child(line)
	var row := HBoxContainer.new()
	row.name = "Gear"
	row.add_theme_constant_override("separation", 8)
	for slot in SLOTS:
		row.add_child(_gear_slot(id, slot))
	box.add_child(row)


static func _format_star_cost(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	var dupes: int = cost.get("dupes", 0)
	var shards: int = cost.get("shards", 0)
	if dupes > 0:
		parts.append("%d dupe%s" % [dupes, "" if dupes == 1 else "s"])
	if shards > 0:
		parts.append("%d shard%s" % [shards, "" if shards == 1 else "s"])
	return " + ".join(parts)


## A slot's tile: what it holds, or an invitation to choose, and "Enhance" under a worn piece.
func _gear_slot(id: StringName, slot: StringName) -> VBoxContainer:
	var save := GameState.save
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	var worn_uid: int = save.troops[id].gear.get(slot, 0)
	var browse := button("", _browse_gear.bind(id, slot))
	browse.name = "%sGear" % String(slot).capitalize()
	browse.custom_minimum_size.y = 52
	browse.tooltip_text = _gear_caption(worn_uid) if worn_uid else "Choose %s" % slot
	for state in ["normal", "hover", "pressed"]:
		var lit: bool = state != "normal"
		var style := Palette.panel_style(
			Palette.PANEL_HI if lit else Palette.INK, Palette.GOLD if lit else Palette.LINE, 10
		)
		style.shadow_size = 0
		browse.add_theme_stylebox_override(state, style)
	column.add_child(browse)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	row.add_theme_constant_override("separation", 8)
	browse.add_child(row)
	row.add_child(
		GameIcon.make(SLOT_ICONS[slot], 20, Color.TRANSPARENT if worn_uid else Palette.MUTED)
	)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", -3)
	row.add_child(text)
	var title := String(slot).capitalize()
	var detail := "Choose gear"
	if worn_uid:
		var piece := Upgrades.gear_piece(save, worn_uid, GameState.catalog)
		var level := Upgrades.gear_level(save, worn_uid)
		title = piece.display_name
		detail = "Tier %d" % piece.tier + (" +%d" % level if level else "")
	var name_label := label(title, 15)
	name_label.add_theme_font_override("font", Palette.BOLD_FONT)
	text.add_child(name_label)
	text.add_child(label(detail, 14, Palette.MUTED if worn_uid else Palette.GOLD))
	for line: Label in text.get_children():
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for control: Control in browse.find_children("*", "Control", true, false):
		control.mouse_filter = MOUSE_FILTER_IGNORE
	if worn_uid:
		column.add_child(_enhance_button(worn_uid))
	return column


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
	var text := "Max +%d" % level if cost < 0 else "Enhance  %s" % _format_amount(cost)
	var enhance := button(text, _do.bind(Upgrades.enhance_gear.bind(save, uid, catalog)))
	enhance.name = "EnhanceGear"
	enhance.disabled = not Upgrades.can_enhance_gear(save, uid, catalog)
	enhance.add_theme_font_size_override("font_size", 15)
	enhance.tooltip_text = (
		"Costs Gold. +%d%% of the piece's HP, ATK and DEF per level, up to +%d."
		% [roundi(catalog.balance.gear_bonus_per_level * 100), catalog.balance.gear_max_level]
	)
	return _slim(enhance)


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
	Missions.sync(GameState.save, Clock.today())
	if action.call():
		Sfx.play(&"upgrade")
		GameState.commit()
