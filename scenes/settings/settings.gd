extends Screen
## Volume, default battle speed, reduce effects, reset, and a debug-only cheat panel.

var _confirm: ConfirmationDialog
var _setting_volume := false


func _title() -> String:
	return "Settings"


func _ready() -> void:
	_confirm = ConfirmationDialog.new()
	_confirm.title = "Reset save"
	_confirm.dialog_text = "Delete all progress and start over?"
	_confirm.confirmed.connect(GameState.new_game)
	add_child(_confirm)
	super()


func refresh() -> void:
	if _setting_volume:
		return  # Keep keyboard focus on the slider during its own save notification.
	clear(content)
	var save := GameState.save
	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 680
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)

	var audio := _section(column, "Sound")
	var volume_row := HBoxContainer.new()
	volume_row.add_theme_constant_override("separation", 14)
	audio.add_child(volume_row)
	volume_row.add_child(_row_label("Volume"))
	var slider := HSlider.new()
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = save.volume
	slider.size_flags_vertical = SIZE_SHRINK_CENTER
	slider.value_changed.connect(set_volume)
	volume_row.add_child(slider)
	var percent := label("%d%%" % roundi(save.volume * 100), 18, Palette.GOLD)
	percent.custom_minimum_size.x = 52
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(
		func(value: float) -> void: percent.text = "%d%%" % roundi(value * 100)
	)
	volume_row.add_child(percent)

	var battle := _section(column, "Battle")
	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 8)
	battle.add_child(speed_row)
	speed_row.add_child(_row_label("Default speed"))
	var speed_group := ButtonGroup.new()
	for speed: float in PlayerSave.BATTLE_SPEEDS:
		var speed_button := button("%dx" % speed, set_speed.bind(speed))
		speed_button.toggle_mode = true
		speed_button.button_group = speed_group
		speed_button.custom_minimum_size.x = 64
		speed_button.set_pressed_no_signal(is_equal_approx(save.battle_speed, speed))
		speed_row.add_child(speed_button)
	var reduce := CheckButton.new()
	reduce.text = "Reduce effects (no screen shake or hit-stop)"
	reduce.size_flags_horizontal = SIZE_SHRINK_BEGIN
	reduce.set_pressed_no_signal(save.reduce_effects)
	reduce.toggled.connect(set_reduce_effects)
	battle.add_child(reduce)

	var data := _section(column, "Save data")
	var reset := button("Reset save...", _confirm.popup_centered)
	reset.size_flags_horizontal = SIZE_SHRINK_BEGIN
	reset.add_theme_color_override("font_color", Palette.BAD.lightened(0.2))
	data.add_child(reset)

	if OS.is_debug_build():
		var cheats_box := _section(column, "Dev cheats (debug builds only)", Palette.WARN)
		var cheats := HFlowContainer.new()
		cheats.add_theme_constant_override("h_separation", 8)
		cheats.add_theme_constant_override("v_separation", 8)
		cheats_box.add_child(cheats)
		cheats.add_child(button("+1000 Crystals", cheat.bind("crystals", 1000)))
		cheats.add_child(button("+10000 Gold", cheat.bind("gold", 10000)))
		cheats.add_child(button("+50 potions", cheat.bind("xp_potions", 50)))
		cheats.add_child(button("+10 shards", cheat.bind("universal_shards", 10)))
		cheats.add_child(button("Unlock all stages (skips first-clear rewards)", unlock_all))


func _section(parent: Control, title: String, accent := Palette.GOLD) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.add_child(heading(title, 22, accent))
	parent.add_child(panel(box))
	return box


func _row_label(text: String) -> Label:
	var result := label(text, 18)
	result.custom_minimum_size.x = 150
	return result


func set_volume(value: float) -> void:
	GameState.save.volume = value
	GameState.apply_volume()
	_setting_volume = true
	GameState.commit()
	_setting_volume = false


func set_speed(value: float) -> void:
	GameState.save.battle_speed = value
	GameState.commit()


func set_reduce_effects(value: bool) -> void:
	GameState.save.reduce_effects = value
	GameState.commit()


func cheat(property: String, amount: int) -> void:
	GameState.save.set(property, GameState.save.get(property) + amount)
	GameState.commit()


## Marks every stage but the last as cleared, so all of them can be fought.
func unlock_all() -> void:
	var stages := GameState.catalog.stages
	for i in stages.size() - 1:
		GameState.save.cleared[stages[i].id] = true
	GameState.commit()
