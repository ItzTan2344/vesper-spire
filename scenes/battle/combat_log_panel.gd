class_name CombatLogPanel
extends PanelContainer
## The battle screen's combat log: one line per logged BattleEvent, newest at the bottom.
## Each line opens with a marker in its subject's side color (blue = yours, red = foe), and
## the text is tinted by what happened: crits gold, heals green, statuses violet, KOs red.

const ALLY := Color("4fa8ff")
const FOE := Color("ff5a5a")
const MARKER := "▍ "

var _text: RichTextLabel
var _search: LineEdit
var _rounds: OptionButton
var _no_matches: Label
var _sim: BattleSim
var _events: Array[BattleEvent] = []
var _results_overlay: Control
var _result_panel: Control


## Creates, anchors, and attaches a CombatLogPanel to `parent`, keeping `result_panel` shifted
## clear of the drawer whenever both are visible.
static func attach(
	parent: Node, z: int, results_overlay: Control, result_panel: Control
) -> CombatLogPanel:
	var panel := CombatLogPanel.new()
	panel.z_index = z
	panel.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	panel.offset_left = -400
	panel.offset_right = -16
	panel.offset_top = 70
	panel.offset_bottom = -16
	panel._results_overlay = results_overlay
	panel._result_panel = result_panel
	panel.hide()
	panel.visibility_changed.connect(panel.sync_results_position)
	parent.add_child(panel)
	return panel


func sync_results_position() -> void:
	if not is_instance_valid(_results_overlay) or not _results_overlay.visible:
		return
	var shift := -180.0 if visible else 0.0
	_result_panel.position.x = (_results_overlay.size.x - _result_panel.size.x) / 2.0 + shift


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
	var filters := HBoxContainer.new()
	box.add_child(filters)
	_search = LineEdit.new()
	_search.name = "LogSearch"
	_search.placeholder_text = "Search combat log"
	_search.clear_button_enabled = true
	_search.size_flags_horizontal = SIZE_EXPAND_FILL
	_search.text_changed.connect(_filter.unbind(1))
	filters.add_child(_search)
	_rounds = OptionButton.new()
	_rounds.name = "LogRound"
	_rounds.tooltip_text = "Show events from one round"
	_rounds.item_selected.connect(_filter.unbind(1))
	filters.add_child(_rounds)
	_no_matches = Screen.label("No matching events.", 15, Palette.MUTED)
	box.add_child(_no_matches)
	_text = RichTextLabel.new()
	_text.name = "LogText"
	_text.size_flags_vertical = SIZE_EXPAND_FILL
	_text.selection_enabled = true
	_text.add_theme_font_size_override("normal_font_size", 15)
	box.add_child(_text)
	clear()


func clear() -> void:
	_events.clear()
	_sim = null
	_search.text = ""
	_rounds.clear()
	_rounds.add_item("All rounds", 0)
	_rounds.select(0)
	_no_matches.hide()
	_text.scroll_following = true
	_text.clear()


func add(sim: BattleSim, event: BattleEvent) -> void:
	var line_text := BattleLog.line(sim, event)
	if line_text.is_empty():
		return
	_sim = sim
	_events.append(event)
	var round_id := event.round_num + 1
	if _rounds.get_item_index(round_id) == -1:
		var caption := "Round %d" % event.round_num if event.round_num else "Setup"
		_rounds.add_item(caption, round_id)
	_append(line_text, event, _search.text.strip_edges())


func _filter() -> void:
	var query := _search.text.strip_edges()
	_text.clear()
	_text.scroll_following = _rounds.selected == 0
	_no_matches.visible = not query.is_empty() or _rounds.selected > 0
	for event in _events:
		_append(BattleLog.line(_sim, event), event, query)
	if _rounds.selected > 0:
		_text.scroll_to_line(0)


func _append(line_text: String, event: BattleEvent, query: String) -> void:
	if _rounds.selected > 0 and _rounds.get_selected_id() != event.round_num + 1:
		return
	if not query.is_empty() and not line_text.containsn(query):
		return
	_no_matches.hide()
	var side := side_color(_sim, event)
	if side.a > 0.0:
		_text.push_color(side)
		_text.add_text(MARKER)
		_text.pop()
	var bold := (
		event.type
		in [
			BattleEvent.Type.DEATH,
			BattleEvent.Type.BATTLE_END,
			BattleEvent.Type.DOMAIN_DEPLOYED,
			BattleEvent.Type.ORDER_GIVEN,
		]
	)
	bold = bold or (event.type == BattleEvent.Type.SKILL_USED and not event.basic)
	if bold:
		_text.push_font(Palette.HEAVY_FONT)
	_text.push_color(text_color(event))
	_text.add_text(line_text)
	_text.pop()
	if bold:
		_text.pop()
	_text.newline()


## Blue for a line about the player's unit, red for a foe's, clear for round and end lines.
static func side_color(sim: BattleSim, event: BattleEvent) -> Color:
	var id := BattleLog.subject(event)
	if id < 0 or not sim:
		return Color.TRANSPARENT
	return ALLY if sim.units[id].side == BattleSim.ATTACKER else FOE


static func text_color(event: BattleEvent) -> Color:
	match event.type:
		BattleEvent.Type.ROUND_START, BattleEvent.Type.ORDER_GIVEN:
			return Palette.GOLD
		BattleEvent.Type.BATTLE_END:
			return Palette.GOLD if event.winner == BattleSim.ATTACKER else Palette.BAD
		BattleEvent.Type.DEATH:
			return Palette.BAD
		BattleEvent.Type.HEAL:
			return Palette.GOOD
		BattleEvent.Type.STATUS_APPLIED, BattleEvent.Type.STATUS_RESISTED:
			return Palette.OMEN
		BattleEvent.Type.DOMAIN_DEPLOYED:
			return Palette.DOMAIN
		BattleEvent.Type.DOMAIN_EXPIRED:
			return Palette.MUTED
		BattleEvent.Type.DAMAGE:
			if event.status == EffectData.Status.BURN:
				return Palette.WARN
			if event.crit:
				return Palette.GOLD
		BattleEvent.Type.SKILL_USED:
			if not event.basic:
				return Palette.TEXT
		BattleEvent.Type.TURN_SKIPPED, BattleEvent.Type.DODGE:
			return Palette.MUTED
	return Color(Palette.TEXT, 0.78)


func text() -> String:
	return _text.get_parsed_text()
