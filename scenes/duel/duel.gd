extends Screen
## Rival duels: five rival teams a day, weakest first. Shows the rank, the attempts left and each
## rival's formation, odds and rewards. A fight spends an attempt.

const BATTLE := "res://scenes/battle/battle.tscn"
## Fewer simulated fights than a stage estimate, since every rival card is estimated on refresh.
const ODDS_FIGHTS := 8
const TABS := ["Daily Rivals", "Practice", "Draft"]

var tab := 0


func _ready() -> void:
	if GameState.pending_duel_tab >= 0 and GameState.pending_duel_tab < TABS.size():
		tab = GameState.pending_duel_tab
		GameState.pending_duel_tab = -1
	super()


func show_tab(index: int) -> void:
	tab = index
	refresh()


func _title() -> String:
	return "Rival Duels"


func _backdrop_glow() -> Color:
	return Palette.ELITE


func refresh() -> void:
	clear(content)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	content.add_child(tabs)
	var group := ButtonGroup.new()
	for i in TABS.size():
		var tab_btn := button(TABS[i], show_tab.bind(i))
		tab_btn.name = "%sTab" % TABS[i].replace(" ", "")
		tab_btn.toggle_mode = true
		tab_btn.button_group = group
		tab_btn.button_pressed = i == tab
		tab_btn.custom_minimum_size.y = 40
		tabs.add_child(tab_btn)
	if tab == 1:
		content.add_child(SkirmishPanel.new())
		return
	if tab == DraftPanel.TAB:
		content.add_child(DraftPanel.new())
		return
	var save := GameState.save
	var catalog := GameState.catalog
	var balance := catalog.balance
	if not Duel.is_unlocked(save, balance):
		content.add_child(_locked(save, balance))
		return
	content.add_child(_header(save, balance))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	content.add_child(list)
	for stage in Duel.rivals(save, catalog, save.duel_day):
		list.add_child(_rival_row(stage, save, catalog))


func fight(stage: StageData) -> void:
	var save := GameState.save
	if Duel.sync(save, Clock.today()):
		GameState.commit()  # midnight passed: today's rivals differ, so show them first
		return
	if not Duel.begin(save, stage.duel_slot, GameState.catalog.balance):
		return
	GameState.commit()
	GameState.pending_stage = stage
	GameState.change_screen(BATTLE)


func _locked(save: PlayerSave, balance: BalanceData) -> Control:
	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.name = "Sealed"
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	box.add_child(heading("Rival Duels are closed", 34))
	var text := label(
		(
			"Clear %d campaign stages to meet the rivals (%d so far)."
			% [balance.duel_unlock_cleared, save.cleared.size()]
		),
		18,
		Palette.MUTED
	)
	box.add_child(text)
	return center


func _header(save: PlayerSave, balance: BalanceData) -> Control:
	var row := HBoxContainer.new()
	row.name = "Header"
	row.add_theme_constant_override("separation", 14)
	var rank := Duel.rank_index(save.duel_rating, balance)
	var rank_chip := chip_panel(&"star", Duel.RANKS[rank], 20, Palette.GOLD)
	rank_chip.name = "Rank"
	row.add_child(rank_chip)
	var bar := ProgressBar.new()
	bar.name = "RankProgress"
	bar.custom_minimum_size = Vector2(240, 14)
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = balance.duel_rating_per_rank
	var last := rank == Duel.RANKS.size() - 1
	bar.value = bar.max_value if last else save.duel_rating % balance.duel_rating_per_rank
	row.add_child(bar)
	row.add_child(label("Rating %d" % save.duel_rating, 16, Palette.MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(spacer)
	var left := Duel.attempts_left(save, balance)
	var attempts := chip_panel(&"atk", "Attempts %d / %d" % [left, balance.duel_attempts], 18)
	attempts.name = "Attempts"
	attempts.tooltip_text = (
		"Starting a duel spends an attempt, even if you leave it.\n"
		+ "New rivals and attempts arrive at local midnight."
	)
	row.add_child(attempts)
	var seconds := Clock.seconds_to_midnight()
	row.add_child(label("New rivals in %s" % Idle.format_duration(seconds), 14, Palette.MUTED))
	return row


func _rival_row(stage: StageData, save: PlayerSave, catalog: Catalog) -> Control:
	var balance := catalog.balance
	var beaten := Duel.is_beaten(save, stage.duel_slot)
	var row := HBoxContainer.new()
	row.name = "Rival%d" % stage.duel_slot
	row.add_theme_constant_override("separation", 14)

	var team := HBoxContainer.new()
	team.add_theme_constant_override("separation", 4)
	for enemy in StageFlow.enemy_team(stage, balance):
		var frame := PanelContainer.new()
		frame.custom_minimum_size = Vector2(44, 50)
		var style := Palette.panel_style(Palette.INK, Palette.rarity(enemy.rarity), 6)
		style.set_border_width_all(2)
		style.set_content_margin_all(2)
		frame.add_theme_stylebox_override("panel", style)
		frame.tooltip_text = (
			"%s (%s, %s)"
			% [enemy.display_name, String(enemy.element).capitalize(), family_name(enemy.family)]
		)
		frame.add_child(portrait(enemy))
		team.add_child(frame)
	row.add_child(team)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	var name_label := label(stage.display_name, 20, Palette.BAD if stage.is_boss else Palette.TEXT)
	name_label.add_theme_font_override("font", Palette.BOLD_FONT)
	info.add_child(name_label)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_child(chip_panel(&"atk", "Lv %d" % stage.level, 14))
	if StageFlow.has_team(save) and not beaten:
		var chance := StageFlow.win_chance(save, stage, catalog, ODDS_FIGHTS)
		chips.add_child(odds_chip(chance, ODDS_FIGHTS, 14))
	info.add_child(chips)
	row.add_child(info)

	var rewards := HBoxContainer.new()
	rewards.add_theme_constant_override("separation", 6)
	rewards.add_child(chip_panel(&"gold", "+%d" % stage.gold, 15))
	rewards.add_child(chip_panel(&"crystals", "+%d" % stage.crystals, 15))
	rewards.add_child(
		chip_panel(&"star", "+%d" % balance.duel_rating_win[stage.duel_slot - 1], 15, Palette.GOLD)
	)
	row.add_child(rewards)

	var text := "Defeated" if beaten else "Duel"
	var go := accent_button(
		text, fight.bind(stage), not Duel.can_fight(save, stage.duel_slot, balance)
	)
	go.name = "Fight%d" % stage.duel_slot
	go.custom_minimum_size = Vector2(120, 46)
	row.add_child(go)
	return panel(row, Palette.GOOD if beaten else Color.TRANSPARENT)
