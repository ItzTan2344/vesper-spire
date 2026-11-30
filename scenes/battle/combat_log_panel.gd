class_name CombatLogPanel
extends PanelContainer
## The battle screen's combat log: one line per logged BattleEvent, newest at the bottom.

var _text: RichTextLabel


func _init() -> void:
	name = "LogPanel"
	add_theme_stylebox_override(
		"panel", Palette.panel_style(Color(Palette.PANEL, 0.96), Palette.LINE, 12)
	)
	var box := VBoxContainer.new()
	add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Screen.heading("Combat Log", 20)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(Screen.button("Close", hide))
	_text = RichTextLabel.new()
	_text.name = "LogText"
	_text.size_flags_vertical = SIZE_EXPAND_FILL
	_text.scroll_following = true
	_text.selection_enabled = true
	_text.add_theme_font_size_override("normal_font_size", 15)
	box.add_child(_text)


func clear() -> void:
	_text.clear()


func add(sim: BattleSim, event: BattleEvent) -> void:
	var text := BattleLog.line(sim, event)
	if text.is_empty():
		return
	if event.type == BattleEvent.Type.ROUND_START:
		_text.push_color(Palette.GOLD)
		_text.add_text(text)
		_text.pop()
	else:
		_text.add_text(text)
	_text.newline()


func text() -> String:
	return _text.get_parsed_text()
