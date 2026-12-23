extends Screen
## The chapter: fight a stage on the battle screen, or Repeat cleared stages instantly.

const REPEAT_COUNTS: Array[int] = [5, 10]

var chapter_index := -1

var _tabs: HBoxContainer
var _gear_filter: OptionButton
var _banner_slot: VBoxContainer
var _scroll: ScrollContainer
var _list: VBoxContainer
var _repeat_label: Label
var _stop_button: Button
var _results: AcceptDialog
var _recruits: AcceptDialog
var _preview: AcceptDialog
var _troop_preview: AcceptDialog
var _preview_stage: StageData
var _preview_from_recruits := false
var _repeating := false
var _stop_requested := false
var _did_initial_scroll := false


func _title() -> String:
	return "Stages"


func _ready() -> void:
	_results = AcceptDialog.new()
	_results.title = "Repeat results"
	_results.ok_button_text = "Collect"
	_results.min_size = Vector2i(580, 0)
	add_child(_results)
	_recruits = AcceptDialog.new()
	_recruits.name = "CampaignRecruits"
	_recruits.title = "Campaign recruits"
	_recruits.ok_button_text = "Close"
	_recruits.min_size = Vector2i(680, 460)
	add_child(_recruits)
	_preview = AcceptDialog.new()
	_preview.title = "Stage preview"
	_preview.ok_button_text = "Close"
	_preview.min_size = Vector2i(720, 0)
	_preview.add_button("Suggest Team", false, "suggest")
	var start_fight_btn := _preview.add_button("Start Fight", false, "fight")
	start_fight_btn.theme_type_variation = &"AccentButton"
	_preview.custom_action.connect(_on_preview_action)
	_preview.confirmed.connect(_return_to_recruits)
	_preview.canceled.connect(_return_to_recruits)
	add_child(_preview)
	_troop_preview = AcceptDialog.new()
	_troop_preview.name = "BossTroopPreview"
	_troop_preview.title = "Recruitable Troop"
	_troop_preview.ok_button_text = "Close"
	_troop_preview.visibility_changed.connect(
		func() -> void:
			if not _troop_preview.visible:
				_preview.show.call_deferred()
	)
	add_child(_troop_preview)
	super()
	var source := GameState.pending_stage_preview
	GameState.pending_stage_preview = null
	if source:
		preview(source)


func _backdrop_glow() -> Color:
	return Color("3a4c8c")


func refresh() -> void:
	if not _list:
		_build_layout()
	var save := GameState.save
	var catalog := GameState.catalog
	var frontier := _frontier_stage_index(save, catalog)
	var source := GameState.pending_stage_preview
	if chapter_index < 0 or chapter_index >= catalog.chapters.size():
		chapter_index = _chapter_for_stage(
			catalog, catalog.stages.find(source) if source else frontier
		)
	_refresh_tabs(save, catalog)
	clear(_list)
	var can_fight := StageFlow.has_team(save) and not _repeating
	if not StageFlow.has_team(save):
		_list.add_child(label("Set up a team first (Hub → Team).", 18, Palette.WARN))
	var chapter := catalog.chapters[chapter_index]
	apply_chapter_sky(_backdrop, chapter, 0.58, Vector2(0.75, 0.25))
	_refresh_chapter_banner(save, chapter)
	var chapter_stages := chapter.stages
	var gear: GearData = _gear_filter.get_selected_metadata()
	if gear:
		var sources := catalog.gear_sources(gear.id)
		chapter_stages = chapter_stages.filter(
			func(stage: StageData) -> bool: return sources.has(stage)
		)
		if chapter_stages.is_empty():
			var empty := label(
				"No stages in this chapter drop %s." % gear.display_name, 18, Palette.MUTED
			)
			empty.name = "NoGearSources"
			_list.add_child(empty)
	var initial_row: Control = null
	for stage in chapter_stages:
		var i := catalog.stages.find(stage)
		var unlocked := StageFlow.is_unlocked(save, catalog.stages, i)
		var cleared := save.cleared.has(stage.id)
		var is_next := i == frontier and unlocked and not cleared
		var chance := -1.0
		# Only the next stage: an estimate costs ~70 ms, and it is the fight-or-upgrade question.
		if is_next and StageFlow.has_team(save):
			chance = StageFlow.win_chance(save, stage, catalog)
		var row := _stage_row(stage, unlocked, cleared, is_next, can_fight, chance)
		_list.add_child(row)
		if stage == source or (not source and is_next):
			initial_row = row
	if not _did_initial_scroll and initial_row:
		_did_initial_scroll = true
		call_deferred("_scroll_to_row", initial_row)


func select_chapter(index: int) -> void:
	chapter_index = clampi(index, 0, GameState.catalog.chapters.size() - 1)
	if _scroll:
		_scroll.scroll_vertical = 0
	refresh()


func _frontier_stage_index(save: PlayerSave, catalog: Catalog) -> int:
	for i in catalog.stages.size():
		var stage := catalog.stages[i]
		if StageFlow.is_unlocked(save, catalog.stages, i) and not save.cleared.has(stage.id):
			return i
	return maxi(0, catalog.stages.size() - 1)


func _chapter_for_stage(catalog: Catalog, stage_index: int) -> int:
	if catalog.stages.is_empty():
		return 0
	var target := catalog.stages[clampi(stage_index, 0, catalog.stages.size() - 1)]
	for c in catalog.chapters.size():
		if catalog.chapters[c].stages.has(target):
			return c
	return 0


func _refresh_tabs(save: PlayerSave, catalog: Catalog) -> void:
	clear(_tabs)
	var group := ButtonGroup.new()
	for i in catalog.chapters.size():
		var chapter := catalog.chapters[i]
		var cleared_count := 0
		for stage in chapter.stages:
			if save.cleared.has(stage.id):
				cleared_count += 1
		var text := "%s (%d/%d)" % [chapter.display_name, cleared_count, chapter.stages.size()]
		var tab_button := button(text, select_chapter.bind(i))
		tab_button.toggle_mode = true
		tab_button.button_group = group
		tab_button.button_pressed = i == chapter_index
		tab_button.custom_minimum_size.y = 40
		_tabs.add_child(tab_button)


func _scroll_to_row(row: Control) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_instance_valid(row) or not is_instance_valid(_scroll):
		return
	_scroll.scroll_vertical = maxi(0, int(row.position.y) - 8)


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
	if stage.is_boss and stage.boss_troop:
		var boss_pic := PanelContainer.new()
		boss_pic.name = "BossRowPortrait"
		boss_pic.custom_minimum_size = Vector2(52, 52)
		boss_pic.size_flags_vertical = SIZE_SHRINK_CENTER
		boss_pic.tooltip_text = "Boss · %s" % stage.boss_troop.display_name
		var pic_style := Palette.panel_style(
			Palette.INK, Palette.rarity(stage.boss_troop.rarity), 10
		)
		pic_style.set_border_width_all(2)
		pic_style.set_content_margin_all(1)
		pic_style.shadow_size = 0
		boss_pic.add_theme_stylebox_override("panel", pic_style)
		boss_pic.add_child(portrait(stage.boss_troop))
		row.add_child(boss_pic)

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
		var odds := chip_panel(
			&"atk", "Win ~%d%%" % (roundi(chance * 20.0) * 5), 15, odds_color(chance)
		)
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
	if stage.is_boss and stage.boss_troop:
		var boss := chip_panel(
			&"skull", "BOSS  %s" % stage.boss_troop.display_name, 15, Palette.BAD
		)
		boss.size_flags_vertical = SIZE_SHRINK_CENTER
		sub.add_child(boss)
		if not GameState.save.troops.has(stage.boss_troop.id):
			var recruit := chip_panel(&"star", "Recruit on 1st clear", 14, Palette.GOLD)
			recruit.size_flags_vertical = SIZE_SHRINK_CENTER
			sub.add_child(recruit)
	row.add_child(MedalView.pips(stage))
	if cleared:
		row.add_child(_state_icon(&"check", Palette.GOOD))
	elif not unlocked:
		row.add_child(_state_icon(&"lock", Palette.MUTED))

	var preview_button := button("Preview", preview.bind(stage))
	preview_button.custom_minimum_size = Vector2(84, 44)
	preview_button.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(preview_button)
	var fight_button := button("Fight", fight.bind(stage), not (unlocked and can_fight))
	if is_next:
		fight_button.theme_type_variation = &"AccentButton"
	fight_button.custom_minimum_size = Vector2(90, 44)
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


func _refresh_chapter_banner(save: PlayerSave, chapter: ChapterData) -> void:
	clear(_banner_slot)
	if not chapter:
		return
	var accent := chapter.arena_glow.lightened(0.25)
	var frame := PanelContainer.new()
	frame.name = "ChapterBanner"
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var style := Palette.panel_style(Color(Palette.PANEL, 0.9), accent, 12, accent)
	style.border_width_top = 2
	style.set_content_margin_all(0)
	frame.add_theme_stylebox_override("panel", style)

	var bg := backdrop(chapter.arena_glow)
	apply_chapter_sky(bg, chapter, 0.82, Vector2(0.8, 0.35))
	frame.add_child(bg)

	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	frame.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	margin.add_child(row)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 4)
	row.add_child(left)
	left.add_child(heading(chapter.display_name, 24, Palette.GOLD))

	var cleared_count := 0
	var min_lv := 999
	var max_lv := 0
	var omen_count := 0
	var elite_count := 0
	var bosses: Array[StageData] = []
	for stage in chapter.stages:
		if save.cleared.has(stage.id):
			cleared_count += 1
		min_lv = mini(min_lv, stage.level)
		max_lv = maxi(max_lv, stage.level)
		if stage.omen:
			omen_count += 1
		if not stage.affixes.is_empty():
			elite_count += 1
		if stage.is_boss and stage.boss_troop:
			bosses.append(stage)

	var meta := HFlowContainer.new()
	meta.add_theme_constant_override("h_separation", 8)
	if min_lv <= max_lv:
		meta.add_child(label("Lv %d–%d" % [min_lv, max_lv], 14, Palette.TEXT))
	if omen_count > 0:
		meta.add_child(chip_panel(&"star", "%d Omen stages" % omen_count, 13, Palette.OMEN))
	if elite_count > 0:
		meta.add_child(chip_panel(&"atk", "%d Elite stages" % elite_count, 13, Palette.ELITE))
	left.add_child(meta)

	if not bosses.is_empty():
		var boss_row := HBoxContainer.new()
		boss_row.size_flags_vertical = SIZE_SHRINK_CENTER
		boss_row.add_theme_constant_override("separation", 6)
		var boss_lbl := label("Bosses", 13, Palette.MUTED)
		boss_lbl.size_flags_vertical = SIZE_SHRINK_CENTER
		boss_row.add_child(boss_lbl)
		for boss_stage in bosses:
			var pframe := PanelContainer.new()
			pframe.custom_minimum_size = Vector2(40, 40)
			pframe.tooltip_text = (
				"%s · %s" % [boss_stage.display_name, boss_stage.boss_troop.display_name]
			)
			var pstyle := Palette.panel_style(Palette.INK, Palette.BAD, 8)
			pstyle.set_border_width_all(2)
			pstyle.set_content_margin_all(1)
			pstyle.shadow_size = 0
			pframe.add_theme_stylebox_override("panel", pstyle)
			pframe.add_child(portrait(boss_stage.boss_troop))
			if save.cleared.has(boss_stage.id):
				pframe.modulate = Color(1, 1, 1, 0.55)
			boss_row.add_child(pframe)
		row.add_child(boss_row)

	var progress_col := VBoxContainer.new()
	progress_col.custom_minimum_size.x = 180
	progress_col.alignment = BoxContainer.ALIGNMENT_CENTER
	progress_col.add_theme_constant_override("separation", 4)
	row.add_child(progress_col)
	var pct_label := label(
		"%d / %d cleared" % [cleared_count, chapter.stages.size()],
		15,
		Palette.GOOD if cleared_count == chapter.stages.size() else Palette.TEXT
	)
	pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct_label.add_theme_font_override("font", Palette.BOLD_FONT)
	progress_col.add_child(pct_label)
	var bar := ProgressBar.new()
	bar.name = "ChapterBannerProgress"
	bar.custom_minimum_size.y = 8
	bar.show_percentage = false
	bar.max_value = maxi(1, chapter.stages.size())
	bar.value = cleared_count
	progress_col.add_child(bar)
	_banner_slot.add_child(frame)


func _build_layout() -> void:
	var controls := HFlowContainer.new()
	controls.add_theme_constant_override("h_separation", 12)
	content.add_child(controls)
	_tabs = HBoxContainer.new()
	_tabs.name = "ChapterTabs"
	_tabs.add_theme_constant_override("separation", 8)
	controls.add_child(_tabs)
	_gear_filter = OptionButton.new()
	_gear_filter.name = "GearDropFilter"
	_gear_filter.add_item("All gear drops")
	_gear_filter.tooltip_text = "Show stages that drop the selected piece of gear."
	var pieces := GameState.catalog.gear.values()
	pieces.sort_custom(
		func(a: GearData, b: GearData) -> bool: return a.display_name < b.display_name
	)
	for piece: GearData in pieces:
		_gear_filter.add_item(piece.display_name)
		_gear_filter.set_item_metadata(_gear_filter.item_count - 1, piece)
	_gear_filter.item_selected.connect(
		func(_index: int) -> void:
			_scroll.scroll_vertical = 0
			refresh()
	)
	controls.add_child(_gear_filter)
	controls.add_child(button("Campaign Recruits", show_recruits))
	_banner_slot = VBoxContainer.new()
	content.add_child(_banner_slot)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)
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


func show_recruits() -> void:
	clear(_recruits)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_recruits.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var save := GameState.save
	var catalog := GameState.catalog
	for i in catalog.stages.size():
		var stage := catalog.stages[i]
		var boss := stage.boss_troop
		if not boss:
			continue
		var row := HBoxContainer.new()
		row.name = stage.id
		row.add_theme_constant_override("separation", 10)
		var image := portrait(boss)
		image.custom_minimum_size = Vector2(64, 52)
		row.add_child(image)
		var details := VBoxContainer.new()
		details.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(details)
		details.add_child(label(boss.display_name, 19, Palette.rarity(boss.rarity)))
		details.add_child(label(stage.display_name, 15, Palette.MUTED))
		var owned: PlayerSave.OwnedTroop = save.troops.get(boss.id)
		var status := "Recruit on first clear"
		if owned:
			status = "Recruited"
			if stage.troop_shards > 0:
				status += (
					"  |  %d/%d shards (+%d per clear)"
					% [owned.boss_shards, catalog.balance.boss_shards_per_dupe, stage.troop_shards]
				)
		elif not StageFlow.is_unlocked(save, catalog.stages, i):
			status = "Locked  |  Recruit on first clear"
		details.add_child(label(status, 15, Palette.GOOD if owned else Palette.MUTED))
		var inspect := button("Preview Stage", _preview_recruit_stage.bind(stage))
		inspect.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(inspect)
		rows.add_child(panel(row))
	_recruits.popup_centered(_recruits.min_size)


func _preview_recruit_stage(stage: StageData) -> void:
	_recruits.hide()
	preview(stage, true)


func _return_to_recruits() -> void:
	if _preview_from_recruits:
		_recruits.popup_centered.call_deferred(_recruits.min_size)


func preview(stage: StageData, from_recruits := false) -> void:
	_preview_stage = stage
	_preview_from_recruits = from_recruits
	_preview.ok_button_text = "Back to Recruits" if from_recruits else "Close"
	_preview.title = "Preview · %s" % stage.display_name
	clear(_preview)
	var save := GameState.save
	var catalog := GameState.catalog
	var balance := catalog.balance
	var idx := catalog.stages.find(stage)
	var unlocked := StageFlow.is_unlocked(save, catalog.stages, idx)
	var cleared := save.cleared.has(stage.id)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(680, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_preview.add_child(scroll)
	var box := VBoxContainer.new()
	box.name = "PreviewBox"
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)

	var meta := HFlowContainer.new()
	meta.add_theme_constant_override("h_separation", 8)
	meta.add_theme_constant_override("v_separation", 6)
	meta.add_child(chip_panel(&"atk", "Enemy Lv %d" % stage.level, 16))
	if stage.is_boss and stage.boss_troop:
		meta.add_child(
			chip_panel(&"skull", "BOSS  %s" % stage.boss_troop.display_name, 16, Palette.BAD)
		)
	var team := StageFlow.player_team(save, catalog)
	var enemies := StageFlow.enemy_team(stage, balance)
	var good := 0
	var bad := 0
	for enemy in enemies:
		if enemy:
			var versus := StageFlow.matchup(team, enemy, balance)
			good += versus.strong.size()
			bad += versus.threatened.size()
	if StageFlow.has_team(save):
		var tone := Palette.GOOD if good > bad else (Palette.BAD if bad > good else Palette.MUTED)
		var summary := chip_panel(&"check", "Matchups: %d good · %d bad" % [good, bad], 16, tone)
		summary.name = "MatchupSummary"
		summary.tooltip_text = (
			"Element matchups between your team and these enemies.\n"
			+ "Good: one of your troops hits an enemy for extra damage.\n"
			+ "Bad: an enemy hits one of your troops for extra damage."
		)
		meta.add_child(summary)
	if cleared:
		meta.add_child(chip_panel(&"check", "Cleared", 16, Palette.GOOD))
	elif not unlocked:
		meta.add_child(chip_panel(&"lock", "Locked", 16, Palette.MUTED))
	box.add_child(meta)

	if stage.omen:
		var omen_box := VBoxContainer.new()
		omen_box.add_theme_constant_override("separation", 4)
		omen_box.add_child(heading("Omen · %s" % stage.omen.display_name, 20, Palette.OMEN))
		var omen_text := label(SkillText.omen(stage.omen), 15, Palette.TEXT)
		omen_text.autowrap_mode = TextServer.AUTOWRAP_WORD
		omen_box.add_child(omen_text)
		box.add_child(panel(omen_box, Palette.OMEN))

	box.add_child(MedalView.checklist(stage))
	if stage.is_boss and stage.boss_troop:
		box.add_child(_boss_spotlight(stage, save, balance))

	var formation_box := VBoxContainer.new()
	formation_box.add_theme_constant_override("separation", 8)
	formation_box.add_child(heading("Enemy Formation", 20))
	for slot in enemies.size():
		var enemy := enemies[slot]
		if not enemy:
			continue
		var affix: AffixData = stage.affixes[slot] if slot < stage.affixes.size() else null
		var is_stage_boss := stage.is_boss and stage.boss_troop == enemy
		var border_color := (
			Palette.ELITE
			if affix
			else (Palette.BAD if is_stage_boss else Palette.rarity(enemy.rarity))
		)
		var card_row := HBoxContainer.new()
		card_row.add_theme_constant_override("separation", 12)
		var pframe := PanelContainer.new()
		pframe.name = "EnemyPortrait"
		pframe.custom_minimum_size = Vector2(68, 76)
		pframe.size_flags_vertical = SIZE_SHRINK_BEGIN
		var pstyle := Palette.panel_style(Palette.INK, border_color, 8)
		pstyle.set_border_width_all(2)
		pstyle.set_content_margin_all(2)
		pstyle.shadow_size = 0
		pframe.add_theme_stylebox_override("panel", pstyle)
		pframe.add_child(portrait(enemy))
		card_row.add_child(pframe)

		var card_box := VBoxContainer.new()
		card_box.size_flags_horizontal = SIZE_EXPAND_FILL
		card_box.add_theme_constant_override("separation", 4)
		card_row.add_child(card_box)
		var top := HFlowContainer.new()
		top.add_theme_constant_override("h_separation", 8)
		top.add_child(label("[%s]" % SLOT_NAMES[slot], 15, Palette.GOLD))
		var name_lbl := label(enemy.display_name, 17, Palette.rarity(enemy.rarity))
		name_lbl.add_theme_font_override("font", Palette.BOLD_FONT)
		top.add_child(name_lbl)
		top.add_child(chip_panel(enemy.element, String(enemy.element).capitalize(), 14))
		top.add_child(chip_panel(ROLE_ICONS[enemy.role], String(enemy.role).capitalize(), 14))
		top.add_child(chip_panel(enemy.family, family_name(enemy.family), 14))
		if is_stage_boss:
			top.add_child(chip_panel(&"skull", "BOSS", 14, Palette.BAD))
		if affix:
			top.add_child(chip_panel(&"atk", "ELITE · %s" % affix.display_name, 14, Palette.ELITE))
		card_box.add_child(top)
		if affix:
			var affix_lbl := label(SkillText.affix(affix), 14, Palette.ELITE.lightened(0.2))
			affix_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
			card_box.add_child(affix_lbl)
		_add_matchup_lines(card_box, StageFlow.matchup(team, enemy, balance))
		for skill_info: Array in [
			["Skill 1", enemy.skill_1],
			["Skill 2", enemy.skill_2],
			["Passive", enemy.passive],
		]:
			var sk: SkillData = skill_info[1]
			if not sk:
				continue
			var cd := " (CD %d)" % sk.cooldown if sk.cooldown > 0 else ""
			var sk_lbl := label(
				"%s · %s%s: %s" % [skill_info[0], sk.display_name, cd, SkillText.describe(sk)],
				14,
				Palette.MUTED
			)
			sk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
			card_box.add_child(sk_lbl)
		formation_box.add_child(
			panel(
				card_row,
				Palette.ELITE if affix else (Palette.BAD if is_stage_boss else Color.TRANSPARENT)
			)
		)
	box.add_child(formation_box)

	var drops_box := VBoxContainer.new()
	drops_box.add_theme_constant_override("separation", 6)
	drops_box.add_child(heading("Drops & Rewards", 20))
	var base_chips := HFlowContainer.new()
	base_chips.add_theme_constant_override("h_separation", 8)
	base_chips.add_theme_constant_override("v_separation", 6)
	if stage.gold:
		base_chips.add_child(chip_panel(&"gold", "+%d Gold" % stage.gold, 15))
	if stage.crystals:
		base_chips.add_child(chip_panel(&"crystals", "+%d Crystals" % stage.crystals, 15))
	if stage.xp_potions:
		base_chips.add_child(chip_panel(&"xp_potions", "+%d XP potions" % stage.xp_potions, 15))
	if stage.universal_shards:
		base_chips.add_child(
			chip_panel(&"universal_shards", "+%d Universal shards" % stage.universal_shards, 15)
		)
	if stage.troop_shards and stage.boss_troop:
		base_chips.add_child(
			chip_panel(
				&"star", "+%d %s shards" % [stage.troop_shards, stage.boss_troop.display_name], 15
			)
		)
	drops_box.add_child(base_chips)
	if (
		not cleared
		and (stage.first_clear_crystals > 0 or stage.boss_troop or not stage.gear_drops.is_empty())
	):
		var first_parts := PackedStringArray()
		if stage.first_clear_crystals > 0:
			first_parts.append("+%d Crystals" % stage.first_clear_crystals)
		if stage.boss_troop:
			first_parts.append("Unlock %s" % stage.boss_troop.display_name)
		if not stage.gear_drops.is_empty():
			first_parts.append("Guaranteed gear drop")
		var first_lbl := label("First clear: " + ", ".join(first_parts), 15, Palette.GOLD)
		first_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		drops_box.add_child(first_lbl)
	if not stage.gear_drops.is_empty():
		var pct := roundi(balance.gear_repeat_chance * 100.0)
		drops_box.add_child(label("Gear drops (%d%% on repeat):" % pct, 15, Palette.MUTED))
		for piece: GearData in stage.gear_drops:
			var set_tag := " [%s]" % piece.gear_set.display_name if piece.gear_set else ""
			var piece_lbl := label(
				(
					"• %s%s (T%d %s)  ·  %s"
					% [
						piece.display_name,
						set_tag,
						piece.tier,
						String(piece.slot).capitalize(),
						gear_stats(piece),
					]
				),
				15,
				Palette.TEXT
			)
			piece_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
			drops_box.add_child(piece_lbl)
	box.add_child(panel(drops_box))

	var start_btn: Button = null
	for child in _preview.find_children("*", "Button", true, false):
		var btn := child as Button
		if btn and btn.text == "Start Fight":
			btn.disabled = not (unlocked and StageFlow.has_team(save) and not _repeating)
			start_btn = btn
	_preview.popup_centered()
	if start_btn and not start_btn.disabled:
		start_btn.grab_focus.call_deferred()


## Highlights a boss stage's signature foe and previews them as a recruitable ally troop.
func _boss_spotlight(stage: StageData, save: PlayerSave, balance: BalanceData) -> PanelContainer:
	var boss := stage.boss_troop
	var owned := save.troops.has(boss.id)
	var rarity_color := Palette.rarity(boss.rarity)
	var row := HBoxContainer.new()
	row.name = "BossSpotlight"
	row.add_theme_constant_override("separation", 16)

	var card := TroopCard.new()
	card.name = "BossRecruitCard"
	card.setup_troop(boss, boss.base_stats, 1, 0, balance.max_stars)
	card.clickable = true
	card.tooltip_text = "Click to inspect %s as a recruitable troop." % boss.display_name
	card.pressed.connect(inspect_boss_troop.bind(boss))
	card.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(card)

	var details := VBoxContainer.new()
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 6)
	row.add_child(details)

	var header := HFlowContainer.new()
	header.add_theme_constant_override("h_separation", 8)
	header.add_theme_constant_override("v_separation", 4)
	header.add_child(heading(boss.display_name, 22, rarity_color))
	var status_text := (
		"Recruited · +%d shards/clear" % stage.troop_shards if owned else "Recruit on first clear"
	)
	var status_chip := chip_panel(
		&"check" if owned else &"star", status_text, 14, Palette.GOOD if owned else Palette.GOLD
	)
	status_chip.name = "BossRecruitStatus"
	header.add_child(status_chip)
	details.add_child(header)

	var tags := HFlowContainer.new()
	tags.add_theme_constant_override("h_separation", 6)
	tags.add_theme_constant_override("v_separation", 4)
	tags.add_child(chip_panel(&"crystals", String(boss.rarity).capitalize(), 14, rarity_color))
	tags.add_child(chip_panel(boss.element, String(boss.element).capitalize(), 14))
	tags.add_child(chip_panel(ROLE_ICONS[boss.role], String(boss.role).capitalize(), 14))
	tags.add_child(chip_panel(boss.family, family_name(boss.family), 14))
	details.add_child(tags)

	var s := boss.base_stats
	var stats_line := label(
		"Recruitable Lv 1 stats · HP %d  ATK %d  DEF %d  SPD %d" % [s.hp, s.atk, s.def, s.spd],
		14,
		Palette.TEXT
	)
	stats_line.autowrap_mode = TextServer.AUTOWRAP_WORD
	details.add_child(stats_line)

	if boss.passive:
		var passive_line := label(
			"Passive · %s: %s" % [boss.passive.display_name, SkillText.describe(boss.passive)],
			14,
			Palette.MUTED
		)
		passive_line.autowrap_mode = TextServer.AUTOWRAP_WORD
		details.add_child(passive_line)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var inspect_btn := button("Inspect Recruitable Troop", inspect_boss_troop.bind(boss))
	inspect_btn.name = "InspectBossTroop"
	actions.add_child(inspect_btn)
	details.add_child(actions)

	var accent := rarity_color.lerp(Palette.BAD, 0.35)
	return panel(row, accent)


## Opens a full ally preview for a boss troop (showcase portrait, base stats and kit).
func inspect_boss_troop(troop: TroopData) -> void:
	clear(_troop_preview)
	_troop_preview.title = "Recruitable Boss · %s" % troop.display_name
	var is_owned := GameState.save.troops.has(troop.id)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(680, 480)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_troop_preview.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(box)
	var status := chip_panel(
		&"check" if is_owned else &"star",
		"Already Recruited" if is_owned else "Recruit on First Clear",
		15,
		Palette.GOOD if is_owned else Palette.GOLD
	)
	box.add_child(hero_header(troop, [status]))
	box.add_child(panel(stat_grid(troop.base_stats)))
	var skills := VBoxContainer.new()
	skills.add_theme_constant_override("separation", 6)
	skills.add_child(heading("Skills", 20))
	for skill: SkillData in [troop.skill_1, troop.skill_2, troop.passive]:
		if not skill:
			continue
		var kind := "Passive" if skill == troop.passive else "Cooldown %d" % skill.cooldown
		var srow := HBoxContainer.new()
		var sname := label(
			skill.display_name, 16, Palette.GOLD if skill == troop.passive else Palette.TEXT
		)
		sname.add_theme_font_override("font", Palette.BOLD_FONT)
		sname.size_flags_horizontal = SIZE_EXPAND_FILL
		srow.add_child(sname)
		srow.add_child(label(kind, 14, Palette.MUTED))
		skills.add_child(srow)
		var desc := label(SkillText.describe(skill), 14, Palette.MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD
		skills.add_child(desc)
	box.add_child(panel(skills))
	_preview.hide()
	_troop_preview.popup_centered()


## "Strong vs it", "Weak vs it" and "Hits hard" lines naming the player's troops.
func _add_matchup_lines(box: VBoxContainer, versus: Dictionary) -> void:
	for entry: Array in [
		["Strong vs it: ", versus.strong, Palette.GOOD],
		["Weak vs it: ", versus.weak, Palette.MUTED],
		["Hits hard: ", versus.threatened, Palette.BAD],
	]:
		if entry[1].is_empty():
			continue
		var names := PackedStringArray()
		for troop: TroopData in entry[1]:
			names.append(troop.display_name)
		var line := label(entry[0] + ", ".join(names), 14, entry[2])
		line.name = "Matchup"
		line.autowrap_mode = TextServer.AUTOWRAP_WORD
		box.add_child(line)


func _on_preview_action(action: StringName) -> void:
	if action == &"suggest" and _preview_stage:
		var target := _preview_stage
		_preview.hide()
		TeamSuggestion.offer(self, target, preview.bind(target, _preview_from_recruits))
		return
	if action == &"fight" and _preview_stage:
		var target := _preview_stage
		_preview.hide()
		fight(target)


func fight(stage: StageData) -> void:
	StoryPlayer.start_fight(self, stage)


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
		Missions.sync(GameState.save, Clock.today())
		var gained := StageFlow.resolve(save, stage, won, GameState.catalog, GameState.rng)
		if not won:
			lost = true
			GameState.commit()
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
	for row: Array in rows:
		if row[1]:
			chips.add_child(chip_panel(row[0], "+%d %s" % [row[1], row[2]], 20))
	if not totals.gear.is_empty():
		var counts := {}
		var order: Array[StringName] = []
		for gear_id: StringName in totals.gear:
			if not counts.has(gear_id):
				order.append(gear_id)
				counts[gear_id] = 0
			counts[gear_id] += 1
		var gear_box := VBoxContainer.new()
		gear_box.name = "GearDropsBox"
		gear_box.add_theme_constant_override("separation", 6)
		var gear_head := label("Gear dropped (%d):" % totals.gear.size(), 16, Palette.GOLD)
		gear_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gear_box.add_child(gear_head)
		var gear_chips := HFlowContainer.new()
		gear_chips.alignment = FlowContainer.ALIGNMENT_CENTER
		gear_chips.add_theme_constant_override("h_separation", 8)
		gear_chips.add_theme_constant_override("v_separation", 8)
		for gear_id: StringName in order:
			var piece: GearData = GameState.catalog.gear[gear_id]
			var count: int = counts[gear_id]
			var suffix := " ×%d" % count if count > 1 else ""
			var chip := chip_panel(
				SLOT_ICONS.get(piece.slot, &"def"), "%s%s" % [piece.display_name, suffix], 17
			)
			chip.tooltip_text = (
				"T%d %s · %s" % [piece.tier, String(piece.slot).capitalize(), gear_stats(piece)]
			)
			gear_chips.add_child(chip)
		gear_box.add_child(gear_chips)
		box.add_child(gear_box)
	if chips.get_child_count() == 0 and totals.gear.is_empty():
		box.add_child(label("No rewards.", 18, Palette.MUTED))
	_results.popup_centered()
