extends Screen
## Read-only reference of all game content: troops, gear, families and status effects,
## plus the player's lifetime records.
## Every troop shows from the start; owned ones are marked (Updates/003-index.md).

const TABS := [
	"Troops",
	"Gear",
	"Families",
	"Status effects",
	"Records",
	"Achievements",
	"History",
	"Chronicle"
]
const ACHIEVEMENTS_TAB := 5
const HISTORY_TAB := 6
const UNOWNED_FADE := Color(1, 1, 1, 0.45)
const RECORD_ICONS := {
	"Battles won": [&"atk", Palette.GOOD],
	"Battles lost": [&"skull", Palette.BAD],
	"Win rate": [&"check", Palette.GOLD],
	"Summons": [&"crystals", Color("7fd8ff")],
	"Troops collected": [&"star", Palette.GOLD],
	"Stages cleared": [&"atk", Palette.OMEN],
	"Stars earned": [&"star", Palette.WARN],
	"Highest level": [&"up", Palette.GOOD],
	"Gear owned": [&"def", Palette.TEXT],
}

## Troop cards built per frame, so opening the Troops tab never stalls a frame (3 visible rows).
const CARDS_PER_FRAME := 9

var tab := 0
var selected: StringName

var _troop_cards := {}
## The Troops tab page. Kept while switching tabs; rebuilt only when the save changes.
var _troops_page: Control
var _troop_grid: GridContainer
var _pending_cards: Array = []
var _troop_details_box: VBoxContainer
var _troop_details_scroll: ScrollContainer


func _title() -> String:
	return "Index"


func refresh() -> void:
	if _troops_page:
		_troops_page.queue_free()
	_troops_page = null
	_drop_pending_cards()
	_troop_cards.clear()
	_troop_details_box = null
	_troop_details_scroll = null
	_show_current_tab()


func _show_current_tab() -> void:
	for child in content.get_children():
		if child != _troops_page:
			content.remove_child(child)
			child.queue_free()
	if _troops_page:
		_troops_page.visible = tab == 0
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	content.add_child(tabs)
	content.move_child(tabs, 0)
	var group := ButtonGroup.new()
	for i in TABS.size():
		var tab_button := button(TABS[i], show_tab.bind(i))
		tab_button.toggle_mode = true
		tab_button.button_group = group
		tab_button.button_pressed = i == tab
		tab_button.custom_minimum_size.y = 42
		tabs.add_child(tab_button)
	match tab:
		0:
			if not _troops_page:
				_troops_tab()
		1:
			_gear_tab()
		2:
			_families_tab()
		3:
			_status_tab()
		4:
			_records_tab()
		5:
			_achievements_tab()
		6:
			IndexHistoryTab.build(content)
		7:
			IndexChronicleTab.build(content)


func _ready() -> void:
	if GameState.pending_index_tab >= 0 and GameState.pending_index_tab < TABS.size():
		tab = GameState.pending_index_tab
		GameState.pending_index_tab = -1
	elif Achievements.unseen(GameState.save, GameState.catalog):
		# Newly earned achievements open their tab first; the Hub badge points here.
		tab = ACHIEVEMENTS_TAB
	super()


func show_tab(index: int) -> void:
	tab = index
	_show_current_tab()


## Opens the Troops tab on troop `id`.
func show_troop(id: StringName) -> void:
	if _troops_page:
		select(id)
	else:
		selected = id
	show_tab(0)


func _troops_tab() -> void:
	var catalog := GameState.catalog
	var ids: Array = catalog.troops.keys()
	ids.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			var ra := TroopData.RARITIES.find(catalog.troops[a].rarity)
			var rb := TroopData.RARITIES.find(catalog.troops[b].rarity)
			return ra > rb or (ra == rb and String(a) < String(b))
	)
	if not selected or not catalog.troops.has(selected):
		selected = ids[0]
	var owned := GameState.save.troops

	var split := HBoxContainer.new()
	split.size_flags_vertical = SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 20)
	content.add_child(split)
	_troops_page = split
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 500
	split.add_child(left)
	var count := ids.filter(func(id: StringName) -> bool: return owned.has(id)).size()
	var collected := label("%d / %d collected" % [count, ids.size()], 18, Palette.GOLD)
	collected.name = "Collected"
	left.add_child(collected)
	var list := _scroll(left)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	margin.add_child(grid)
	list.add_child(margin)

	_troop_details_box = VBoxContainer.new()
	_troop_details_box.size_flags_horizontal = SIZE_EXPAND_FILL
	_troop_details_box.add_theme_constant_override("separation", 12)
	_troop_details_scroll = _scroll(split)
	_troop_details_scroll.add_child(_troop_details_box)
	_troop_details(_troop_details_box, catalog.troops[selected], owned.has(selected))
	_troop_grid = grid
	_pending_cards = ids
	for id: StringName in ids:
		(catalog.troops[id] as TroopData).request_art()
	_build_troop_cards()


func _process(_delta: float) -> void:
	_build_troop_cards()


func _exit_tree() -> void:
	_drop_pending_cards()


## Claims portraits still loading for unbuilt cards, so no thread load is left orphaned.
func _drop_pending_cards() -> void:
	for id: StringName in _pending_cards:
		GameState.catalog.troops[id].get(&"art")
	_pending_cards = []


func _build_troop_cards() -> void:
	set_process(_troops_page != null and not _pending_cards.is_empty())
	if not is_processing():
		return
	var catalog := GameState.catalog
	for _i in mini(CARDS_PER_FRAME, _pending_cards.size()):
		var id: StringName = _pending_cards.pop_front()
		var card := TroopCard.new()
		var troop: TroopData = catalog.troops[id]
		card.setup_troop(troop, troop.base_stats, 1, 0, catalog.balance.max_stars)
		card.clickable = true
		card.selected = id == selected
		if not GameState.save.troops.has(id):
			card.modulate = UNOWNED_FADE
		card.pressed.connect(select.bind(id), CONNECT_DEFERRED)
		_troop_grid.add_child(card)
		_troop_cards[id] = card


func select(id: StringName) -> void:
	if _troops_page and GameState.catalog.troops.has(id):
		if _troop_cards.has(selected):
			(_troop_cards[selected] as TroopCard).selected = false
		var changed_selection := selected != id
		selected = id
		# Cards still being built pick up `selected` when they appear.
		if _troop_cards.has(id):
			(_troop_cards[id] as TroopCard).selected = true
		clear(_troop_details_box)
		_troop_details(
			_troop_details_box,
			GameState.catalog.troops[selected],
			GameState.save.troops.has(selected)
		)
		if changed_selection:
			_troop_details_scroll.set_deferred("scroll_vertical", 0)
		return
	selected = id
	refresh()


func _troop_details(box: VBoxContainer, troop: TroopData, is_owned: bool) -> void:
	var status := chip_panel(
		&"check" if is_owned else &"lock",
		"Owned" if is_owned else "Not owned yet",
		15,
		Palette.GOOD if is_owned else Palette.MUTED
	)
	status.name = "OwnedChip"
	box.add_child(hero_header(troop, [status], [], not is_owned))
	_add_recruitment_sources(box, troop)

	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	stats.add_child(heading("Base stats (Lv 1, 0★)", 22))
	stats.add_child(stat_grid(troop.base_stats))
	box.add_child(panel(stats))

	var skills := VBoxContainer.new()
	skills.add_theme_constant_override("separation", 6)
	skills.add_child(heading("Skills", 22))
	var list: Array[SkillData] = [troop.skill_1, troop.skill_2]
	for i in list.size():
		var row := _skill_entry(
			skills, "%d · %s" % [i + 1, list[i].display_name], list[i], Palette.TEXT
		)
		row.add_child(label("Cooldown %d" % list[i].cooldown, 16, Palette.MUTED))
	_skill_entry(skills, "Passive · %s" % troop.passive.display_name, troop.passive, Palette.GOLD)
	box.add_child(panel(skills))
	_add_beasts(box, troop)


## Each beast a summoner can call: its portrait, share of its master's stats, and skills.
func _add_beasts(box: VBoxContainer, troop: TroopData) -> void:
	if not troop.summons_beasts():
		return
	var section := VBoxContainer.new()
	section.name = "Beasts"
	section.add_theme_constant_override("separation", 14)
	section.add_child(heading("Beasts", 22))
	for beast in troop.skill_1.beasts:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		section.add_child(row)
		var frame := Control.new()
		frame.custom_minimum_size = Vector2(116, 85)
		frame.size_flags_vertical = SIZE_SHRINK_BEGIN
		var picture := portrait(beast)
		_fill_ignore(picture)
		frame.add_child(picture)
		row.add_child(frame)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(text)
		text.add_child(heading(beast.display_name, 19, Palette.element(beast.element)))
		var shares := "%d%% HP · %d%% ATK · %d%% DEF · %d%% SPD of its master"
		var values := [beast.hp_share, beast.atk_share, beast.def_share, beast.spd_share]
		text.add_child(
			label(shares % values.map(func(v: float) -> int: return roundi(v * 100)), 15)
		)
		_skill_entry(text, beast.basic.display_name, beast.basic, Palette.TEXT)
		if beast.passive:
			var passive_name := "Passive · %s" % beast.passive.display_name
			_skill_entry(text, passive_name, beast.passive, Palette.GOLD)
	box.add_child(panel(section))


func _add_recruitment_sources(box: VBoxContainer, troop: TroopData) -> void:
	var catalog := GameState.catalog
	var sources := HFlowContainer.new()
	if catalog.balance.starter_team.has(troop):
		sources.add_child(label("Starter troop", 16, Palette.MUTED))
	for banner in catalog.banners:
		if banner.pool.has(troop):
			sources.add_child(
				button(
					banner.display_name,
					GameState.change_screen.bind("res://scenes/summon/summon.tscn")
				)
			)
	for stage in catalog.stages:
		if stage.boss_troop == troop:
			sources.add_child(label("First clear", 16, Palette.MUTED))
			sources.add_child(button(stage.display_name, _open_stage_preview.bind(stage)))
	if sources.get_child_count() == 0:
		sources.free()
		return
	var section := VBoxContainer.new()
	section.add_child(heading("How to recruit", 22))
	section.add_child(sources)
	box.add_child(panel(section))


## A skill name row followed by its description.
## Returns the name row, so callers can add to it.
func _skill_entry(
	box: VBoxContainer, title: String, skill: SkillData, color: Color
) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var name_label := label(title, 18, color)
	name_label.add_theme_font_override("font", Palette.BOLD_FONT)
	name_label.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(name_label)
	box.add_child(row)
	var text := label(SkillText.describe(skill), 16, Palette.MUTED)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(text)
	return row


func _gear_tab() -> void:
	var catalog := GameState.catalog
	var pieces: Array = catalog.gear.values()
	pieces.sort_custom(
		func(a: GearData, b: GearData) -> bool:
			var sa := SLOTS.find(a.slot)
			var sb := SLOTS.find(b.slot)
			return sa < sb or (sa == sb and a.tier < b.tier)
	)
	var copies := {}
	for gear_id: StringName in GameState.save.gear.values():
		copies[gear_id] = copies.get(gear_id, 0) + 1
	var grid := GridContainer.new()
	grid.columns = 4  # one row per slot, one column per tier
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_scroll(content).add_child(grid)
	for piece: GearData in pieces:
		var card := _gear_card(piece, copies.get(piece.id, 0))
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		grid.add_child(card)


func _gear_card(piece: GearData, owned: int) -> PanelContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 8)
	title.add_child(GameIcon.make(SLOT_ICONS[piece.slot], 26))
	var piece_name := heading(piece.display_name, 20, Palette.TEXT)
	piece_name.size_flags_horizontal = SIZE_EXPAND_FILL
	piece_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_child(piece_name)
	box.add_child(title)
	var kind := "Tier %d %s, %d owned" % [piece.tier, piece.slot, owned]
	box.add_child(label(kind, 15, Palette.GOOD if owned else Palette.MUTED))
	box.add_child(_wrapped(gear_stats(piece), 18, Palette.GOLD))
	if piece.gear_set:
		var gs := piece.gear_set
		var lines := PackedStringArray([gs.display_name + " set"])
		if gs.bonus_2:
			lines.append("2 pieces: %s" % stat_bonus_text(gs.bonus_2))
		if gs.bonus_3:
			lines.append("3 pieces: %s" % stat_bonus_text(gs.bonus_3))
		box.add_child(_wrapped("\n".join(lines), 15, Palette.TEXT))
	var sources := GameState.catalog.gear_sources(piece.id)
	box.add_child(
		label("Drops from: " + ("nowhere yet" if sources.is_empty() else ""), 15, Palette.MUTED)
	)
	var stage_links := HFlowContainer.new()
	for stage in sources:
		var code := stage.display_name.get_slice(" ", 0)
		var link := button(code, _open_stage_preview.bind(stage))
		link.tooltip_text = stage.display_name
		link.add_theme_font_size_override("font_size", 15)
		stage_links.add_child(link)
	box.add_child(stage_links)
	return panel(box)


static func _wrapped(text: String, font_size: int, color: Color) -> Label:
	var line := label(text, font_size, color)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return line


func _open_stage_preview(stage: StageData) -> void:
	GameState.pending_stage_preview = stage
	GameState.change_screen("res://scenes/stages/stages.tscn")


func _families_tab() -> void:
	var catalog := GameState.catalog
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	_scroll(content).add_child(column)
	for family: FamilyData in catalog.balance.families:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var box := VBoxContainer.new()
		box.custom_minimum_size.x = 300
		box.add_theme_constant_override("separation", 6)
		row.add_child(box)
		var title := HBoxContainer.new()
		title.add_theme_constant_override("separation", 10)
		title.add_child(GameIcon.make(family.id, 34))
		title.add_child(heading(family.display_name, 28, Palette.TEXT))
		box.add_child(title)
		box.add_child(label("Team bonuses, for family members only", 15, Palette.MUTED))
		for bonus in family.bonuses:
			var text := "%d members: %s" % [bonus.members, SkillText.family_bonus(bonus)]
			box.add_child(_wrapped(text, 17, Palette.TEXT))
		var members := HFlowContainer.new()
		members.size_flags_horizontal = SIZE_EXPAND_FILL
		members.add_theme_constant_override("h_separation", 12)
		members.add_theme_constant_override("v_separation", 10)
		row.add_child(members)
		var ids: Array = catalog.troops.keys().filter(
			func(id: StringName) -> bool: return catalog.troops[id].family == family.id
		)
		ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
		for id: StringName in ids:
			var troop: TroopData = catalog.troops[id]
			var link := troop_tile(troop, show_troop.bind(id))
			link.name = "Member_%s" % id
			link.tooltip_text = "See %s" % troop.display_name
			members.add_child(link)
		column.add_child(panel(row))


func _status_tab() -> void:
	var scroll := _scroll(content)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 14)
	scroll.add_child(page)

	var buffs: Array[EffectData.Status] = []
	var debuffs: Array[EffectData.Status] = []
	for status: EffectData.Status in SkillText.STATUS_INFO:
		if EffectData.status_sign(status) > 0:
			buffs.append(status)
		else:
			debuffs.append(status)

	page.add_child(_status_section("Buffs", Palette.GOOD, buffs))
	page.add_child(_status_section("Debuffs & Control", Palette.BAD, debuffs))

	var rules_row := HBoxContainer.new()
	rules_row.add_theme_constant_override("separation", 12)
	var rules_icon := GameIcon.make(&"star", 22, Palette.GOLD)
	rules_icon.size_flags_vertical = SIZE_SHRINK_CENTER
	rules_row.add_child(rules_icon)
	var rules := label(SkillText.STATUS_RULES, 15, Palette.MUTED)
	rules.size_flags_horizontal = SIZE_EXPAND_FILL
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD
	rules_row.add_child(rules)
	page.add_child(panel(rules_row, Palette.GOLD))


func _status_section(
	title_text: String, accent: Color, statuses: Array[EffectData.Status]
) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 8)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	header.add_child(GameIcon.make(&"up" if accent == Palette.GOOD else &"down", 20, accent))
	header.add_child(heading(title_text, 22, accent))
	section.add_child(header)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	section.add_child(grid)
	for status in statuses:
		var info: Array = SkillText.STATUS_INFO[status]
		var card_row := HBoxContainer.new()
		card_row.add_theme_constant_override("separation", 12)

		var badge := StatusSeal.make(status, 48)
		badge.name = "StatusBadge"
		badge.size_flags_vertical = SIZE_SHRINK_CENTER
		card_row.add_child(badge)

		var text_col := VBoxContainer.new()
		text_col.size_flags_horizontal = SIZE_EXPAND_FILL
		text_col.alignment = BoxContainer.ALIGNMENT_CENTER
		text_col.add_theme_constant_override("separation", 2)
		var name_lbl := label(info[0], 18, accent.lightened(0.2))
		name_lbl.add_theme_font_override("font", Palette.BOLD_FONT)
		text_col.add_child(name_lbl)
		var desc := label(info[1], 15, Palette.TEXT)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD
		text_col.add_child(desc)
		card_row.add_child(text_col)

		var card := panel(card_row)
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		grid.add_child(card)
	return section


func _records_tab() -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var scroll := _scroll(content)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 14)
	scroll.add_child(page)

	page.add_child(_records_progress_row(save, catalog))

	var grid := GridContainer.new()
	grid.name = "RecordsGrid"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for row: Array in Records.rows(save, catalog):
		var meta: Array = RECORD_ICONS.get(row[0], [&"star", Palette.GOLD])
		var icon_kind: StringName = meta[0]
		var accent: Color = meta[1]
		var card_row := HBoxContainer.new()
		card_row.add_theme_constant_override("separation", 12)
		var icon_box := PanelContainer.new()
		icon_box.custom_minimum_size = Vector2(44, 44)
		icon_box.size_flags_vertical = SIZE_SHRINK_CENTER
		var istyle := Palette.panel_style(Color(accent, 0.14), Color(accent, 0.5), 10)
		istyle.set_content_margin_all(8)
		istyle.shadow_size = 0
		icon_box.add_theme_stylebox_override("panel", istyle)
		icon_box.add_child(GameIcon.make(icon_kind, 24, accent))
		card_row.add_child(icon_box)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 2)
		col.add_child(label(row[0], 14, Palette.MUTED))
		var value := label(row[1], 22, Palette.GOLD)
		value.add_theme_font_override("font", Palette.HEAVY_FONT)
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(value)
		card_row.add_child(col)

		var card := panel(card_row)
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		grid.add_child(card)
	page.add_child(grid)


func _records_progress_row(save: PlayerSave, catalog: Catalog) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "RecordsProgress"
	row.add_theme_constant_override("separation", 12)

	# Collection progress card
	var coll := VBoxContainer.new()
	coll.add_theme_constant_override("separation", 6)
	var owned_count := save.troops.size()
	var total_troops := maxi(1, catalog.troops.size())
	var coll_head := HBoxContainer.new()
	coll_head.add_child(heading("Collection", 20, Palette.GOLD))
	var coll_spacer := Control.new()
	coll_spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	coll_head.add_child(coll_spacer)
	coll_head.add_child(
		label(
			(
				"%d%% (%d / %d)"
				% [roundi(100.0 * owned_count / total_troops), owned_count, total_troops]
			),
			16,
			Palette.TEXT
		)
	)
	coll.add_child(coll_head)
	var coll_bar := ProgressBar.new()
	coll_bar.custom_minimum_size.y = 10
	coll_bar.show_percentage = false
	coll_bar.max_value = total_troops
	coll_bar.value = owned_count
	coll.add_child(coll_bar)
	var coll_panel := panel(coll, Palette.GOLD)
	coll_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(coll_panel)

	# Campaign progress card
	var camp := VBoxContainer.new()
	camp.add_theme_constant_override("separation", 6)
	var cleared_total := 0
	for stage in catalog.stages:
		if save.cleared.has(stage.id):
			cleared_total += 1
	var total_stages := maxi(1, catalog.stages.size())
	var camp_head := HBoxContainer.new()
	camp_head.add_child(heading("Campaign", 20, Palette.OMEN))
	var camp_spacer := Control.new()
	camp_spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	camp_head.add_child(camp_spacer)
	camp_head.add_child(
		label(
			(
				"%d%% (%d / %d)"
				% [roundi(100.0 * cleared_total / total_stages), cleared_total, total_stages]
			),
			16,
			Palette.TEXT
		)
	)
	camp.add_child(camp_head)
	var camp_bar := ProgressBar.new()
	camp_bar.custom_minimum_size.y = 10
	camp_bar.show_percentage = false
	camp_bar.max_value = total_stages
	camp_bar.value = cleared_total
	camp.add_child(camp_bar)
	var ch_chips := HFlowContainer.new()
	ch_chips.add_theme_constant_override("h_separation", 8)
	for i in catalog.chapters.size():
		var ch := catalog.chapters[i]
		var ch_done := 0
		for s in ch.stages:
			if save.cleared.has(s.id):
				ch_done += 1
		ch_chips.add_child(
			label("Ch %d: %d/%d" % [i + 1, ch_done, ch.stages.size()], 14, Palette.MUTED)
		)
	camp.add_child(ch_chips)
	var camp_panel := panel(camp, Palette.OMEN)
	camp_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(camp_panel)
	return row


func _achievements_tab() -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var fresh := Achievements.unseen(save, catalog)
	var earned := Achievements.earned_count(save, catalog)
	var total := maxi(catalog.achievements.size(), 1)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.add_child(heading("%d / %d earned" % [earned, catalog.achievements.size()], 22))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(260, 10)
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = total
	bar.value = earned
	head.add_child(bar)
	if fresh:
		head.add_child(chip_panel(&"star", "%d new" % fresh.size(), 16, Palette.GOLD))
	content.add_child(head)

	var grid := GridContainer.new()
	grid.name = "AchievementGrid"
	grid.columns = 3
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for achievement in catalog.achievements:
		grid.add_child(_achievement_card(achievement, achievement in fresh))
	_scroll(content).add_child(grid)
	# Seen once it is on screen; the NEW chips stay until the next refresh.
	if Achievements.mark_seen(save, catalog):
		GameState.save_game()


func _achievement_card(achievement: AchievementData, is_new: bool) -> PanelContainer:
	var save := GameState.save
	var catalog := GameState.catalog
	var goal := Achievements.goal(catalog, achievement)
	var value := mini(Achievements.value(save, catalog, achievement.stat), goal)
	var done := value >= goal
	var accent := Palette.GOLD if done else Palette.MUTED
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var medal := PanelContainer.new()
	medal.custom_minimum_size = Vector2(52, 52)
	medal.size_flags_vertical = SIZE_SHRINK_CENTER
	var mstyle := Palette.panel_style(Color(accent, 0.16 if done else 0.06), accent, 26)
	mstyle.set_content_margin_all(10)
	medal.add_theme_stylebox_override("panel", mstyle)
	medal.add_child(GameIcon.make(achievement.icon, 28, accent))
	row.add_child(medal)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	var title_row := HBoxContainer.new()
	var title := label(achievement.display_name, 18, Palette.GOLD if done else Palette.TEXT)
	title.add_theme_font_override("font", Palette.HEAVY_FONT)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title_row.add_child(title)
	if is_new:
		var new_chip := label("NEW", 13, Palette.GOOD)
		new_chip.name = "NewChip"
		title_row.add_child(new_chip)
	elif done:
		title_row.add_child(GameIcon.make(&"check", 18, Palette.GOOD))
	col.add_child(title_row)
	var desc := label(achievement.description, 14, Palette.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(desc)
	var progress := HBoxContainer.new()
	progress.add_theme_constant_override("separation", 8)
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 8
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = goal
	bar.value = value
	progress.add_child(bar)
	progress.add_child(label("%d / %d" % [value, goal], 13, accent))
	col.add_child(progress)
	row.add_child(col)
	var card := panel(row, accent if done else Color.TRANSPARENT)
	card.name = "Achievement_" + String(achievement.id)
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	card.modulate = Color.WHITE if done else Color(1, 1, 1, 0.8)
	return card


## A vertical-only ScrollContainer that fills the rest of `parent`.
static func _scroll(parent: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	return scroll
