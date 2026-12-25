extends Screen
## Volume, default battle speed, reduce effects, reset, credits, and a debug-only cheat panel.

const PLATE_WIDTH := 556.0

var _confirm: ConfirmationDialog
var _credits: CreditsDialog
var _setting_volume := false


func _title() -> String:
	return "Settings"


func _ready() -> void:
	_confirm = ConfirmationDialog.new()
	_confirm.title = "Reset save"
	_confirm.dialog_text = "Delete all progress and start over?"
	_confirm.confirmed.connect(GameState.new_game)
	add_child(_confirm)
	_credits = CreditsDialog.new()
	add_child(_credits)
	super()
	var works := Clockwork.new()
	add_child(works)
	move_child(works, _backdrop.get_index() + 1)
	_backdrop.hide()


func refresh() -> void:
	if _setting_volume:
		return  # Keep keyboard focus on the slider during its own save notification.
	clear(content)
	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_child(center)
	var plate := MarginContainer.new()
	plate.name = "Plate"
	plate.custom_minimum_size.x = PLATE_WIDTH
	for side in ["left", "right"]:
		plate.add_theme_constant_override("margin_" + side, 38)
	for side in ["top", "bottom"]:
		plate.add_theme_constant_override("margin_" + side, 24)
	plate.draw.connect(_draw_plate.bind(plate))
	center.add_child(plate)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	plate.add_child(column)

	column.add_child(_title_line("Sound"))
	column.add_child(_dials())
	column.add_child(HSeparator.new())
	column.add_child(_title_line("Battle"))
	column.add_child(SettingRows.speed(SettingRows.save_speed))
	var calm := SettingRows.reduce_effects(SettingRows.save_reduce_effects)
	calm.size_flags_horizontal = SIZE_FILL
	column.add_child(calm)
	column.add_child(HSeparator.new())

	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 14)
	column.add_child(pair)
	pair.add_child(button("Music, sound and art", _credits.popup_centered))
	var reset := button("Reset save...", _confirm.popup_centered)
	reset.add_theme_color_override("font_color", Palette.BAD.lightened(0.2))
	pair.add_child(reset)
	for choice: Button in pair.get_children():
		choice.size_flags_horizontal = SIZE_EXPAND_FILL

	if OS.is_debug_build():
		column.add_child(HSeparator.new())
		column.add_child(label("Dev cheats (debug builds only)", 15, Palette.WARN))
		var cheats := HFlowContainer.new()
		cheats.add_theme_constant_override("h_separation", 8)
		cheats.add_theme_constant_override("v_separation", 8)
		column.add_child(cheats)
		cheats.add_child(button("+1000 Crystals", cheat.bind("crystals", 1000)))
		cheats.add_child(button("+10000 Gold", cheat.bind("gold", 10000)))
		cheats.add_child(button("+50 potions", cheat.bind("xp_potions", 50)))
		cheats.add_child(button("+10 shards", cheat.bind("universal_shards", 10)))
		cheats.add_child(button("Unlock all stages", unlock_all))
		cheats.get_child(-1).tooltip_text = "Skips first-clear rewards"
		for cheat_button: Button in cheats.get_children():
			cheat_button.add_theme_font_size_override("font_size", 15)


func _title_line(text: String) -> Label:
	var line := heading(text, 26)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return line


## The overall, music and effects volume as clock dials.
func _dials() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Dials"
	for i in PlayerSave.VOLUME_FIELDS.size():
		var field: String = PlayerSave.VOLUME_FIELDS[i]
		var spot := VBoxContainer.new()
		spot.size_flags_horizontal = SIZE_EXPAND_FILL
		spot.add_theme_constant_override("separation", 0)
		row.add_child(spot)
		var dial := VolumeDial.new(GameState.save.get(field))
		dial.accessibility_name = SettingRows.VOLUME_TITLES[i]
		dial.value_changed.connect(set_volume.bind(field))
		spot.add_child(dial)
		var title := heading(SettingRows.VOLUME_TITLES[i], 20)
		var percent := label("", 17)
		for line: Label in [title, percent]:
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			spot.add_child(line)
		var show_percent := func(value: float) -> void: percent.text = "%d%%" % roundi(value * 100)
		show_percent.call(dial.value)
		dial.value_changed.connect(show_percent)
	return row


func _draw_plate(plate: Control) -> void:
	var area := Rect2(Vector2.ZERO, plate.size)
	plate.draw_rect(Rect2(area.position + Vector2(0, 8), area.size).grow(3), Color(0, 0, 0, 0.45))
	plate.draw_rect(area, Palette.PANEL)
	Engraving.border(plate, area)


func set_volume(value: float, field: String) -> void:
	_setting_volume = true
	SettingRows.save_volume(value, field)
	_setting_volume = false


func cheat(property: String, amount: int) -> void:
	GameState.save.set(property, GameState.save.get(property) + amount)
	GameState.commit()


## Marks every stage but the last as cleared, so all of them can be fought.
func unlock_all() -> void:
	var stages := GameState.catalog.stages
	for i in stages.size() - 1:
		GameState.save.cleared[stages[i].id] = true
	GameState.commit()
