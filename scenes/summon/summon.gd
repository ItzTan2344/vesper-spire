extends Screen
## The banner: rates, pity, ×1 / ×10 pulls and the last pull's results, revealed one by one.

const RESULT_TEXT := {"new": "NEW!", "dupe": "Duplicate", "crystals": "+Crystals"}
const RESULT_COLORS := {"new": Palette.GOLD, "dupe": Palette.MUTED, "crystals": Color("7fd8ff")}
const PORTRAIT_SHADER := preload("res://assets/shaders/portrait.gdshader")

var _last: Array[Dictionary] = []
## The banner on show, by its index in `Catalog.banners`.
var _banner_index := 0
var _history: AcceptDialog
var _rates: AcceptDialog
var _preview: AcceptDialog
## True right after a pull, so only that refresh plays the reveal animation.
var _reveal := false


func _title() -> String:
	return "Summon"


func _ready() -> void:
	_history = AcceptDialog.new()
	_history.ok_button_text = "Close"
	_history.min_size = Vector2i(720, 560)
	add_child(_history)
	_rates = AcceptDialog.new()
	_rates.name = "SummonRates"
	_rates.title = "Next summon rates"
	_rates.ok_button_text = "Close"
	_rates.min_size = Vector2i(500, 500)
	add_child(_rates)
	_preview = AcceptDialog.new()
	_preview.name = "TroopPreview"
	_preview.ok_button_text = "Close"
	_preview.min_size = Vector2i(640, 460)
	add_child(_preview)
	super()


func _backdrop_glow() -> Color:
	return Color("6a3a8c")


func current_banner() -> BannerData:
	return GameState.catalog.banners[_banner_index]


func select_banner(index: int) -> void:
	_banner_index = index
	_last = []
	refresh()


func refresh() -> void:
	clear(content)
	var banners := GameState.catalog.banners
	if banners.size() > 1:
		var tabs := HBoxContainer.new()
		tabs.name = "BannerTabs"
		tabs.add_theme_constant_override("separation", 10)
		for i in banners.size():
			var tab := button(banners[i].display_name, select_banner.bind(i))
			tab.toggle_mode = true
			tab.button_pressed = i == _banner_index
			tabs.add_child(tab)
		content.add_child(tabs)
	var row := HBoxContainer.new()
	row.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 22)
	content.add_child(row)
	row.add_child(_banner_panel())

	var results := VBoxContainer.new()
	results.size_flags_horizontal = SIZE_EXPAND_FILL
	results.add_theme_constant_override("separation", 10)
	row.add_child(results)
	if _last.is_empty():
		results.add_child(_spotlight_panel())
	else:
		var bar := HBoxContainer.new()
		bar.add_theme_constant_override("separation", 10)
		var res_title := heading("Pull Results", 24, Palette.GOLD)
		bar.add_child(res_title)
		var counts := {}
		for pull_result in _last:
			var kind: String = pull_result.result
			counts[kind] = counts.get(kind, 0) + 1
		for kind: String in RESULT_TEXT:
			if not counts.has(kind):
				continue
			var caption := "%d new" % counts[kind]
			if kind == "dupe":
				caption = "%d duplicate%s" % [counts[kind], "" if counts[kind] == 1 else "s"]
			elif kind == "crystals":
				caption = (
					"+%s crystals"
					% _format_amount(counts[kind] * GameState.catalog.balance.spare_dupe_crystals)
				)
			bar.add_child(label(caption, 17, RESULT_COLORS[kind]))
		var hint := label("Click any card to inspect", 14, Palette.MUTED)
		hint.size_flags_horizontal = SIZE_EXPAND_FILL
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		bar.add_child(hint)
		bar.add_child(button("Featured troops", _show_spotlight))
		results.add_child(bar)
		var grid := GridContainer.new()
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 8)
		results.add_child(grid)
		for i in _last.size():
			grid.add_child(_result_cell(_last[i], i))
	_reveal = false


func _banner_panel() -> PanelContainer:
	var banner := current_banner()
	var save := GameState.save
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 392
	box.add_theme_constant_override("separation", 11)
	var frame := panel(box, Palette.rarity(&"legendary"))
	frame.size_flags_vertical = SIZE_SHRINK_BEGIN

	var art := ColorRect.new()
	art.custom_minimum_size = Vector2(0, 210)
	var shader_mat := ShaderMaterial.new()
	shader_mat.shader = PORTRAIT_SHADER
	shader_mat.set_shader_parameter("base_color", Color("7a4cc9"))
	shader_mat.set_shader_parameter("deep_color", Color("0d0920"))
	shader_mat.set_shader_parameter("foil", 1.0)
	shader_mat.set_shader_parameter("aspect", 1.9)
	art.material = shader_mat
	box.add_child(art)
	var art_column := VBoxContainer.new()
	art_column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	art_column.alignment = BoxContainer.ALIGNMENT_CENTER
	art.add_child(art_column)
	var name_label := heading(banner.display_name, 38)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	art_column.add_child(name_label)
	var families := GameState.catalog.balance.families.filter(
		func(family: FamilyData) -> bool:
			if banner.featured_family:
				return family.id == banner.featured_family
			return Summon.has_family(banner, family.id)
	)
	var sigils := VBoxContainer.new()
	sigils.add_theme_constant_override("separation", 8)
	var icon_px := 32.0 if families.size() > 4 else 40.0
	for start in range(0, families.size(), 4):
		var sigil_row := HBoxContainer.new()
		sigil_row.alignment = BoxContainer.ALIGNMENT_CENTER
		sigil_row.add_theme_constant_override("separation", 16)
		for i in range(start, mini(start + 4, families.size())):
			sigil_row.add_child(GameIcon.make(families[i].id, icon_px))
		sigils.add_child(sigil_row)
	art_column.add_child(sigils)
	var tagline := "%d archetypes recruit here" % families.size()
	if banner.featured_family:
		tagline = (
			"%s %d%% rate-up · exclusive troops"
			% [family_name(banner.featured_family), roundi(banner.featured_share * 100)]
		)
	var featured := label(tagline, 16, Palette.TEXT)
	featured.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	art_column.add_child(featured)

	var rates := HFlowContainer.new()
	rates.add_theme_constant_override("h_separation", 8)
	box.add_child(rates)
	for rarity: StringName in banner.rates:
		var text := "%s %d%%" % [String(rarity).capitalize(), roundi(banner.rates[rarity] * 100)]
		rates.add_child(chip_panel(&"crystals", text, 15, Palette.rarity(rarity)))

	var pity_count: int = save.pity.get(String(banner.id), 0)
	var left := banner.pity - pity_count
	var rarity_name := String(banner.pity_rarity).capitalize()
	var guarantee := "%s guaranteed within %d summons." % [rarity_name, left]
	if left <= 1:
		guarantee = "Next summon: guaranteed %s." % rarity_name
	box.add_child(label(guarantee, 18, Palette.rarity(banner.pity_rarity)))
	if banner.featured_family:
		box.add_child(_featured_rule(banner, 15))
	var pity := ProgressBar.new()
	pity.custom_minimum_size.y = 10
	pity.show_percentage = false
	pity.max_value = banner.pity
	pity.value = pity_count
	var progress := HBoxContainer.new()
	pity.size_flags_horizontal = SIZE_EXPAND_FILL
	pity.size_flags_vertical = SIZE_SHRINK_CENTER
	progress.add_child(pity)
	var gap := left * banner.cost - save.crystals
	var budget := "Guarantee covered"
	if gap > 0:
		budget = "%s %s short" % [_format_amount(gap), "crystal" if gap == 1 else "crystals"]
	progress.add_child(label(budget, 15, Palette.TEXT))
	box.add_child(progress)

	if not banner.featured_family:
		box.add_child(_focus_picker(banner, save))

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	box.add_child(buttons)
	for count: int in [1, 10]:
		var cost := banner.cost * count
		var pull_button := accent_button(
			"Summon ×%d" % count, pull.bind(count), save.crystals < cost
		)
		pull_button.size_flags_horizontal = SIZE_EXPAND_FILL
		pull_button.custom_minimum_size.y = 64
		pull_button.tooltip_text = "%d Crystals" % cost
		var column := VBoxContainer.new()
		column.size_flags_horizontal = SIZE_EXPAND_FILL
		column.add_child(pull_button)
		var caption := _format_amount(cost)
		if pull_button.disabled:
			caption += "  (%s short)" % _format_amount(cost - save.crystals)
		var price := chip_panel(&"crystals", caption, 15)
		price.size_flags_horizontal = SIZE_SHRINK_CENTER
		column.add_child(price)
		buttons.add_child(column)
	var links := HBoxContainer.new()
	links.add_child(button("History", show_history))
	links.add_child(button("Rate Details", show_rates))
	box.add_child(links)
	return frame


## Says whether the banner's next pity-rarity pull is sure to be featured.
func _featured_rule(banner: BannerData, font_size: int) -> Label:
	var words := [String(banner.pity_rarity).capitalize(), family_name(banner.featured_family)]
	var rule: Label
	if GameState.save.featured_due.get(String(banner.id), false):
		rule = label("Your next %s is guaranteed %s." % words, font_size, Palette.GOLD)
	else:
		rule = label(
			"If your next %s isn't %s, the one after is." % words, font_size, Palette.MUTED
		)
	rule.name = "FeaturedRule"
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD
	return rule


func _focus_picker(banner: BannerData, save: PlayerSave) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(label("Focus", 16, Palette.MUTED))
	var picker := OptionButton.new()
	picker.name = "FocusPicker"
	picker.size_flags_horizontal = SIZE_EXPAND_FILL
	picker.clip_text = true
	picker.fit_to_longest_item = false
	picker.add_item("All families (no rate-up)")
	picker.set_item_metadata(0, &"")
	picker.select(0)
	var rate_tag := " (×%d rate)" % roundi(banner.focus_weight)
	for family: FamilyData in GameState.catalog.balance.families:
		if not Summon.has_family(banner, family.id):
			continue
		picker.add_item(family.display_name + rate_tag)
		var index := picker.item_count - 1
		picker.set_item_metadata(index, family.id)
		if save.focus_family == family.id:
			picker.select(index)
	picker.item_selected.connect(
		func(index: int) -> void: set_focus_family(picker.get_item_metadata(index))
	)
	row.add_child(picker)
	return row


func set_focus_family(family_id: StringName) -> void:
	_last = []
	GameState.save.focus_family = family_id
	GameState.commit()


func _show_spotlight() -> void:
	_last = []
	refresh()


func _spotlight_panel() -> VBoxContainer:
	var banner := current_banner()
	var save := GameState.save
	var focus := Summon.focus_of(banner, save)
	var box := VBoxContainer.new()
	box.name = "SummonSpotlight"
	box.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	var accent: Color = (
		Palette.FAMILIES.get(focus, Palette.GOLD) if focus else Palette.rarity(&"legendary")
	)
	if focus:
		header.add_child(GameIcon.make(focus, 28))
		header.add_child(heading("%s Spotlight" % family_name(focus), 26, accent))
		var rate_up := "×%d Rate-Up" % roundi(banner.focus_weight)
		if banner.featured_family:
			rate_up = "%d%% Rate-Up" % roundi(banner.featured_share * 100)
		header.add_child(chip_panel(&"up", rate_up, 14, Palette.GOLD))
	else:
		header.add_child(GameIcon.make(&"crystals", 26, Palette.rarity(&"legendary")))
		header.add_child(heading("Featured Legendaries", 26, Palette.rarity(&"legendary")))
	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(spacer)
	header.add_child(label("Click any card to inspect", 14, Palette.MUTED))
	box.add_child(header)

	var featured: Array[TroopData] = []
	for troop: TroopData in banner.pool:
		if focus:
			if troop.family == focus:
				featured.append(troop)
		elif troop.rarity == &"legendary":
			featured.append(troop)
	featured.sort_custom(
		func(a: TroopData, b: TroopData) -> bool:
			var ra := TroopData.RARITIES.find(a.rarity)
			var rb := TroopData.RARITIES.find(b.rarity)
			return ra > rb or (ra == rb and a.display_name < b.display_name)
	)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.name = "SpotlightGrid"
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 4)
	margin.add_child(grid)
	scroll.add_child(margin)
	for troop in featured.slice(0, 10):
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 3)
		var card := TroopCard.new()
		card.setup_troop(troop, troop.base_stats, 1, 0, GameState.catalog.balance.max_stars)
		card.clickable = true
		card.pressed.connect(inspect_troop.bind(troop))
		cell.add_child(card)
		var is_owned := save.troops.has(troop.id)
		var tag := label(
			"Owned" if is_owned else "Unowned", 14, Palette.MUTED if is_owned else Palette.GOLD
		)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(tag)
		grid.add_child(cell)
	return box


func inspect_troop(troop: TroopData) -> void:
	_close_popups()
	clear(_preview)
	_preview.title = troop.display_name
	var is_owned := GameState.save.troops.has(troop.id)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(box)
	_preview.add_child(scroll)
	var status := chip_panel(
		&"check" if is_owned else &"lock",
		"Owned" if is_owned else "Not owned yet",
		15,
		Palette.GOOD if is_owned else Palette.MUTED
	)
	box.add_child(hero_header(troop, [status]))
	box.add_child(heading("Base stats", 20))
	box.add_child(panel(stat_grid(troop.base_stats)))
	var skills := VBoxContainer.new()
	skills.add_theme_constant_override("separation", 6)
	skills.add_child(heading("Skills", 20))
	for skill: SkillData in [troop.skill_1, troop.skill_2, troop.passive]:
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
	_preview.popup_centered(Vector2i(720, 600))


func show_rates() -> void:
	clear(_rates)
	var banner := current_banner()
	var save := GameState.save
	var focus_family := Summon.focus_of(banner, save)
	var pity: int = save.pity.get(String(banner.id), 0)
	var featured_due: bool = save.featured_due.get(String(banner.id), false)
	var odds := Summon.next_pull_rates(banner, focus_family, pity, featured_due)
	var box := VBoxContainer.new()
	_rates.add_child(box)
	var focus := family_name(focus_family) if focus_family else "All families"
	box.add_child(label("Focus · %s" % focus, 17, Palette.MUTED))
	if pity + 1 >= banner.pity:
		var rarity := String(banner.pity_rarity).capitalize()
		box.add_child(label("Guaranteed %s" % rarity, 17, Palette.GOLD))
	if banner.featured_family:
		var share := roundi(banner.featured_share * 100)
		box.add_child(label("%s is %d%% of every rarity." % [focus, share], 15, Palette.MUTED))
		box.add_child(_featured_rule(banner, 15))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var troops := banner.pool.duplicate()
	troops.sort_custom(
		func(a: TroopData, b: TroopData) -> bool:
			if a.rarity != b.rarity:
				return TroopData.RARITIES.find(a.rarity) > TroopData.RARITIES.find(b.rarity)
			return a.display_name < b.display_name
	)
	for troop: TroopData in troops:
		var row := HBoxContainer.new()
		row.name = troop.id
		var name_label := label(troop.display_name, 17, Palette.rarity(troop.rarity))
		name_label.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(name_label)
		var percent: float = odds[troop.id] * 100.0
		var amount := "<0.01%" if percent > 0.0 and percent < 0.005 else "%.2f%%" % percent
		row.add_child(label(amount, 17, Palette.MUTED if percent == 0.0 else Palette.TEXT))
		rows.add_child(row)
	_close_popups()
	_rates.popup_centered()


## Opens the banner's pull history, newest first.
func show_history() -> void:
	_close_popups()
	var banner := current_banner()
	var entries: Array = GameState.save.history.get(String(banner.id), [])
	_history.title = "%s · last %d summons" % [banner.display_name, entries.size()]
	clear(_history)
	var box := VBoxContainer.new()
	_history.add_child(box)
	var summary := HFlowContainer.new()
	box.add_child(summary)
	var filters := HBoxContainer.new()
	box.add_child(filters)
	var search := LineEdit.new()
	search.name = "HistorySearch"
	search.placeholder_text = "Search summoned troops"
	search.clear_button_enabled = true
	search.editable = not entries.is_empty()
	search.size_flags_horizontal = SIZE_EXPAND_FILL
	filters.add_child(search)
	var rarity_picker := OptionButton.new()
	rarity_picker.name = "HistoryRarity"
	rarity_picker.add_item("All rarities")
	rarity_picker.disabled = entries.is_empty()
	filters.add_child(rarity_picker)
	var empty := label("No matching summons.", 18, Palette.MUTED)
	empty.hide()
	box.add_child(empty)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.name = "HistoryRows"
	rows.size_flags_horizontal = SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 4)
	scroll.add_child(rows)
	if entries.is_empty():
		rows.add_child(label("No summons yet.", 18, Palette.MUTED))
	var counts := {}
	var bias := Clock.utc_offset()
	for i in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[i]
		var troop: TroopData = GameState.catalog.troops.get(StringName(entry.troop))
		var rarity := troop.rarity if troop else &"unknown"
		counts[rarity] = counts.get(rarity, 0) + 1
		var row := _history_row(entry, troop, bias)
		row.set_meta(&"rarity", rarity)
		row.set_meta(&"troop_name", troop.display_name if troop else entry.troop)
		rows.add_child(row)
	if not entries.is_empty():
		for rarity: StringName in TroopData.RARITIES:
			var caption := "%s %d" % [String(rarity).capitalize(), counts.get(rarity, 0)]
			summary.add_child(chip_panel(&"crystals", caption, 15, Palette.rarity(rarity)))
			rarity_picker.add_item(String(rarity).capitalize())
			rarity_picker.set_item_metadata(rarity_picker.item_count - 1, rarity)
		if counts.has(&"unknown"):
			summary.add_child(label("Unknown %d" % counts[&"unknown"], 15, Palette.MUTED))
			rarity_picker.add_item("Unknown")
			rarity_picker.set_item_metadata(rarity_picker.item_count - 1, &"unknown")
	var filter := func(_value: Variant) -> void:
		var query := search.text.strip_edges()
		var rarity: Variant = rarity_picker.get_selected_metadata()
		var shown := 0
		for row: Control in rows.get_children():
			var name_text: String = row.get_meta(&"troop_name")
			row.visible = (
				(rarity == null or row.get_meta(&"rarity") == rarity)
				and (query.is_empty() or name_text.containsn(query))
			)
			shown += int(row.visible)
		empty.visible = shown == 0
		scroll.scroll_vertical = 0
	if not entries.is_empty():
		search.text_changed.connect(filter)
		rarity_picker.item_selected.connect(filter)
	_history.popup_centered()
	if search.editable:
		search.grab_focus()


func _close_popups() -> void:
	for win in [_preview, _rates, _history]:
		if is_instance_valid(win) and win.visible:
			win.hide()


## One pull: number, a rarity-framed portrait, rarity gems, name, element, result pill, time.
func _history_row(entry: Dictionary, troop: TroopData, bias: int) -> Control:
	var rarity := troop.rarity if troop else &"unknown"
	var tint := Palette.rarity(rarity) if troop else Palette.MUTED
	var row := HBoxContainer.new()
	row.name = "HistoryRow"
	row.add_theme_constant_override("separation", 10)
	var number := label("#%d" % entry.n, 15, Palette.MUTED)
	number.custom_minimum_size.x = 48
	row.add_child(number)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(34, 34)
	frame.size_flags_vertical = SIZE_SHRINK_CENTER
	var style := Palette.panel_style(Palette.INK, tint, 6)
	style.set_border_width_all(2)
	style.set_content_margin_all(1)
	frame.add_theme_stylebox_override("panel", style)
	if troop:
		frame.add_child(portrait(troop))
	row.add_child(frame)
	var gems := HBoxContainer.new()
	gems.name = "Gems"
	gems.custom_minimum_size.x = 52
	gems.add_theme_constant_override("separation", 1)
	for i in Palette.RARITY_GEMS.get(rarity, 0):
		gems.add_child(GameIcon.make(&"crystals", 12, tint))
	row.add_child(gems)
	var troop_name := label(troop.display_name if troop else entry.troop, 17, tint)
	troop_name.add_theme_font_override("font", Palette.BOLD_FONT)
	troop_name.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(troop_name)
	if troop:
		row.add_child(GameIcon.make(troop.element, 16))
	var result_color: Color = RESULT_COLORS.get(entry.result, Palette.MUTED)
	var pill := PanelContainer.new()
	pill.custom_minimum_size.x = 92
	var pill_style := Palette.panel_style(Color(result_color, 0.14), Color(result_color, 0.6), 8)
	pill_style.content_margin_top = 1
	pill_style.content_margin_bottom = 1
	pill.add_theme_stylebox_override("panel", pill_style)
	var tag := label(RESULT_TEXT.get(entry.result, entry.result), 14, result_color)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(tag)
	pill.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(pill)
	var offset: int = entry.get("offset", bias)
	var when := Time.get_datetime_string_from_unix_time(entry.time + offset, true)
	var time := label(when.left(16), 14, Palette.MUTED)
	time.custom_minimum_size.x = 124
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(time)
	if rarity in [&"epic", &"legendary"]:
		return panel(row, tint)
	return row


func _result_cell(result: Dictionary, index: int) -> VBoxContainer:
	var troop: TroopData = result.troop
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 2)
	var card := owned_card(troop.id) if GameState.save.troops.has(troop.id) else TroopCard.new()
	card.clickable = true
	card.pressed.connect(inspect_troop.bind(troop))
	cell.add_child(card)
	var tag := label(RESULT_TEXT[result.result], 15, RESULT_COLORS[result.result])
	tag.add_theme_font_override("font", Palette.HEAVY_FONT)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.add_child(tag)
	if _reveal:
		cell.modulate.a = 0.0
		card.scale = Vector2(0.6, 0.6)
		var delay := 0.07 * index
		var tween := cell.create_tween().set_parallel()
		tween.tween_property(cell, "modulate:a", 1.0, 0.2).set_delay(delay)
		(
			tween
			. tween_property(card, "scale", Vector2.ONE, 0.32)
			. set_delay(delay)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
		if troop.rarity == &"legendary" or troop.rarity == &"epic":
			tween.chain().tween_callback(card.flash)
	return cell


func pull(count: int) -> void:
	Missions.sync(GameState.save, Clock.today())
	_last = Summon.pull(GameState.save, GameState.catalog, count, GameState.rng, current_banner())
	var legendary := _last.any(
		func(result: Dictionary) -> bool: return result.troop.rarity == &"legendary"
	)
	Sfx.play(&"summon_legendary" if legendary else &"summon")
	_reveal = true
	GameState.commit()
