extends Screen
## Collection and troop details: level up, star up, skill upgrades and gear.

var selected: StringName

var _open_info := {}
var _confirm: ConfirmationDialog
var _list_scroll: ScrollContainer


func _title() -> String:
	return "Troops"


func _ready() -> void:
	_confirm = ConfirmationDialog.new()
	_confirm.title = "Star up"
	add_child(_confirm)
	super()


func refresh() -> void:
	var scroll_position := _list_scroll.scroll_vertical if is_instance_valid(_list_scroll) else 0
	clear(content)
	var save := GameState.save
	var catalog := GameState.catalog
	var ids: Array = save.troops.keys()
	if ids.is_empty():
		selected = &""
		var empty := label("No troops owned.", 22, Palette.MUTED)
		empty.size_flags_vertical = SIZE_EXPAND_FILL
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		content.add_child(empty)
		return
	ids.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			var ra := TroopData.RARITIES.find(catalog.troops[a].rarity)
			var rb := TroopData.RARITIES.find(catalog.troops[b].rarity)
			return ra > rb or (ra == rb and String(a) < String(b))
	)
	if not selected or not save.troops.has(selected):
		selected = ids[0]

	var split := HBoxContainer.new()
	split.size_flags_vertical = SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 20)
	content.add_child(split)
	_list_scroll = ScrollContainer.new()
	_list_scroll.custom_minimum_size.x = 500
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(_list_scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var grid_margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		grid_margin.add_theme_constant_override("margin_" + side, 8)
	grid_margin.add_child(grid)
	_list_scroll.add_child(grid_margin)
	for id: StringName in ids:
		var card := owned_card(id)
		card.clickable = true
		card.selected = id == selected
		card.pressed.connect(select.bind(id), CONNECT_DEFERRED)
		grid.add_child(card)
	_list_scroll.set_deferred("scroll_vertical", scroll_position)

	var details_scroll := ScrollContainer.new()
	details_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(details_scroll)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 12)
	details_scroll.add_child(details)
	_fill_details(details, selected)


func select(id: StringName) -> void:
	selected = id
	refresh()


func _fill_details(box: VBoxContainer, id: StringName) -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var balance := catalog.balance
	var troop: TroopData = catalog.troops[id]
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	var built := StageFlow.owned_troop(save, id, catalog)
	var stats := built.base_stats
	var level_cap := Upgrades.level_cap(owned, balance)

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
	var progress := HBoxContainer.new()
	progress.add_theme_constant_override("separation", 3)
	header.add_child(progress)
	GameIcon.add_stars(progress, owned.stars, balance.max_stars, 22)
	var spacer := Control.new()
	spacer.custom_minimum_size.x = 12
	progress.add_child(spacer)
	progress.add_child(label("Lv %d / %d" % [owned.level, level_cap], 18))
	box.add_child(panel(header, Palette.rarity(troop.rarity)))
	box.add_child(_star_progress(owned, balance))

	box.add_child(panel(stat_grid(stats)))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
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
	var star_cost := Upgrades.star_cost(owned, balance)
	var star_text := "Max stars"
	if not star_cost.is_empty():
		star_text = "Star up (%d dupes + %d shards)" % [star_cost.dupes, star_cost.shards]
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
					_do.bind(Upgrades.skill_up.bind(save, id, i, balance)),
					not Upgrades.can_skill_up(save, id, i, balance)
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
	box.add_child(panel(gear_box))


## An "i" button that drops the skill's description down inside `holder`.
## Open skills stay open across refreshes (`_open_info`).
func _info_toggle(holder: VBoxContainer, id: StringName, skill: SkillData) -> Button:
	var key := "%s/%s" % [id, skill.id]
	var description := label(SkillText.describe(skill), 16, Palette.MUTED)
	description.name = "SkillInfo"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD
	description.visible = _open_info.has(key)
	holder.add_child(description)
	var toggle := Button.new()
	toggle.text = "i"
	toggle.toggle_mode = true
	toggle.button_pressed = description.visible
	toggle.tooltip_text = "Show what this skill does"
	toggle.custom_minimum_size = Vector2(36, 0)
	toggle.size_flags_vertical = SIZE_SHRINK_CENTER
	toggle.toggled.connect(
		func(on: bool) -> void:
			description.visible = on
			if on:
				_open_info[key] = true
			else:
				_open_info.erase(key)
	)
	return toggle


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
	var catalog := GameState.catalog
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(GameIcon.make(SLOT_ICONS[slot], 20))
	var slot_label := label(String(slot).capitalize(), 17)
	slot_label.custom_minimum_size.x = 76
	row.add_child(slot_label)
	var picker := OptionButton.new()
	picker.size_flags_horizontal = SIZE_EXPAND_FILL
	picker.clip_text = true
	picker.fit_to_longest_item = false
	picker.add_item("(none)")
	picker.set_item_metadata(0, 0)
	var uids: Array = save.gear.keys()
	uids.sort()
	for uid: int in uids:
		var piece: GearData = catalog.gear[save.gear[uid]]
		if piece.slot != slot:
			continue
		var wearer := save.gear_owner(uid)
		var suffix := ""
		if wearer and wearer != id:
			suffix = "  (on %s)" % catalog.troops[wearer].display_name
		picker.add_item(
			"%s  T%d  %s%s" % [piece.display_name, piece.tier, gear_stats(piece), suffix]
		)
		picker.set_item_metadata(picker.item_count - 1, uid)
		if save.troops[id].gear.get(slot, 0) == uid:
			picker.select(picker.item_count - 1)
	picker.item_selected.connect(
		func(index: int) -> void: set_gear(id, slot, picker.get_item_metadata(index))
	)
	row.add_child(picker)
	return row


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
		"Spend %d duplicates and %d universal shards to star up %s?"
		% [cost.dupes, cost.shards, GameState.catalog.troops[id].display_name]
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
