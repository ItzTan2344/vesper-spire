extends Screen
## Main menu: the game's title, the current team and big links to every screen.

const TEAM := "res://scenes/team/team.tscn"
const TROOPS := "res://scenes/troops/troops.tscn"
const BATTLE := "res://scenes/battle/battle.tscn"
const LINKS := [
	["Stages", "res://scenes/stages/stages.tscn", &"atk"],
	["The Spire", "res://scenes/spire/spire.tscn", &"tower"],
	["Rival Duels", "res://scenes/duel/duel.tscn", &"swords"],
	["Missions", "res://scenes/missions/missions.tscn", &"scroll"],
	["Summon", "res://scenes/summon/summon.tscn", &"crystals"],
	["Troops", "res://scenes/troops/troops.tscn", &"star"],
	["Team", TEAM, &"def"],
	["Index", "res://scenes/index/index.tscn", &"book"],
	["Settings", "res://scenes/settings/settings.tscn", &"cog"],
]
const BADGE_TOOLTIP_LINES := 8


func _has_back() -> bool:
	return false


func refresh() -> void:
	clear(content)
	var save := GameState.save
	var next_stage := _next_stage(save)
	var chapter := _active_chapter(next_stage)
	apply_chapter_sky(_backdrop, chapter, 0.52, Vector2(0.28, 0.24))

	var row := HBoxContainer.new()
	row.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 36)
	content.add_child(row)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 9)
	row.add_child(left)

	var brand := VBoxContainer.new()
	brand.add_theme_constant_override("separation", 2)
	brand.add_child(heading("Vesper Spire", 76))
	brand.add_child(label("Summon. Build your four. Watch them clash.", 20, Palette.MUTED))
	var masthead := HBoxContainer.new()
	left.add_child(masthead)
	masthead.add_child(brand)
	var vista := preload("res://scenes/hub/spire_vista.gd").new()
	vista.name = "SpireVista"
	vista.size_flags_horizontal = SIZE_EXPAND_FILL
	vista.tooltip_text = "Enter The Spire"
	vista.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	vista.pressed.connect(GameState.change_screen.bind(LINKS[1][1]))
	masthead.add_child(vista)
	var record := label(
		"Best floor  %d" % save.spire_best if save.spire_best else "Climb the Spire",
		16,
		Palette.GOLD
	)
	record.mouse_filter = MOUSE_FILTER_IGNORE
	record.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 8)
	vista.add_child(record)

	left.add_child(_campaign_card(save, chapter, next_stage))
	left.add_child(_idle_card(save))

	var team_bar := HBoxContainer.new()
	team_bar.add_theme_constant_override("separation", 10)
	team_bar.add_child(heading("Your team", 24, Palette.TEXT))
	var deployed := PlayerSave.TEAM_SIZE - save.team.count(&"")
	team_bar.add_child(
		chip_panel(
			&"def",
			"%d / %d" % [deployed, PlayerSave.TEAM_SIZE],
			14,
			Palette.GOOD if deployed == PlayerSave.TEAM_SIZE else Palette.WARN
		)
	)
	for chip in _active_synergy_chips(save):
		team_bar.add_child(chip)
	left.add_child(team_bar)

	var team := HBoxContainer.new()
	team.add_theme_constant_override("separation", 12)
	left.add_child(team)
	for slot in PlayerSave.TEAM_SIZE:
		var id: StringName = save.team[slot]
		var holder := VBoxContainer.new()
		holder.add_theme_constant_override("separation", 4)
		var caption := label(SLOT_NAMES[slot].to_upper(), 13, Palette.MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		holder.add_child(caption)
		var card: Control
		if id:
			var troop_card := owned_card(id)
			troop_card.clickable = true
			troop_card.tooltip_text = (
				"Click to inspect or upgrade %s" % GameState.catalog.troops[id].display_name
			)
			troop_card.pressed.connect(_open_troop.bind(id))
			card = troop_card
		else:
			card = empty_slot("Add troop", SLOT_HINTS[slot], GameState.change_screen.bind(TEAM))
		holder.add_child(card)
		team.add_child(holder)

	if next_stage:
		team.add_child(_opposition(next_stage))

	var menu := VBoxContainer.new()
	menu.name = "HubMenu"
	menu.custom_minimum_size.x = 340
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_theme_constant_override("separation", 8)
	row.add_child(menu)
	var notices := Notices.for_save(save, GameState.catalog)
	for link: Array in LINKS:
		var tile := button(link[0], GameState.change_screen.bind(link[1]))
		tile.theme_type_variation = &"TileButton"
		tile.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tile.custom_minimum_size.y = 46
		menu.add_child(with_icon(tile, link[2], 30))
		if notices.has(link[0]):
			_add_badge(tile, notices[link[0]])
	var quit := button("Quit", get_tree().quit)
	quit.custom_minimum_size.y = 40
	menu.add_child(quit)
	menu.get_child(0).grab_focus.call_deferred()


func _opposition(stage: StageData) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = "Opposition"
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 4)
	var title := label("NEXT ENEMIES", 13, Palette.BAD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	column.add_child(grid)
	var team := StageFlow.player_team(GameState.save, GameState.catalog)
	for i in stage.enemies.size():
		var enemy := stage.enemies[i]
		var frame := PanelContainer.new()
		frame.custom_minimum_size = Vector2(91, 76)
		grid.add_child(frame)
		if not enemy:
			frame.modulate.a = 0.2
			continue
		var rim := Palette.panel_style(Palette.INK, Palette.element(enemy.element), 4)
		rim.set_content_margin_all(2)
		frame.add_theme_stylebox_override("panel", rim)
		frame.add_child(portrait(enemy))
		var versus := StageFlow.matchup(team, enemy, GameState.catalog.balance)
		frame.tooltip_text = "%s  /  %s" % [SLOT_NAMES[i], enemy.display_name]
		for ally: TroopData in versus.strong:
			frame.tooltip_text += "\nStrong against this foe: " + ally.display_name
		for ally: TroopData in versus.threatened:
			frame.tooltip_text += "\nThreatens: " + ally.display_name
	var scout := button("Scout", _scout.bind(stage))
	scout.custom_minimum_size.x = 186
	scout.size_flags_horizontal = SIZE_SHRINK_CENTER
	column.add_child(scout)
	return column


## A count pill at the tile's right edge. Hovering the tile lists what is ready.
func _add_badge(tile: Button, notice: Dictionary) -> void:
	var shown_count := "9+" if notice.count > 9 else str(notice.count)
	var badge := chip_panel(&"star", shown_count, 15, Palette.GOLD)
	badge.name = "Badge"
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	badge.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT, PRESET_MODE_MINSIZE, 14)
	badge.grow_horizontal = GROW_DIRECTION_BEGIN
	badge.grow_vertical = GROW_DIRECTION_BOTH
	tile.add_child(badge)
	var lines: Array = notice.lines
	var shown := lines.slice(0, BADGE_TOOLTIP_LINES)
	if lines.size() > shown.size():
		shown.append("…and %d more" % (lines.size() - shown.size()))
	tile.tooltip_text = "Ready:\n" + "\n".join(shown)


func _next_stage(save: PlayerSave) -> StageData:
	for stage in GameState.catalog.stages:
		if not save.cleared.has(stage.id):
			return stage
	return null


func _active_chapter(next_stage: StageData) -> ChapterData:
	if next_stage:
		var found := GameState.catalog.chapter_of(next_stage)
		if found:
			return found
	var chapters := GameState.catalog.chapters
	return chapters[0] if not chapters.is_empty() else null


func _active_synergy_chips(save: PlayerSave) -> Array[Control]:
	var counts := {}
	for id: StringName in save.team:
		if id:
			var fam: StringName = GameState.catalog.troops[id].family
			counts[fam] = counts.get(fam, 0) + 1
	var chips: Array[Control] = []
	for family: FamilyData in GameState.catalog.balance.families:
		var count: int = counts.get(family.id, 0)
		var bonuses := family.active_bonuses(count)
		if not bonuses.is_empty():
			var chip := chip_panel(family.id, "%s (%d)" % [family.display_name, count], 14)
			var lines := bonuses.map(
				func(b: FamilyBonus) -> String: return SkillText.family_bonus(b)
			)
			chip.tooltip_text = "%s bonus:\n%s" % [family.display_name, "\n".join(lines)]
			chips.append(chip)
	return chips


func _campaign_card(
	save: PlayerSave, chapter: ChapterData, next_stage: StageData
) -> PanelContainer:
	var accent := chapter.arena_glow.lightened(0.2) if chapter else Palette.GOLD
	if next_stage and next_stage.is_boss:
		accent = Palette.BAD
	var normal_style := Palette.panel_style(Color(Palette.PANEL, 0.9), accent, 12, accent)
	normal_style.border_width_top = 3
	var hover_style := Palette.panel_style(
		Color(Palette.PANEL_HI, 0.94), Palette.GOLD, 12, Palette.GOLD
	)
	hover_style.border_width_top = 3
	var card := PanelContainer.new()
	card.name = "CampaignCard"
	card.add_theme_stylebox_override("panel", normal_style)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.mouse_entered.connect(
		func() -> void: card.add_theme_stylebox_override("panel", hover_style)
	)
	card.mouse_exited.connect(
		func() -> void: card.add_theme_stylebox_override("panel", normal_style)
	)
	card.gui_input.connect(
		func(event: InputEvent) -> void:
			if (
				event is InputEventMouseButton
				and event.pressed
				and event.button_index == MOUSE_BUTTON_LEFT
			):
				GameState.change_screen(LINKS[0][1])
	)

	var outer := HBoxContainer.new()
	outer.add_theme_constant_override("separation", 16)
	card.add_child(outer)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 3)
	outer.add_child(left)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	var tag_color := Palette.GOLD
	var tag_text := "CAMPAIGN CLEAR"
	if next_stage:
		tag_color = Palette.BAD if next_stage.is_boss else Palette.GOLD
		tag_text = "BOSS BATTLE" if next_stage.is_boss else "NEXT BATTLE"
	top_row.add_child(chip_panel(&"atk", tag_text, 13, tag_color))
	if chapter:
		var cleared := 0
		for s in chapter.stages:
			if save.cleared.has(s.id):
				cleared += 1
		top_row.add_child(
			label(
				"%s  ·  %d / %d" % [chapter.display_name, cleared, chapter.stages.size()],
				14,
				Palette.MUTED
			)
		)
	left.add_child(top_row)

	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 10)
	if next_stage:
		var stage_name := label(next_stage.display_name, 22, Palette.TEXT)
		stage_name.add_theme_font_override("font", Palette.HEAVY_FONT)
		main_row.add_child(stage_name)
		main_row.add_child(label("Lv %d" % next_stage.level, 16, Palette.GOLD))
		var seen := {}
		for foe in next_stage.enemies:
			if foe and not seen.has(foe.element):
				seen[foe.element] = true
				main_row.add_child(GameIcon.make(foe.element, 18))
	else:
		var done_label := label(
			"Every chapter cleared — repeat stages to grow stronger.", 18, Palette.GOLD
		)
		done_label.add_theme_font_override("font", Palette.BOLD_FONT)
		main_row.add_child(done_label)
	left.add_child(main_row)

	if chapter and not chapter.stages.is_empty():
		var bar := ProgressBar.new()
		bar.name = "ChapterProgress"
		bar.custom_minimum_size.y = 4
		bar.show_percentage = false
		bar.max_value = chapter.stages.size()
		var route := HBoxContainer.new()
		left.add_child(route)
		for i in chapter.stages.size():
			var stage := chapter.stages[i]
			var cleared := save.cleared.has(stage.id)
			if cleared:
				bar.value += 1
			var stop := button(str(i + 1), _scout.bind(stage))
			stop.name = "Scout_" + str(stage.id)
			stop.size_flags_horizontal = SIZE_EXPAND_FILL
			stop.add_theme_font_size_override("font_size", 15)
			var tint := Palette.GOOD if cleared else Palette.MUTED
			if stage == next_stage:
				tint = Palette.GOLD
			var style := Palette.panel_style(Color(tint, 0.14), tint, 5)
			style.set_content_margin_all(1)
			stop.add_theme_stylebox_override("normal", style)
			var lit := Palette.panel_style(Palette.PANEL_HI, Palette.TEXT, 5)
			lit.set_content_margin_all(1)
			for state in ["hover", "pressed", "hover_pressed"]:
				stop.add_theme_stylebox_override(state, lit)
			stop.add_theme_color_override("font_color", tint)
			stop.tooltip_text = "Preview %s" % stage.display_name
			if stage.is_boss:
				var boss := GameIcon.make(&"swords", 14)
				boss.set_anchors_preset(PRESET_CENTER_LEFT)
				boss.position = Vector2(3, -7)
				stop.add_child(boss)
			var kind := &"check" if cleared else (&"banner" if stage == next_stage else &"lock")
			var mark := GameIcon.make(kind, 12, tint)
			mark.name = "RouteMark"
			mark.set_anchors_preset(PRESET_CENTER_RIGHT)
			mark.position = Vector2(-16, -6)
			stop.add_child(mark)
			route.add_child(stop)
		left.add_child(bar)

	var actions := HBoxContainer.new()
	actions.size_flags_vertical = SIZE_SHRINK_CENTER
	actions.add_theme_constant_override("separation", 8)
	if next_stage and StageFlow.has_team(save):
		var fight_btn := accent_button("Fight", _fight_next.bind(next_stage))
		fight_btn.name = "QuickFight"
		fight_btn.custom_minimum_size = Vector2(92, 42)
		fight_btn.tooltip_text = "Fight %s right away" % next_stage.display_name
		actions.add_child(fight_btn)
	var cta := PanelContainer.new()
	cta.size_flags_vertical = SIZE_SHRINK_CENTER
	var cta_style := Palette.panel_style(Color(Palette.GOLD, 0.16), Palette.GOLD, 8)
	cta_style.set_content_margin_all(10)
	cta.add_theme_stylebox_override("panel", cta_style)
	var cta_label := label("Stages ›", 16, Palette.GOLD)
	cta_label.add_theme_font_override("font", Palette.HEAVY_FONT)
	cta.add_child(cta_label)
	actions.add_child(cta)
	outer.add_child(actions)
	return card


## The idle cache: what has piled up while away, with a Collect button. One compact row.
func _idle_card(save: PlayerSave) -> PanelContainer:
	var balance := GameState.catalog.balance
	var cap := balance.idle_cap_hours * 3600
	var card := PanelContainer.new()
	card.name = "IdleCard"
	var style := Palette.panel_style(Color(Palette.PANEL, 0.9), Palette.LINE, 12, Color.TRANSPARENT)
	style.set_content_margin_all(8)
	card.add_theme_stylebox_override("panel", style)
	var potions := Idle.potions_per_hour(save, balance)
	card.tooltip_text = (
		"Fills while you are away: %d Gold and %d potion%s an hour, up to %d hours."
		% [
			Idle.gold_per_hour(save, balance),
			potions,
			"" if potions == 1 else "s",
			balance.idle_cap_hours
		]
	)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var caption := label("", 15)
	row.add_child(caption)
	var orbit := Control.new()
	orbit.size_flags_horizontal = SIZE_EXPAND_FILL
	orbit.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(orbit)
	var remaining := label("", 15, Palette.GOLD)
	row.add_child(remaining)
	var gold := chip_panel(&"gold", "", 15)
	var potions_chip := chip_panel(&"xp_potions", "", 15)
	row.add_child(gold)
	row.add_child(potions_chip)
	var collect := button("Collect", _collect_idle)
	collect.name = "CollectIdle"
	row.add_child(collect)
	var timer := Timer.new()
	timer.name = "CacheClock"
	timer.wait_time = 1.0
	timer.autostart = true
	orbit.add_child(timer)
	var tick := func() -> void:
		var now := Clock.now()
		var reward := Idle.pending(save, balance, now)
		var seconds: int = reward.seconds
		caption.text = "IDLE CACHE  " + Idle.format_duration(seconds)
		remaining.text = (
			"FULL" if seconds >= cap else "%s to full" % Idle.format_duration(cap - seconds + 59)
		)
		gold.get_meta(&"label").text = str(reward.gold)
		potions_chip.get_meta(&"label").text = str(reward.xp_potions)
		collect.disabled = not Idle.can_claim(save, balance, now)
		style.border_color = Palette.LINE if collect.disabled else Palette.GOOD
		orbit.queue_redraw()
	timer.timeout.connect(tick)
	tick.call()
	orbit.draw.connect(_draw_clock.bind(orbit, save, cap))
	return card


func _draw_clock(orbit: Control, save: PlayerSave, cap: int) -> void:
	var start := Vector2(10, orbit.size.y / 2)
	var end := Vector2(orbit.size.x - 10, start.y)
	var phase := Idle.seconds(save, GameState.catalog.balance, Clock.now()) / float(maxi(1, cap))
	var moon := start.lerp(end, phase)
	orbit.draw_line(start, end, Palette.LINE, 2)
	orbit.draw_line(start, moon, Palette.GOLD, 2)
	for i in 9:
		var point := start.lerp(end, i / 8.0)
		orbit.draw_circle(point, 3, Palette.GOLD if i / 8.0 <= phase else Palette.MUTED)
	orbit.draw_circle(moon, 10, Color(Palette.GOLD, 0.18))
	orbit.draw_circle(moon, 7, Palette.GOLD, true, -1, true)
	if phase < 1:
		orbit.draw_circle(moon + Vector2(3, -2), 6, Palette.PANEL, true, -1, true)


func _collect_idle() -> void:
	if not Idle.claim(GameState.save, GameState.catalog.balance, Clock.now()).is_empty():
		GameState.commit()


func _open_troop(id: StringName) -> void:
	GameState.pending_troop_id = id
	GameState.change_screen(TROOPS)


func _scout(stage: StageData) -> void:
	GameState.pending_stage_preview = stage
	GameState.change_screen(LINKS[0][1])


func _fight_next(stage: StageData) -> void:
	GameState.pending_stage = stage
	GameState.change_screen(BATTLE)
