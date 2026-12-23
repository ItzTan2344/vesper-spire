class_name TroopComparison
extends AcceptDialog
## Two owned troops' stats side by side, with their current levels and gear.

var _body := MarginContainer.new()


func _init() -> void:
	name = "TroopComparison"
	title = "Troop comparison"
	ok_button_text = "Close"
	min_size = Vector2i(700, 0)
	add_child(_body)


## Opens with `id` on the left and a picker for the troop on the right.
func compare(id: StringName) -> void:
	var catalog := GameState.catalog
	var candidates := GameState.save.troops.keys()
	candidates.erase(id)
	if candidates.is_empty():
		return
	candidates.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			return catalog.troops[a].display_name < catalog.troops[b].display_name
	)
	Screen.clear(_body)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_body.add_child(box)
	var picker_row := HBoxContainer.new()
	picker_row.add_child(Screen.label("Compare with", 17, Palette.MUTED))
	var picker := OptionButton.new()
	picker.name = "CompareWith"
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for candidate_id: StringName in candidates:
		picker.add_item(catalog.troops[candidate_id].display_name)
		picker.set_item_metadata(picker.item_count - 1, candidate_id)
	picker_row.add_child(picker)
	box.add_child(picker_row)
	box.add_child(
		Screen.label("Current gear and levels · before battle bonuses", 16, Palette.MUTED)
	)
	var table := GridContainer.new()
	table.columns = 3
	table.add_theme_constant_override("h_separation", 22)
	table.add_theme_constant_override("v_separation", 6)
	box.add_child(Screen.panel(table))
	picker.item_selected.connect(
		func(index: int) -> void: _fill_comparison(table, id, picker.get_item_metadata(index))
	)
	_fill_comparison(table, id, candidates[0])
	popup_centered()


func _fill_comparison(table: GridContainer, left_id: StringName, right_id: StringName) -> void:
	Screen.clear(table)
	var save := GameState.save
	var catalog := GameState.catalog
	var left := StageFlow.owned_troop(save, left_id, catalog)
	var right := StageFlow.owned_troop(save, right_id, catalog)
	table.add_child(Screen.label("Stat", 17, Palette.MUTED))
	for troop: TroopData in [left, right]:
		var header := VBoxContainer.new()
		header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var level: int = save.troops[troop.id].level
		header.add_child(Screen.heading(troop.display_name, 20, Palette.rarity(troop.rarity)))
		var context := (
			"Lv %d · %s · %s" % [level, troop.element.capitalize(), troop.role.capitalize()]
		)
		header.add_child(Screen.label(context, 16, Palette.MUTED))
		table.add_child(header)
	var left_stats := Screen.stat_values(left.base_stats)
	var right_stats := Screen.stat_values(right.base_stats)
	for i in Screen.STAT_ROWS.size():
		var color := Palette.GOLD if left_stats[i] != right_stats[i] else Palette.TEXT
		table.add_child(Screen.label(Screen.STAT_ROWS[i][1], 17, Palette.MUTED))
		table.add_child(Screen.label(left_stats[i], 17, color))
		table.add_child(Screen.label(right_stats[i], 17, color))
