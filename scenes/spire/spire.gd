extends Screen
## The Spire: an endless tower. Pick a floor (any cleared floor or the next new one), see its
## enemies and rewards, and climb.

const BATTLE := "res://scenes/battle/battle.tscn"

## The Tower floor shown. 0 starts on the next uncleared floor.
var floor_number := 0
## False shows the tower; true shows the Ascent (a roguelike run with boons).
var ascent_mode := false
## True shows the weekly Colossus Trial (overrides `ascent_mode`).
var trial_mode := false
## True shows the Dark Stair of an Ascent floor that has one.
var dark_stair := false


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
	content.add_child(_mode_tabs())
	if trial_mode:
		var trial := TrialPanel.new().setup(save, catalog)
		trial.challenge.connect(fight)
		content.add_child(trial)
		return
	if ascent_mode and not Ascent.is_running(save):
		content.add_child(_ascent_intro(save))
		return
	if ascent_mode and Ascent.has_offer(save):
		content.add_child(_boon_choice(save, catalog))
		return
	var stage: StageData
	if ascent_mode:
		stage = Ascent.stage(save, catalog, dark_stair)
	else:
		if floor_number == 0:
			floor_number = save.spire_best + 1
		floor_number = clampi(floor_number, 1, save.spire_best + 1)
		stage = Spire.stage_for(floor_number, catalog)

	var row := HBoxContainer.new()
	row.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 24)
	content.add_child(row)
	row.add_child(_tower(stage.spire_floor, save, catalog))
	row.add_child(_floor_card(stage, save, catalog))
	row.add_child(_enemy_column(stage, catalog))


func set_mode(ascent: bool) -> void:
	ascent_mode = ascent
	trial_mode = false
	refresh()


func show_trial() -> void:
	trial_mode = true
	refresh()


func take_stair(dark: bool) -> void:
	dark_stair = dark
	refresh()


func begin_ascent() -> void:
	Ascent.start(GameState.save, GameState.rng.randi())
	GameState.commit()


func pick_boon(id: StringName) -> void:
	if Ascent.pick(GameState.save, id):
		GameState.commit()


func abandon_ascent() -> void:
	Ascent.abandon(GameState.save)
	GameState.commit()


func fight(stage: StageData) -> void:
	GameState.pending_stage = stage
	GameState.change_screen(BATTLE)


func _tower(floor: int, save: PlayerSave, catalog: Catalog) -> SpireTower:
	var tower := SpireTower.new()
	tower.name = "Tower"
	if ascent_mode:
		tower.pickable = false
		tower.setup(floor, floor - 1, catalog.spire.boss_every, catalog.spire.boon_every)
	else:
		tower.setup(floor, save.spire_best, catalog.spire.boss_every)
		tower.floor_picked.connect(select_floor)
	return tower


func _show_locked(catalog: Catalog) -> void:
	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	center.add_child(row)
	var tower := SpireTower.new()
	tower.name = "Tower"
	tower.sealed = true
	tower.custom_minimum_size.y = 460
	row.add_child(tower.setup(1, 0, catalog.spire.boss_every))
	var box := VBoxContainer.new()
	box.name = "Sealed"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	row.add_child(box)
	box.add_child(heading("The Spire is sealed", 40))
	var need := catalog.spire.unlock_stage.display_name
	box.add_child(label("Clear %s to open an endless tower of ever-stronger foes." % need, 20))


func _floor_card(stage: StageData, save: PlayerSave, catalog: Catalog) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 360
	box.add_theme_constant_override("separation", 12)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	var floor := stage.spire_floor
	var best := save.ascent_best if ascent_mode else save.spire_best
	var prev := button("◀", select_floor.bind(floor - 1), floor <= 1)
	prev.name = "PrevFloor"
	prev.visible = not ascent_mode
	nav.add_child(prev)
	var title := heading("Floor %d" % floor, 52)
	title.name = "FloorTitle"
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav.add_child(title)
	var next := button("▶", select_floor.bind(floor + 1), floor > best)
	next.name = "NextFloor"
	next.visible = not ascent_mode
	nav.add_child(next)
	box.add_child(nav)
	if not ascent_mode and best > 0:
		box.add_child(_floor_jump(best + 1))
	if ascent_mode and Ascent.has_dark_stair(floor, catalog.spire):
		box.add_child(_stair_choice(stage, catalog.spire))

	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 6)
	chips.add_child(chip_panel(&"star", "Best floor: %d" % best, 16, Palette.GOLD))
	chips.add_child(chip_panel(&"atk", "Enemy Lv %d" % stage.level, 16))
	if stage.is_boss:
		chips.add_child(chip_panel(&"skull", "BOSS FLOOR", 16, Palette.BAD))
	if floor <= best and not ascent_mode:
		chips.add_child(chip_panel(&"check", "Cleared", 16, Palette.GOOD))
	if StageFlow.has_team(save):
		var chance := StageFlow.win_chance(save, stage, catalog)
		chips.add_child(odds_chip(chance, StageFlow.WIN_CHANCE_FIGHTS))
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
	if floor > best:
		var bonus := Spire.first_clear_reward(floor, catalog.spire)
		rewards.add_child(chip_panel(&"crystals", "+%d first clear" % bonus.crystals, 16))
		if bonus.universal_shards:
			rewards.add_child(chip_panel(&"universal_shards", "+%d" % bonus.universal_shards, 16))
	if stage.dark_stair:
		rewards.add_child(chip_panel(&"star", "+1 boon", 16, Palette.ELITE))
	box.add_child(rewards)

	# The run's boons scroll in the spare height, so a long run never pushes the buttons off screen.
	var middle := ScrollContainer.new()
	middle.size_flags_vertical = SIZE_EXPAND_FILL
	middle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(middle)
	if ascent_mode:
		var owned := _boon_list(save, catalog)
		owned.size_flags_horizontal = SIZE_EXPAND_FILL
		middle.add_child(owned)
	var climb := accent_button("Climb", fight.bind(stage), not StageFlow.has_team(save))
	climb.name = "Climb"
	climb.custom_minimum_size.y = 56
	box.add_child(climb)
	var suggest := button("Suggest Team", TeamSuggestion.offer.bind(self, stage))
	suggest.name = "SuggestTeam"
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	suggest.size_flags_horizontal = SIZE_EXPAND_FILL
	actions.add_child(suggest)
	box.add_child(actions)
	if ascent_mode:
		var leave := button("Abandon Ascent", abandon_ascent)
		leave.size_flags_horizontal = SIZE_EXPAND_FILL
		actions.add_child(leave)
	elif floor <= best:
		var latest := select_floor.bind(save.spire_best + 1)
		box.add_child(button("Go to floor %d" % (save.spire_best + 1), latest))
	return box


## The two ways up an Ascent floor: the main stair, or stronger enemies and an extra boon.
func _stair_choice(stage: StageData, data: SpireData) -> Control:
	var row := HBoxContainer.new()
	row.name = "StairChoice"
	row.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for dark: bool in [false, true]:
		var stair := button("Dark Stair" if dark else "Main Stair", take_stair.bind(dark))
		stair.name = "DarkStair" if dark else "MainStair"
		stair.toggle_mode = true
		stair.button_group = group
		stair.button_pressed = stage.dark_stair == dark
		stair.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(stair)
	row.get_child(1).tooltip_text = (
		"Enemies are %d levels higher. Win and you choose a boon right away."
		% data.dark_level_bonus
	)
	return row


func _floor_jump(highest: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	var input := LineEdit.new()
	input.name = "FloorSearch"
	input.placeholder_text = "Go to floor (1–%d)" % highest
	input.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(input)
	var navigate := func() -> void:
		var floor := _available_floor(input.text, highest)
		if floor:
			select_floor(floor)
	var go := button("Go", navigate, true)
	go.name = "GoToFloor"
	input.text_submitted.connect(navigate.unbind(1))
	input.text_changed.connect(
		func(value: String) -> void: go.disabled = _available_floor(value, highest) == 0
	)
	row.add_child(go)
	return row


func _available_floor(value: String, highest: int) -> int:
	var number := value.strip_edges()
	if not number.is_valid_int() or number.begins_with("-"):
		return 0
	number = number.trim_prefix("+").lstrip("0")
	var limit := str(highest)
	if number.length() > limit.length() or (number.length() == limit.length() and number > limit):
		return 0
	return number.to_int()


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


func _mode_tabs() -> Control:
	var tabs := HBoxContainer.new()
	tabs.name = "ModeTabs"
	tabs.add_theme_constant_override("separation", 8)
	var tower := button("Tower", set_mode.bind(false))
	tower.name = "TowerTab"
	var ascent := button("Ascent", set_mode.bind(true))
	ascent.name = "AscentTab"
	var trial := button("Trial", show_trial)
	trial.name = "TrialTab"
	trial.tooltip_text = "The weekly Colossus Trial: deal as much damage as you can."
	var active := trial if trial_mode else (ascent if ascent_mode else tower)
	active.theme_type_variation = &"AccentButton"
	tabs.add_child(tower)
	tabs.add_child(ascent)
	tabs.add_child(trial)
	return tabs


func _ascent_intro(save: PlayerSave) -> Control:
	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	center.add_child(row)
	var spire := GameState.catalog.spire
	var tower := SpireTower.new()
	tower.name = "Tower"
	tower.pickable = false
	tower.custom_minimum_size.y = 460
	row.add_child(tower.setup(1, save.ascent_best, spire.boss_every, spire.boon_every))
	var box := VBoxContainer.new()
	box.name = "AscentIntro"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.custom_minimum_size.x = 600
	box.add_theme_constant_override("separation", 12)
	row.add_child(box)
	box.add_child(heading("Spire Ascent", 44))
	var rules := label(
		(
			(
				"A run from floor 1. Every %d floors you choose a boon that strengthens your whole team "
				+ "until the run ends. One defeat ends the run, so choose well. Boons never carry "
				+ "over, but new floors still pay crystals."
			)
			% GameState.catalog.spire.boon_every
		),
		18,
		Palette.TEXT
	)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(rules)
	box.add_child(chip_panel(&"star", "Best Ascent: floor %d" % save.ascent_best, 18, Palette.GOLD))
	var weekly := (
		"Weekly bonus: collected"
		if Ascent.weekly_paid(save)
		else (
			"Weekly bonus: clear floor %d for %d crystals"
			% [GameState.catalog.spire.weekly_floor, GameState.catalog.spire.weekly_crystals]
		)
	)
	box.add_child(chip_panel(&"crystals", weekly, 16, Palette.TEXT))
	var begin := accent_button("Begin Ascent", begin_ascent, not StageFlow.has_team(save))
	begin.name = "BeginAscent"
	begin.custom_minimum_size.y = 56
	box.add_child(begin)
	return center


func _boon_choice(save: PlayerSave, catalog: Catalog) -> Control:
	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.name = "BoonChoice"
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	var title := heading("Floor %d cleared. Choose a boon." % (save.ascent_floor - 1), 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for boon in Ascent.offer(save, catalog):
		row.add_child(BoonCard.make(boon, pick_boon.bind(boon.id)))
	var held := label("Your boons", 16, Palette.MUTED)
	held.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(held)
	box.add_child(_boon_list(save, catalog))
	return center


func _boon_list(save: PlayerSave, catalog: Catalog) -> Control:
	var chips := HFlowContainer.new()
	chips.name = "BoonList"
	chips.alignment = FlowContainer.ALIGNMENT_CENTER if Ascent.has_offer(save) else 0
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	for boon in Ascent.boons(save, catalog):
		var icon := BoonCard.icon_for(boon)
		var chip := chip_panel(icon, boon.display_name, 14, Palette.rarity(boon.rarity))
		chip.tooltip_text = boon.description
		chips.add_child(chip)
	if chips.get_child_count() == 0:
		chips.add_child(label("No boons yet.", 14, Palette.MUTED))
	return chips
