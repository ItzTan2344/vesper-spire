extends Screen
## A chapter as a road of stages, with the picked stage in the side panel: fight it, or Repeat it
## instantly once cleared. The Chapters view shows every chapter as a stained-glass window.

const SIDE_WIDTH := 375.0

var chapter_index := -1

## The stage chosen by the player, or null to follow the next stage.
var _picked: StageData
var _showing_window := false
var _title_label: Label
var _cleared_label: Label
var _road: RoadMap
var _side: Panel
var _road_view: HBoxContainer
var _small_window: RoseWindow
var _gear_filter: OptionButton
var _no_sources: Label
var _panel: StagePanel
var _window_view: HBoxContainer
var _window: RoseWindow
var _window_info: VBoxContainer
var _results: AcceptDialog
var _recruits: AcceptDialog
var _preview: AcceptDialog
var _troop_preview: AcceptDialog
var _preview_stage: StageData
var _preview_from_recruits := false
var _repeating := false
var _stop_requested := false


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
		return
	if not _panel.fight_button.disabled:
		_panel.fight_button.grab_focus()


func _backdrop_glow() -> Color:
	return Color("3a4c8c")


func refresh() -> void:
	if not _road:
		_build_layout()
	var save := GameState.save
	var catalog := GameState.catalog
	var frontier := _frontier_stage_index(save, catalog)
	if GameState.pending_stage_preview:
		_picked = GameState.pending_stage_preview
	if chapter_index < 0 or chapter_index >= catalog.chapters.size():
		chapter_index = _chapter_for_stage(
			catalog, catalog.stages.find(_picked) if _picked else frontier
		)
	var chapter := catalog.chapters[chapter_index]
	apply_menu_sky(_backdrop, chapter, 0.58, Vector2(0.75, 0.25))
	_title_label.text = "Chapters" if _showing_window else chapter.display_name
	_cleared_label.text = "%d of %d cleared" % [_cleared_count(chapter), chapter.stages.size()]
	_cleared_label.visible = not _showing_window
	_backdrop.visible = _showing_window
	_road.visible = not _showing_window
	_side.visible = not _showing_window
	_road_view.visible = not _showing_window
	_window_view.visible = _showing_window
	if _showing_window:
		for part in ["bottom_color", "ridge_color"]:
			(_backdrop.material as ShaderMaterial).set_shader_parameter(part, Palette.PANEL)
		_refresh_window(chapter)
		return
	var gear: GearData = _gear_filter.get_selected_metadata()
	var sources: Array[StageData] = []
	if gear:
		var all_sources := catalog.gear_sources(gear.id)
		sources = chapter.stages.filter(
			func(stage: StageData) -> bool: return all_sources.has(stage)
		)
		_no_sources.text = "No stages in this chapter drop %s." % gear.display_name
	_no_sources.visible = gear and sources.is_empty()
	_road.show_chapter(chapter, sources, gear != null)
	_small_window.show_chapter(chapter)
	_refresh_panel()


func select_chapter(index: int) -> void:
	chapter_index = clampi(index, 0, GameState.catalog.chapters.size() - 1)
	_picked = null
	refresh()


## Swaps the road for the stained-glass chapter windows, or back.
func show_chapters(on := true) -> void:
	_showing_window = on
	refresh()


## Shows `stage` in the side panel.
func pick_stage(stage: StageData) -> void:
	_picked = stage
	if _showing_window:
		show_chapters(false)
	else:
		_refresh_panel()


func _refresh_panel() -> void:
	var stage := picked_stage()
	_road.pick(stage)
	_panel.show_stage(stage, _repeating)


func picked_stage() -> StageData:
	var stages := GameState.catalog.chapters[chapter_index].stages
	if _picked and stages.has(_picked):
		return _picked
	for stage in stages:
		if StageGlass.state(stage) == &"next":
			return stage
	return stages.back() if StageGlass.state(stages.back()) == &"cleared" else stages[0]


func _cleared_count(chapter: ChapterData) -> int:
	return chapter.stages.reduce(
		func(sum: int, stage: StageData) -> int:
			return sum + int(GameState.save.cleared.has(stage.id)),
		0
	)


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


func _build_layout() -> void:
	# The road lies behind the whole screen, so the empty containers over it let clicks through.
	var column := content.get_parent() as Control
	for node: Control in [column.get_parent(), column, content, top_bar]:
		node.mouse_filter = MOUSE_FILTER_IGNORE
	_title_label = top_bar.get_child(0)
	_cleared_label = label("", 18, Palette.GOLD)
	_cleared_label.name = "ChapterCleared"
	_cleared_label.add_theme_font_override("font", Palette.BOLD_FONT)
	top_bar.add_child(_cleared_label)
	top_bar.move_child(_cleared_label, 1)

	_road = RoadMap.new()
	_road.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_road.offset_left = SideMenu.WIDTH
	_road.offset_right = -SIDE_WIDTH
	_road.stage_picked.connect(pick_stage)
	add_child(_road)
	move_child(_road, 1)
	_side = add_side_panel(SIDE_WIDTH)
	move_child(_side, 2)

	_road_view = HBoxContainer.new()
	_road_view.mouse_filter = MOUSE_FILTER_IGNORE
	_road_view.size_flags_vertical = SIZE_EXPAND_FILL
	_road_view.add_theme_constant_override("separation", 48)
	content.add_child(_road_view)
	_road_view.add_child(_build_road_controls())
	_panel = StagePanel.new()
	_panel.custom_minimum_size.x = SIDE_WIDTH - 48
	_panel.fight_pressed.connect(fight)
	_panel.preview_pressed.connect(preview)
	_panel.suggest_pressed.connect(
		func(stage: StageData) -> void: TeamSuggestion.offer(self, stage)
	)
	_panel.repeat_pressed.connect(repeat)
	_panel.stop_pressed.connect(stop)
	_road_view.add_child(_panel)

	_window_view = HBoxContainer.new()
	_window_view.name = "ChapterWindows"
	_window_view.size_flags_vertical = SIZE_EXPAND_FILL
	_window_view.add_theme_constant_override("separation", 40)
	content.add_child(_window_view)
	_window = RoseWindow.new()
	_window.size_flags_horizontal = SIZE_EXPAND_FILL
	_window.stage_picked.connect(pick_stage)
	_window_view.add_child(_window)
	_window_info = VBoxContainer.new()
	_window_info.custom_minimum_size.x = 480
	_window_info.add_theme_constant_override("separation", 12)
	_window_view.add_child(_window_info)


## The chapter link, gear filter and recruit list along the bottom of the road.
func _build_road_controls() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_END
	_no_sources = label("", 17, Palette.TEXT)
	_no_sources.name = "NoGearSources"
	_no_sources.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_no_sources)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_small_window = RoseWindow.new()
	_small_window.custom_minimum_size = Vector2(52, 52)
	row.add_child(_small_window)
	row.add_child(button("Chapters", show_chapters))
	var spacer := Control.new()
	spacer.mouse_filter = MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(spacer)
	_gear_filter = OptionButton.new()
	_gear_filter.name = "GearDropFilter"
	_gear_filter.add_item("All gear drops")
	_gear_filter.tooltip_text = "Light up the stages that drop the selected piece of gear."
	var pieces := GameState.catalog.gear.values()
	pieces.sort_custom(
		func(a: GearData, b: GearData) -> bool: return a.display_name < b.display_name
	)
	for piece: GearData in pieces:
		_gear_filter.add_item(piece.display_name)
		_gear_filter.set_item_metadata(_gear_filter.item_count - 1, piece)
	_gear_filter.item_selected.connect(func(_index: int) -> void: refresh())
	row.add_child(_gear_filter)
	row.add_child(button("Campaign Recruits", show_recruits))
	for control: Control in row.get_children():
		control.size_flags_vertical = SIZE_SHRINK_CENTER
	return box


func _refresh_window(chapter: ChapterData) -> void:
	_window.show_chapter(chapter, true)
	clear(_window_info)
	_window_info.add_child(heading(_short_name(chapter), 34, Palette.TEXT))
	var lit := _cleared_count(chapter)
	var progress := "%d of %d panes lit." % [lit, chapter.stages.size()]
	if lit < chapter.stages.size():
		progress += " Clear a stage to light its pane."
	_window_info.add_child(label(progress, 18))
	var facts := HFlowContainer.new()
	facts.add_theme_constant_override("h_separation", 8)
	_window_info.add_child(facts)
	var levels := chapter.stages.map(func(stage: StageData) -> int: return stage.level)
	facts.add_child(chip_panel(&"up", "Level %d to %d" % [levels.min(), levels.max()], 15))
	var omens := chapter.stages.filter(func(s: StageData) -> bool: return s.omen != null).size()
	if omens:
		facts.add_child(chip_panel(&"star", "%d omen stages" % omens, 15, Palette.OMEN))
	var elites := chapter.stages.filter(_has_elite).size()
	if elites:
		facts.add_child(chip_panel(&"atk", "%d elite stages" % elites, 15, Palette.ELITE))
	var next := picked_stage()
	var go_text := "Show the road"
	if StageGlass.state(next) == &"next":
		go_text = "Continue at %d" % (chapter.stages.find(next) + 1)
	var go := accent_button(go_text, show_chapters.bind(false))
	go.name = "ShowRoad"
	go.custom_minimum_size = Vector2(240, 54)
	go.size_flags_horizontal = SIZE_SHRINK_BEGIN
	_window_info.add_child(go)
	var spacer := Control.new()
	spacer.size_flags_vertical = SIZE_EXPAND_FILL
	_window_info.add_child(spacer)
	for i in GameState.catalog.chapters.size():
		if i != chapter_index:
			_window_info.add_child(_chapter_link(i))


static func _has_elite(stage: StageData) -> bool:
	return stage.affixes.any(func(affix: AffixData) -> bool: return affix != null)


static func _short_name(chapter: ChapterData) -> String:
	return chapter.display_name.split(": ")[-1]


## A small window that swaps with the large one when clicked.
func _chapter_link(index: int) -> Button:
	var chapters := GameState.catalog.chapters
	var chapter := chapters[index]
	var link := button("", select_chapter.bind(index))
	link.name = "Chapter%d" % (index + 1)
	link.custom_minimum_size.y = 104
	link.tooltip_text = "Show %s" % _short_name(chapter)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 4)
	row.offset_left = 10
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	link.add_child(row)
	var picture := RoseWindow.new()
	picture.custom_minimum_size.x = 94
	picture.show_chapter(chapter)
	row.add_child(picture)
	var text := VBoxContainer.new()
	text.mouse_filter = MOUSE_FILTER_IGNORE
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(heading(_short_name(chapter), 25, Palette.TEXT))
	var status := "%d of %d cleared" % [_cleared_count(chapter), chapter.stages.size()]
	if StageGlass.state(chapter.stages[0]) == &"locked":
		var gate: StageData = chapters[index - 1].stages.back()
		status = "Opens after chapter %d" % index
		if StageGlass.state(chapters[index - 1].stages[0]) != &"locked":
			status = "Beat %s to open" % gate.display_name.split(" ", false, 1)[-1]
	text.add_child(label(status, 16, Palette.MUTED))
	return link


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
					"  |  %d/%d shards (+%d per win, %d wins a day)"
					% [
						owned.boss_shards,
						catalog.balance.boss_shards_per_dupe,
						stage.troop_shards,
						catalog.balance.shard_wins_per_day,
					]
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
	if stage.troop_shards or stage.universal_shards:
		drops_box.add_child(label(StagePanel.shard_limit_text(stage), 15, Palette.MUTED))
	if (
		not cleared
		and (stage.first_clear_crystals > 0 or stage.boss_troop or not stage.gear_drops.is_empty())
	):
		var first_parts := PackedStringArray()
		if stage.first_clear_crystals > 0:
			first_parts.append("+%d Crystals" % (stage.crystals + stage.first_clear_crystals))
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
	_panel.repeat_row.show()
	_panel.repeat_label.text = "%s: starting..." % stage.display_name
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
		_panel.repeat_label.text = "%s: %d wins..." % [stage.display_name, wins]
		GameState.commit()
	_repeating = false
	_panel.repeat_row.hide()
	_panel.repeat_label.text = "%s: %d wins." % [stage.display_name, wins]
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
