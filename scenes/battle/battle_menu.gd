class_name BattleMenu
extends Control
## The in-battle menu: resume, play settings and leaving the fight. BattleScreen holds
## playback for as long as it is visible.

signal effects_toggled

var leave_button: Button
var _screen: BattleScreen
var _results: Control
var _log_panel: CombatLogPanel
var _inspector: UnitInspector
var _leave_hint: Label
var _resume: Button
var _settings: VBoxContainer


static func attach(
	screen: BattleScreen,
	z: int,
	results: Control,
	log_panel: CombatLogPanel,
	inspector: UnitInspector
) -> BattleMenu:
	var menu := BattleMenu.new()
	menu.z_index = z
	menu._screen = screen
	menu._results = results
	menu._log_panel = log_panel
	menu._inspector = inspector
	menu.leave_button.pressed.connect(screen.retreat)
	screen.add_child(menu)
	return menu


func _init() -> void:
	name = "BattleMenu"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.66)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = 520
	var style := Palette.panel_style(Color(Palette.PANEL, 0.97), Palette.LINE, 16, Palette.GOLD)
	style.set_content_margin_all(24)
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)
	var title := Screen.heading("Battle Paused", 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_resume = Screen.accent_button("Resume", hide)
	column.add_child(_resume)
	column.add_child(Screen.divider())
	_settings = VBoxContainer.new()
	_settings.add_theme_constant_override("separation", 12)
	column.add_child(_settings)
	column.add_child(Screen.divider())
	leave_button = Button.new()
	leave_button.add_theme_color_override("font_color", Palette.BAD.lightened(0.3))
	column.add_child(leave_button)
	_leave_hint = Screen.label("", 15, Palette.MUTED)
	_leave_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_leave_hint)
	set_leave("Retreat", "Counts as a loss.")


## Esc closes whatever is open on top of the battle, or opens the menu.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or _results.visible:
		return
	get_viewport().set_input_as_handled()
	if visible:
		hide()
	elif _log_panel.visible:
		_log_panel.hide()
	elif _inspector.visible:
		_inspector.dismiss()
	else:
		open()


func set_leave(text: String, hint: String) -> void:
	leave_button.text = text
	_leave_hint.text = hint


func open() -> void:
	# Rebuilt each time, so the rows show the saved values.
	Screen.clear(_settings)
	_settings.add_child(SettingRows.volumes(SettingRows.save_volume))
	_settings.add_child(SettingRows.speed(_pick_speed))
	_settings.add_child(SettingRows.reduce_effects(_toggle_effects))
	show()
	_resume.grab_focus()


func _pick_speed(value: float) -> void:
	SettingRows.save_speed(value)
	_screen.set_speed(value)


func _toggle_effects(value: bool) -> void:
	SettingRows.save_reduce_effects(value)
	effects_toggled.emit()
