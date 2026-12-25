class_name SettingRows
extends RefCounted
## The play settings as ready-made rows, shared by the Settings screen and the battle menu.
## `on_changed` gets the new value and saves it.

## In the order of `PlayerSave.VOLUME_FIELDS`.
const VOLUME_TITLES := ["Volume", "Music", "Effects"]


## The overall, music and effects volume rows. `on_changed` also gets the save field's name.
static func volumes(on_changed: Callable) -> VBoxContainer:
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	for i in VOLUME_TITLES.size():
		var field: String = PlayerSave.VOLUME_FIELDS[i]
		rows.add_child(_volume(VOLUME_TITLES[i], GameState.save.get(field), on_changed.bind(field)))
	return rows


static func _volume(title: String, value: float, on_changed: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(_row_label(title))
	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(on_changed)
	row.add_child(slider)
	var percent := Screen.label("%d%%" % roundi(slider.value * 100), 18, Palette.GOLD)
	percent.custom_minimum_size.x = 52
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(
		func(changed: float) -> void: percent.text = "%d%%" % roundi(changed * 100)
	)
	row.add_child(percent)
	return row


static func speed(on_changed: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_row_label("Default speed"))
	var group := ButtonGroup.new()
	for value: float in PlayerSave.BATTLE_SPEEDS:
		var option := Screen.button("%dx" % value, on_changed.bind(value))
		option.toggle_mode = true
		option.button_group = group
		option.custom_minimum_size.x = 64
		option.set_pressed_no_signal(is_equal_approx(GameState.save.battle_speed, value))
		row.add_child(option)
	return row


static func reduce_effects(on_changed: Callable) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = "Reduce effects (no screen shake or hit-stop)"
	toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	toggle.set_pressed_no_signal(GameState.save.reduce_effects)
	toggle.toggled.connect(on_changed)
	return toggle


static func save_volume(value: float, field: String) -> void:
	GameState.save.set(field, value)
	GameState.apply_volume()
	GameState.commit()


static func save_speed(value: float) -> void:
	GameState.save.battle_speed = value
	GameState.commit()


static func save_reduce_effects(value: bool) -> void:
	GameState.save.reduce_effects = value
	GameState.commit()


static func _row_label(text: String) -> Label:
	var result := Screen.label(text, 18)
	result.custom_minimum_size.x = 150
	return result
