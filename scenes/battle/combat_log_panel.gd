class_name CombatLogPanel
extends PanelContainer
## The battle screen's combat log: one line per logged BattleEvent, newest at the bottom.

var _text: RichTextLabel
var _search: LineEdit
var _no_matches: Label
var _sim: BattleSim
var _events: Array[BattleEvent] = []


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
	_search = LineEdit.new()
	_search.name = "LogSearch"
	_search.placeholder_text = "Search combat log"
	_search.clear_button_enabled = true
	_search.text_changed.connect(_filter)
	box.add_child(_search)
	_no_matches = Screen.label("No matching events.", 15, Palette.MUTED)
	_no_matches.hide()
	box.add_child(_no_matches)
	_text = RichTextLabel.new()
	_text.name = "LogText"
	_text.size_flags_vertical = SIZE_EXPAND_FILL
	_text.scroll_following = true
	_text.selection_enabled = true
	_text.add_theme_font_size_override("normal_font_size", 15)
	box.add_child(_text)


func clear() -> void:
	_events.clear()
	_sim = null
	_search.text = ""
	_no_matches.hide()
	_text.clear()


func add(sim: BattleSim, event: BattleEvent) -> void:
	var text := BattleLog.line(sim, event)
	if text.is_empty():
		return
	_sim = sim
	_events.append(event)
	_append(text, event.type, _search.text.strip_edges())


func _filter(value: String) -> void:
	var query := value.strip_edges()
	_text.clear()
	_no_matches.visible = not query.is_empty()
	for event in _events:
		_append(BattleLog.line(_sim, event), event.type, query)


func _append(text: String, type: BattleEvent.Type, query: String) -> void:
	if not query.is_empty() and not text.containsn(query):
		return
	_no_matches.hide()
	if type == BattleEvent.Type.ROUND_START:
		_text.push_color(Palette.GOLD)
		_text.add_text(text)
		_text.pop()
	else:
		_text.add_text(text)
	_text.newline()


func text() -> String:
	return _text.get_parsed_text()
