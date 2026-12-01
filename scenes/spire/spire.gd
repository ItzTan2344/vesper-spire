extends Screen
## The Spire: an endless tower. Pick a floor (any cleared floor or the next new one), see its
## enemies and rewards, and climb.

const BATTLE := "res://scenes/battle/battle.tscn"

## The floor shown. 0 = not chosen yet; it starts on the next uncleared floor.
var floor_number := 0


func _title() -> String:
	return "The Spire"


func _backdrop_glow() -> Color:
	return Palette.OMEN


func select_floor(value: int) -> void:
	floor_number = clampi(value, 1, GameState.save.spire_best + 1)
	refresh()


func refresh() -> void:
	clear(content)
	var save := GameState.save
	var catalog := GameState.catalog
	if not Spire.is_unlocked(save, catalog):
		_show_locked(catalog)
		return
	if floor_number == 0:
		floor_number = save.spire_best + 1
	floor_number = clampi(floor_number, 1, save.spire_best + 1)
	var stage := Spire.stage_for(floor_number, catalog)

	var row := HBoxContainer.new()
	row.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 24)
	content.add_child(row)
	row.add_child(_floor_card(stage, save, catalog))
	row.add_child(_enemy_column(stage, catalog))


func fight(stage: StageData) -> void:
	GameState.pending_stage = stage
	GameState.change_screen(BATTLE)


func _show_locked(catalog: Catalog) -> void:
	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_child(center)
	var box := VBoxContainer.new()
	box.name = "Sealed"
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	box.add_child(heading("The Spire is sealed", 40))
	var need := catalog.spire.unlock_stage.display_name
	box.add_child(label("Clear %s to open an endless tower of ever-stronger foes." % need, 20))


func _floor_card(stage: StageData, save: PlayerSave, catalog: Catalog) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 400
	box.add_theme_constant_override("separation", 12)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	var prev := button("◀", select_floor.bind(floor_number - 1), floor_number <= 1)
	prev.name = "PrevFloor"
	nav.add_child(prev)
	var title := heading("Floor %d" % floor_number, 52)
	title.name = "FloorTitle"
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav.add_child(title)
	var next := button("▶", select_floor.bind(floor_number + 1), floor_number > save.spire_best)
	next.name = "NextFloor"
	nav.add_child(next)
	box.add_child(nav)

	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 6)
	chips.add_child(chip_panel(&"star", "Best floor: %d" % save.spire_best, 16, Palette.GOLD))
	chips.add_child(chip_panel(&"atk", "Enemy Lv %d" % stage.level, 16))
	if stage.is_boss:
		chips.add_child(chip_panel(&"skull", "BOSS FLOOR", 16, Palette.BAD))
	if floor_number <= save.spire_best:
		chips.add_child(chip_panel(&"check", "Cleared", 16, Palette.GOOD))
	if StageFlow.has_team(save):
		chips.add_child(_odds_chip(save, stage, catalog))
	box.add_child(chips)

	if stage.omen:
		var text := label(
			"Omen · %s\n%s" % [stage.omen.display_name, SkillText.omen(stage.omen)],
			15,
			Palette.OMEN.lightened(0.3)
		)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD
		box.add_child(panel(text, Palette.OMEN))

	box.add_child(heading("Rewards", 20))
	var rewards := HFlowContainer.new()
	rewards.add_theme_constant_override("h_separation", 8)
	rewards.add_child(chip_panel(&"gold", "+%d" % stage.gold, 16))
	rewards.add_child(chip_panel(&"xp_potions", "+%d" % stage.xp_potions, 16))
	if floor_number > save.spire_best:
		var bonus := Spire.first_clear_reward(floor_number, catalog.spire)
		rewards.add_child(chip_panel(&"crystals", "+%d first clear" % bonus.crystals, 16))
		if bonus.universal_shards:
			rewards.add_child(chip_panel(&"universal_shards", "+%d" % bonus.universal_shards, 16))
	box.add_child(rewards)

	var spacer := Control.new()
	spacer.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_child(spacer)
	var climb := accent_button("Climb", fight.bind(stage), not StageFlow.has_team(save))
	climb.name = "Climb"
	climb.custom_minimum_size.y = 56
	box.add_child(climb)
	var suggest := button("Suggest Team", TeamSuggestion.offer.bind(self, stage))
	suggest.name = "SuggestTeam"
	box.add_child(suggest)
	if floor_number <= save.spire_best:
		var latest := select_floor.bind(save.spire_best + 1)
		box.add_child(button("Go to floor %d" % (save.spire_best + 1), latest))
	return box


func _odds_chip(save: PlayerSave, stage: StageData, catalog: Catalog) -> Control:
	var chance := StageFlow.win_chance(save, stage, catalog)
	var band := StageFlow.win_band(chance)
	var tone := Palette.BAD
	if band == &"likely":
		tone = Palette.GOOD
	elif band == &"even":
		tone = Palette.WARN
	var chip := chip_panel(&"check", "Odds: %s" % String(band).capitalize(), 16, tone)
	chip.name = "Odds"
	chip.tooltip_text = (
		"Win rate of your current team over %d simulated fights: %d%%."
		% [StageFlow.WIN_CHANCE_FIGHTS, roundi(chance * 100)]
	)
	return chip


func _enemy_column(stage: StageData, catalog: Catalog) -> Control:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	scroll.add_child(column)
	column.add_child(heading("Enemy Formation", 22))
	var enemies := StageFlow.enemy_team(stage, catalog.balance)
	for slot in enemies.size():
		var enemy := enemies[slot]
		var affix: AffixData = stage.affixes[slot]
		var border := Palette.ELITE if affix else Palette.rarity(enemy.rarity)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		var frame := PanelContainer.new()
		frame.name = "EnemyPortrait"
		frame.custom_minimum_size = Vector2(68, 76)
		var style := Palette.panel_style(Palette.INK, border, 8)
		style.set_border_width_all(2)
		style.set_content_margin_all(2)
		frame.add_theme_stylebox_override("panel", style)
		frame.add_child(portrait(enemy))
		line.add_child(frame)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		line.add_child(info)
		var top := HFlowContainer.new()
		top.add_theme_constant_override("h_separation", 8)
		top.add_child(label("[%s]" % SLOT_NAMES[slot], 15, Palette.GOLD))
		var name_label := label(enemy.display_name, 17, Palette.rarity(enemy.rarity))
		name_label.add_theme_font_override("font", Palette.BOLD_FONT)
		top.add_child(name_label)
		top.add_child(chip_panel(enemy.element, String(enemy.element).capitalize(), 14))
		top.add_child(chip_panel(enemy.family, family_name(enemy.family), 14))
		if affix:
			top.add_child(chip_panel(&"atk", "ELITE · %s" % affix.display_name, 14, Palette.ELITE))
		info.add_child(top)
		if affix:
			var text := label(SkillText.affix(affix), 14, Palette.ELITE.lightened(0.2))
			text.autowrap_mode = TextServer.AUTOWRAP_WORD
			info.add_child(text)
		column.add_child(panel(line, Palette.ELITE if affix else Color.TRANSPARENT))
	return scroll
