extends Screen
## Volume, default battle speed, reduce effects, reset, credits, and a debug-only cheat panel.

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
	audio.add_child(SettingRows.volumes(set_volume))

	var battle := _section(column, "Battle")
	battle.add_child(SettingRows.speed(SettingRows.save_speed))
	battle.add_child(SettingRows.reduce_effects(SettingRows.save_reduce_effects))

	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 14)
	column.add_child(pair)
	var credits := _section(pair, "Credits")
	var show_credits := button("Music, sound and art", _credits.popup_centered)
	show_credits.size_flags_horizontal = SIZE_SHRINK_BEGIN
	credits.add_child(show_credits)
	var data := _section(pair, "Save data")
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
	var frame := panel(box)
	frame.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(frame)
	return box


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
