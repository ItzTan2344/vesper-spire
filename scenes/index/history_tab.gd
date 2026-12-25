class_name IndexHistoryTab
extends RefCounted
## Builds the Index screen's Battle History tab for rewatching recent fights.

const BATTLE := "res://scenes/battle/battle.tscn"
const INDEX := "res://scenes/index/index.tscn"
const HISTORY_TAB := 6
const PORTRAIT_SIZE := 36


static func build(parent: Control) -> void:
	var history := GameState.save.battle_history
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	parent.add_child(header)
	var title := Parchment.heading("Recent battles")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(
		Screen.label(
			"%d / %d saved" % [history.size(), BattleHistory.MAX_ENTRIES], 15, Palette.MUTED
		)
	)
	if history.is_empty():
		# On the left page only, so no line runs into the fold.
		var pages := HBoxContainer.new()
		pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pages.add_theme_constant_override("separation", 56)
		parent.add_child(pages)
		var center := CenterContainer.new()
		center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pages.add_child(center)
		var blank := Control.new()
		blank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pages.add_child(blank)
		var empty_text := (
			"No battles recorded yet.\n"
			+ "Fight any stage, Spire floor, Rival Duel, or Colossus Trial to save replays here."
		)
		var note := Screen.label(empty_text, 17, Palette.MUTED)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size.x = 420
		center.add_child(note)
		return

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	# One column per page, so no battle runs across the fold.
	var list := GridContainer.new()
	list.columns = 2
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("h_separation", 56)
	list.add_theme_constant_override("v_separation", 10)
	scroll.add_child(list)
	# Newest first.
	for i in range(history.size() - 1, -1, -1):
		list.add_child(_row(history[i], i))


static func _row(entry: Dictionary, idx: int) -> PanelContainer:
	var mode := String(entry.get("mode", "stage"))
	var won := bool(entry.get("won", false))
	var accent := Palette.GOLD if (won or mode == "trial") else Palette.BAD
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var card := Screen.panel(box, accent)
	card.name = "HistoryRow%d" % idx
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	box.add_child(top)
	var title := Screen.label(String(entry.get("title", "Battle")), 18, Palette.TEXT)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(Screen.label("Round %d" % int(entry.get("rounds", 0)), 14, Palette.MUTED))
	top.add_child(_badge(BattleHistory.mode_label(mode), Palette.OMEN))
	var outcome_text := (
		"%s DMG" % Screen._format_amount(int(entry.get("score", 0)))
		if mode == "trial"
		else ("WIN" if won else "LOSS")
	)
	var outcome_color := Palette.GOLD if mode == "trial" else (Palette.GOOD if won else Palette.BAD)
	top.add_child(_badge(outcome_text, outcome_color))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var teams := HBoxContainer.new()
	teams.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	teams.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	teams.add_theme_constant_override("separation", 10)
	row.add_child(teams)
	teams.add_child(_team_strip(entry.get("allies", []), BattleScreen.ALLY_GLOW))
	teams.add_child(Screen.label("vs", 14, Palette.MUTED))
	teams.add_child(_team_strip(entry.get("enemies", []), BattleScreen.ENEMY_GLOW))

	var watch := Screen.accent_button("Watch", _watch.bind(entry))
	watch.name = "Watch_%d" % idx
	watch.custom_minimum_size = Vector2(104, 42)
	watch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(watch)
	return card


## Light words on a block of ink.
static func _badge(text: String, color: Color) -> Label:
	var style := Palette.panel_style(Parchment.tone(color), Color.TRANSPARENT, 5)
	style.shadow_size = 0
	style.set_content_margin_all(3)
	style.content_margin_left = 7
	style.content_margin_right = 7
	var pill := Screen.label(text, 13, Parchment.PAGE)
	pill.add_theme_stylebox_override("normal", style)
	return pill


static func _team_strip(slots: Array, border: Color) -> HBoxContainer:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 4)
	for slot: Variant in slots:
		if slot == null or not slot is Dictionary:
			continue
		var troop: TroopData = GameState.catalog.troops.get(StringName(String(slot.get("id", ""))))
		if troop == null:
			continue
		var frame := PanelContainer.new()
		frame.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
		frame.tooltip_text = troop.display_name
		var style := Palette.panel_style(Palette.PANEL, border, 6)
		style.set_border_width_all(2)
		style.set_content_margin_all(1)
		style.shadow_size = 0
		frame.add_theme_stylebox_override("panel", style)
		frame.add_child(Screen.portrait(troop))
		strip.add_child(frame)
	return strip


static func _watch(entry: Dictionary) -> void:
	GameState.pending_replay = entry
	GameState.replay_return_screen = INDEX
	GameState.pending_index_tab = HISTORY_TAB
	GameState.change_screen(BATTLE)
