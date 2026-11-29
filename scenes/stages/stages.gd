extends Screen
## The chapter: fight a stage on the battle screen, or Repeat cleared stages instantly.

const BATTLE := "res://scenes/battle/battle.tscn"
const REPEAT_COUNTS: Array[int] = [5, 10]

var _list: VBoxContainer
var _repeat_label: Label
var _stop_button: Button
var _results: AcceptDialog
var _repeating := false
var _stop_requested := false


func _title() -> String:
	return "Stages"


func _ready() -> void:
	_results = AcceptDialog.new()
	_results.title = "Repeat results"
	_results.ok_button_text = "Collect"
	_results.min_size = Vector2i(560, 0)
	add_child(_results)
	super()


func _backdrop_glow() -> Color:
	return Color("3a4c8c")


func refresh() -> void:
	if not _list:
		_build_layout()
	clear(_list)
	var save := GameState.save
	var catalog := GameState.catalog
	var can_fight := StageFlow.has_team(save) and not _repeating
	if not StageFlow.has_team(save):
		_list.add_child(label("Set up a team first (Hub → Team).", 18, Palette.WARN))
	var next_found := false
	for i in catalog.stages.size():
		var stage := catalog.stages[i]
		for chapter in catalog.chapters:
			if chapter.stages[0] == stage:
				_list.add_child(heading(chapter.display_name, 26, Palette.GOLD))
		var unlocked := StageFlow.is_unlocked(save, catalog.stages, i)
		var cleared := save.cleared.has(stage.id)
		var is_next := unlocked and not cleared and not next_found
		next_found = next_found or is_next
		var chance := -1.0
		# Only the next stage: an estimate costs ~70 ms, and it is the fight-or-upgrade question.
		if is_next and StageFlow.has_team(save):
			chance = StageFlow.win_chance(save, stage, catalog)
		_list.add_child(_stage_row(stage, unlocked, cleared, is_next, can_fight, chance))


## `chance` is the team's estimated win chance, or -1 when there is none to show.
func _stage_row(
	stage: StageData, unlocked: bool, cleared: bool, is_next: bool, can_fight: bool, chance := -1.0
) -> PanelContainer:
	var accent := Palette.BAD if stage.is_boss else Palette.GOLD
	var bg := Color(Palette.PANEL_HI, 0.95) if is_next else Color(Palette.PANEL, 0.9)
	var style := Palette.panel_style(bg, Palette.LINE, 12)
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	if is_next:
		style.border_color = accent
		style.set_border_width_all(2)
	elif stage.is_boss:
		style.border_color = Color(Palette.BAD, 0.5)
	var row_panel := PanelContainer.new()
	row_panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row_panel.add_child(row)

	var parts := stage.display_name.split(" ", false, 1)
	var medal := PanelContainer.new()
	medal.custom_minimum_size = Vector2(64, 52)
	var medal_style := Palette.panel_style(Color(accent, 0.16), Color(accent, 0.8), 26)
	medal_style.shadow_size = 0
	medal.add_theme_stylebox_override("panel", medal_style)
	var number := heading(parts[0], 22, accent)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	medal.add_child(number)
	row.add_child(medal)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(info)
	var title := heading(parts[1] if parts.size() > 1 else stage.display_name, 24, Palette.TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)
	var sub := HFlowContainer.new()
	sub.add_theme_constant_override("h_separation", 6)
	info.add_child(sub)
	var level := label("Lv %d" % stage.level, 15, Palette.MUTED)
	level.size_flags_vertical = SIZE_SHRINK_CENTER
	sub.add_child(level)
	if chance >= 0.0:
		var band := StageFlow.win_band(chance)
		var color: Color = (
			Palette.GOOD if band == &"likely" else Palette.WARN if band == &"even" else Palette.BAD
		)
		var odds := chip_panel(&"atk", "Win ~%d%%" % (roundi(chance * 20.0) * 5), 15, color)
		odds.tooltip_text = (
			"Your current team won %d of %d simulated fights here. Real fights vary."
			% [roundi(chance * StageFlow.WIN_CHANCE_FIGHTS), StageFlow.WIN_CHANCE_FIGHTS]
		)
		odds.size_flags_vertical = SIZE_SHRINK_CENTER
		sub.add_child(odds)
	for enemy: TroopData in stage.enemies:
		if enemy:
			var icon := GameIcon.make(enemy.element, 15)
			icon.tooltip_text = enemy.display_name
			icon.mouse_filter = MOUSE_FILTER_PASS
			icon.size_flags_vertical = SIZE_SHRINK_CENTER
			sub.add_child(icon)
	for affix: AffixData in stage.affixes:
		if affix:
			var elite := chip_panel(&"atk", affix.display_name, 15, Palette.ELITE)
			elite.tooltip_text = SkillText.affix(affix)
			elite.size_flags_vertical = SIZE_SHRINK_CENTER
			sub.add_child(elite)
	if stage.omen:
		var omen := chip_panel(&"star", stage.omen.display_name, 15, Palette.OMEN)
		omen.tooltip_text = SkillText.omen(stage.omen)
		omen.size_flags_vertical = SIZE_SHRINK_CENTER
		sub.add_child(omen)
	if stage.is_boss:
		var boss := chip_panel(
			&"skull", "BOSS  %s" % stage.boss_troop.display_name, 15, Palette.BAD
		)
		boss.size_flags_vertical = SIZE_SHRINK_CENTER
		sub.add_child(boss)
	if cleared:
		row.add_child(_state_icon(&"check", Palette.GOOD))
	elif not unlocked:
		row.add_child(_state_icon(&"lock", Palette.MUTED))

	var fight_button := button("Fight", fight.bind(stage), not (unlocked and can_fight))
	if is_next:
		fight_button.theme_type_variation = &"AccentButton"
	fight_button.custom_minimum_size = Vector2(96, 44)
	fight_button.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(fight_button)
	for count in REPEAT_COUNTS:
		var repeat_button := button(
			"Repeat ×%d" % count, repeat.bind(stage, count), not (cleared and can_fight)
		)
		repeat_button.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(repeat_button)
	if not unlocked:
		row_panel.modulate = Color(1, 1, 1, 0.55)
	return row_panel


func _state_icon(kind: StringName, color: Color) -> GameIcon:
	var icon := GameIcon.make(kind, 24, color)
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	return icon


func _build_layout() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	content.add_child(bottom)
	_repeat_label = label(
		"Cleared stages can be repeated instantly for rewards.", 16, Palette.MUTED
	)
	_repeat_label.size_flags_horizontal = SIZE_EXPAND_FILL
	_repeat_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	bottom.add_child(_repeat_label)
	_stop_button = button("Stop", stop)
	_stop_button.hide()
	bottom.add_child(_stop_button)


func fight(stage: StageData) -> void:
	GameState.pending_stage = stage
	GameState.change_screen(BATTLE)


func stop() -> void:
	_stop_requested = true


## Runs up to `count` battles with no playback, then shows the rewards. Stops on a loss.
func repeat(stage: StageData, count: int) -> void:
	if _repeating:
		return
	_repeating = true
	_stop_requested = false
	_stop_button.show()
	refresh()
	var totals := StageReward.new()
	var wins := 0
	var lost := false
	while wins < count:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if _stop_requested:
			break
		var save := GameState.save
		var won := StageFlow.simulate(save, stage, GameState.catalog, GameState.rng.randi())
		var gained := StageFlow.resolve(save, stage, won, GameState.catalog, GameState.rng)
		if not won:
			lost = true
			break
		wins += 1
		totals.add(gained)
		_repeat_label.text = "%s: %d wins..." % [stage.display_name, wins]
		_repeat_label.add_theme_color_override("font_color", Palette.TEXT)
		GameState.commit()
	_repeating = false
	_stop_button.hide()
	_repeat_label.text = "%s: %d wins." % [stage.display_name, wins]
	_show_results(stage, totals, wins, lost)
	refresh()


## The reward screen: one chip per reward, plus a note when a loss ended the run early.
func _show_results(stage: StageData, totals: StageReward, wins: int, lost: bool) -> void:
	clear(_results)
	var box := VBoxContainer.new()
	box.name = "ResultsBox"
	box.add_theme_constant_override("separation", 12)
	_results.add_child(box)
	var head := heading("%s: %d win%s" % [stage.display_name, wins, "" if wins == 1 else "s"], 28)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	if lost:
		var note := label("Stopped by a loss.", 17, Palette.WARN)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(note)
	var chips := HFlowContainer.new()
	chips.alignment = FlowContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("h_separation", 10)
	chips.add_theme_constant_override("v_separation", 10)
	box.add_child(chips)
	var rows := StageReward.CURRENCIES.map(
		func(key: StringName) -> Array: return [key, totals.get(key), CURRENCY_NAMES[key]]
	)
	rows.append([&"star", totals.troop_shards, "Boss shards"])
	rows.append([&"def", totals.gear.size(), "Gear"])
	for row: Array in rows:
		if row[1]:
			chips.add_child(chip_panel(row[0], "+%d %s" % [row[1], row[2]], 20))
	if chips.get_child_count() == 0:
		box.add_child(label("No rewards.", 18, Palette.MUTED))
	_results.popup_centered()
