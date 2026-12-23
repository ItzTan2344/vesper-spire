extends Screen
## The Spire: an endless tower in a dusk sky. Pick a floor (any cleared floor or the next new
## one); the side panel shows its enemies and rewards, and climbs.

const BATTLE := "res://scenes/battle/battle.tscn"
const SIDE_WIDTH := 420.0
const COLOSSUS_SCALE := 2.0

## The Tower floor shown. 0 starts on the next uncleared floor.
var floor_number := 0
## False shows the tower; true shows the Ascent (a roguelike run with boons).
var ascent_mode := false
## True shows the weekly Colossus Trial (overrides `ascent_mode`).
var trial_mode := false
## True shows the Dark Stair of an Ascent floor that has one.
var dark_stair := false

var _sky: DuskSky
var _side: Panel


func _title() -> String:
	return "The Spire"


func _backdrop_glow() -> Color:
	return Palette.OMEN


func select_floor(value: int) -> void:
	floor_number = clampi(value, 1, GameState.save.spire_best + 1)
	refresh()


func refresh() -> void:
	if not _side:
		_side = add_side_panel(SIDE_WIDTH)
		_sky = add_sky()
	clear(content)
	var save := GameState.save
	var catalog := GameState.catalog
	var is_open := Spire.is_unlocked(save, catalog)
	var choosing := is_open and ascent_mode and not trial_mode and Ascent.has_offer(save)
	_side.visible = not choosing
	_sky.right_margin = 0.0 if choosing else SIDE_WIDTH
	_sky.moon = Vector2(0.93 if choosing else 0.78, 0.34)
	_sky.queue_redraw()
	if choosing:
		content.add_child(_mode_tabs())
		content.add_child(_boon_choice(save, catalog))
		return

	var row := HBoxContainer.new()
	row.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 48)
	content.add_child(row)
	var view := VBoxContainer.new()
	view.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(view)
	if not is_open:
		var shut := _tower(1, save, catalog)
		shut.sealed = true
		view.add_child(shut)
		row.add_child(_locked_card(catalog))
		return
	var tabs := _mode_tabs()
	view.add_child(tabs)
	if trial_mode:
		var trial := TrialPanel.new().setup(save, catalog)
		trial.custom_minimum_size.x = SIDE_WIDTH - 48
		trial.challenge.connect(fight)
		view.add_child(_colossus(catalog))
		row.add_child(trial)
		return
	if ascent_mode and not Ascent.is_running(save):
		view.add_child(_tower(1, save, catalog))
		row.add_child(_ascent_intro(save))
		return
	var stage: StageData
	if ascent_mode:
		stage = Ascent.stage(save, catalog, dark_stair)
	else:
		if floor_number == 0:
			floor_number = save.spire_best + 1
		floor_number = clampi(floor_number, 1, save.spire_best + 1)
		stage = Spire.stage_for(floor_number, catalog)
		if save.spire_best > 0:
			tabs.add_child(_floor_jump(save.spire_best + 1))
	view.add_child(_tower(stage.spire_floor, save, catalog))
	row.add_child(_floor_card(stage, save, catalog))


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
	tower.size_flags_vertical = SIZE_EXPAND_FILL
	tower.size_flags_horizontal = SIZE_SHRINK_CENTER
	if ascent_mode:
		tower.pickable = false
		tower.setup(floor, floor - 1, catalog.spire.boss_every, catalog.spire.boon_every)
	else:
		tower.setup(floor, save.spire_best, catalog.spire.boss_every)
		tower.floor_picked.connect(select_floor)
	return tower


## This week's Colossus as a giant card.
func _colossus(catalog: Catalog) -> CenterContainer:
	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	var holder := Control.new()
	holder.custom_minimum_size = TroopCard.SIZE * COLOSSUS_SCALE
	center.add_child(holder)
	var stage := Trial.stage_for(catalog)
	var boss: TroopData = StageFlow.enemy_team(stage, catalog.balance)[0]
	var card := TroopCard.new()
	card.setup_troop(boss, boss.base_stats, stage.level, 0, 0)
	card.scale = Vector2.ONE * COLOSSUS_SCALE
	card.position = TroopCard.SIZE * (COLOSSUS_SCALE - 1.0) / 2.0  # the card scales from its center
	holder.add_child(card)
	return center


## The column over the side panel: scrolling facts on top, actions fixed at the bottom.
func _side_column(node_name: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = node_name
	column.custom_minimum_size.x = SIDE_WIDTH - 48
	column.add_theme_constant_override("separation", 10)
	return column


func _paragraph(text: String, color := Palette.TEXT) -> Label:
	var line := label(text, 17, color)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return line


func _locked_card(catalog: Catalog) -> VBoxContainer:
	var box := _side_column("Sealed")
	var title := heading("The Spire is sealed", 30, Palette.TEXT)
	box.add_child(title)
	var need := catalog.spire.unlock_stage.display_name
	box.add_child(_paragraph("Clear %s to open an endless tower of ever-stronger foes." % need))
	return box


func _floor_card(stage: StageData, save: PlayerSave, catalog: Catalog) -> Control:
	var box := _side_column("FloorCard")
	var floor := stage.spire_floor
	var best := save.ascent_best if ascent_mode else save.spire_best
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	box.add_child(nav)
	var title := heading("Floor %d" % floor, 34, Palette.TEXT)
	title.name = "FloorTitle"
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	nav.add_child(title)
	if not ascent_mode:
		var prev := button("◀", select_floor.bind(floor - 1), floor <= 1)
		prev.name = "PrevFloor"
		prev.tooltip_text = "One floor down"
		nav.add_child(prev)
		var next := button("▶", select_floor.bind(floor + 1), floor > best)
		next.name = "NextFloor"
		next.tooltip_text = "One floor up"
		nav.add_child(next)
	if ascent_mode and Ascent.has_dark_stair(floor, catalog.spire):
		box.add_child(_stair_choice(stage, catalog.spire))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 8)
	scroll.add_child(info)
	var facts := "Enemy level %d, best floor %d" % [stage.level, best]
	if stage.is_boss:
		facts = "Boss floor, e" + facts.substr(1)
	if floor <= best and not ascent_mode:
		facts += ", cleared"
	info.add_child(label(facts, 16, Palette.MUTED))
	var enemies := StageFlow.enemy_team(stage, catalog.balance)
	for slot in enemies.size():
		info.add_child(StagePanel.enemy_row(stage, slot, enemies[slot]))
	if stage.omen:
		var omen := chip_panel(&"star", stage.omen.display_name, 15, Palette.OMEN)
		omen.size_flags_horizontal = SIZE_SHRINK_BEGIN
		info.add_child(omen)
		info.add_child(_paragraph(SkillText.omen(stage.omen), Palette.MUTED))
	info.add_child(_rewards(stage, floor > best, catalog))
	if ascent_mode:
		info.add_child(heading("Your boons", 20))
		info.add_child(_boon_list(save, catalog))

	if StageFlow.has_team(save):
		box.add_child(StagePanel.odds_note(stage))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	box.add_child(actions)
	var suggest := button("Suggest team", TeamSuggestion.offer.bind(self, stage))
	suggest.name = "SuggestTeam"
	actions.add_child(suggest)
	if ascent_mode:
		actions.add_child(button("Abandon Ascent", abandon_ascent))
	elif floor <= best:
		var latest := select_floor.bind(save.spire_best + 1)
		actions.add_child(button("Go to floor %d" % (save.spire_best + 1), latest))
	for action: Button in actions.get_children():
		action.size_flags_horizontal = SIZE_EXPAND_FILL
	var climb := big_button("Climb", fight.bind(stage), not StageFlow.has_team(save))
	climb.name = "Climb"
	box.add_child(climb)
	return box


func _rewards(stage: StageData, is_first: bool, catalog: Catalog) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_child(label("First clear" if is_first else "Each clear", 16, Palette.MUTED))
	var bonus := StageReward.new()
	if is_first:
		bonus = Spire.first_clear_reward(stage.spire_floor, catalog.spire)
	for currency: StringName in StageReward.CURRENCIES:
		var value: int = stage.get(currency) + bonus.get(currency)
		if value:
			row.add_child(amount(currency, value))
	if stage.dark_stair:
		row.add_child(label("and a boon", 16, Palette.ELITE))
	return row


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
	input.placeholder_text = "Floor 1–%d" % highest
	input.custom_minimum_size.x = 130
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


func _mode_tabs() -> HBoxContainer:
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
	for tab: Button in [tower, ascent, trial]:
		tab.toggle_mode = true
		tab.button_pressed = tab == active
		tabs.add_child(tab)
	return tabs


func _ascent_intro(save: PlayerSave) -> VBoxContainer:
	var spire := GameState.catalog.spire
	var box := _side_column("AscentIntro")
	box.add_child(heading("Spire Ascent", 34, Palette.TEXT))
	(
		box
		. add_child(
			_paragraph(
				(
					(
						"A run from floor 1. Every %d floors you choose a boon that strengthens your whole "
						+ "team until the run ends.\n\nOne defeat ends the run, so choose well. Boons never "
						+ "carry over, but new floors still pay crystals."
					)
					% spire.boon_every
				)
			)
		)
	)
	box.add_child(heading("Best Ascent: floor %d" % save.ascent_best, 22))
	var weekly := "Weekly bonus: collected"
	if not Ascent.weekly_paid(save):
		weekly = (
			"Weekly bonus: clear floor %d for %d crystals"
			% [spire.weekly_floor, spire.weekly_crystals]
		)
	box.add_child(_paragraph(weekly, Palette.MUTED))
	var spacer := Control.new()
	spacer.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_child(spacer)
	var begin := big_button("Begin Ascent", begin_ascent, not StageFlow.has_team(save))
	begin.name = "BeginAscent"
	box.add_child(begin)
	return box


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
