extends Screen
## Banners down the left, the picked one's troops fanned out over a dusk sky, and its guarantee,
## rates and ×1 / ×10 pulls below. A pull deals its results where the fan was.

const RESULT_TEXT := {"new": "NEW!", "dupe": "Duplicate", "crystals": "+Crystals"}
const RESULT_COLORS := {"new": Palette.GOLD, "dupe": Palette.MUTED, "crystals": Color("7fd8ff")}
const LIST_WIDTH := 216.0
const BANNER_HEIGHT := 100.0
const SIDE_WIDTH := 208.0

var _last: Array[Dictionary] = []
## The banner on show, by its index in `Catalog.banners`.
var _banner_index := 0
var _history: AcceptDialog
var _rates: AcceptDialog
var _preview: AcceptDialog
## True right after a pull, so only that refresh plays the reveal animation.
var _reveal := false
var _wheel: SummonWheel
var _is_gathering := false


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


func current_banner() -> BannerData:
	return GameState.catalog.banners[_banner_index]


func select_banner(index: int) -> void:
	_banner_index = index
	_last = []
	refresh()


func refresh() -> void:
	if not _wheel:
		_wheel = SummonWheel.new()
		add_child(_wheel)
		move_child(_wheel, _backdrop.get_index() + 1)
		_backdrop.hide()
	clear(content)
	var row := HBoxContainer.new()
	row.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 24)
	content.add_child(row)
	row.add_child(_banner_list())
	var stage := VBoxContainer.new()
	stage.size_flags_horizontal = SIZE_EXPAND_FILL
	stage.add_theme_constant_override("separation", 8)
	row.add_child(stage)
	if _last.is_empty():
		stage.add_child(_spotlight())
	else:
		_wheel.aim(Vector2.ZERO, 0.0, 0, 0)
		stage.add_child(_results())
	stage.add_child(_controls(not _last.is_empty()))
	_reveal = false


func _banner_list() -> VBoxContainer:
	var list := VBoxContainer.new()
	list.name = "BannerTabs"
	list.custom_minimum_size.x = LIST_WIDTH
	list.add_theme_constant_override("separation", 12)
	for i in GameState.catalog.banners.size():
		list.add_child(_banner_tile(i))
	var links := HBoxContainer.new()
	links.add_theme_constant_override("separation", 8)
	links.add_child(button("History", show_history))
	links.add_child(button("Rates", show_rates))
	for link: Button in links.get_children():
		link.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_child(links)
	var banner := current_banner()
	if not banner.featured_family:
		list.add_child(_focus_picker(banner, GameState.save))
	return list


## A banner as a button over the art of one of its Legendaries.
func _banner_tile(index: int) -> Button:
	var banner := GameState.catalog.banners[index]
	var is_picked := index == _banner_index
	var tile := button(banner.display_name, select_banner.bind(index))
	tile.custom_minimum_size.y = BANNER_HEIGHT
	tile.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tile.clip_text = true
	tile.add_theme_font_override("font", Palette.DISPLAY_FONT)
	tile.add_theme_font_size_override("font_size", 18)
	tile.add_theme_color_override("font_color", Palette.GOLD if is_picked else Palette.TEXT)
	tile.add_theme_color_override("font_outline_color", Palette.INK)
	tile.add_theme_constant_override("outline_size", 4)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.draw_center = false
		style.border_color = Palette.GOLD if is_picked or state != "normal" else Palette.LINE
		style.set_border_width_all(3 if is_picked else 2)
		style.set_corner_radius_all(3)
		style.content_margin_left = 12
		style.content_margin_right = 6
		style.content_margin_top = 44
		style.content_margin_bottom = 24
		tile.add_theme_stylebox_override(state, style)

	# Drawn behind the button, so its own text and border stay on top.
	var mask := Panel.new()
	mask.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mask.show_behind_parent = true
	mask.clip_children = CLIP_CHILDREN_AND_DRAW
	var shape := StyleBoxFlat.new()
	shape.bg_color = Palette.PANEL
	shape.set_corner_radius_all(3)
	mask.add_theme_stylebox_override("panel", shape)
	tile.add_child(mask)
	var faces := _spotlight_troops(banner, banner.featured_family)
	if faces:
		var art := portrait(faces[0])
		art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		mask.add_child(art)
	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.2, 0.85])
	gradient.colors = PackedColorArray([Color(Palette.INK, 0.0), Color(Palette.INK, 0.94)])
	var fill := GradientTexture2D.new()
	fill.gradient = gradient
	fill.fill_from = Vector2.ZERO
	fill.fill_to = Vector2(0, 1)
	shade.texture = fill
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mask.add_child(shade)

	var detail := "%d families" % _families(banner).size()
	if banner.featured_family:
		detail = "%d%% rate-up" % roundi(banner.featured_share * 100)
	var line := label(detail, 14, Palette.MUTED)
	line.set_anchors_preset(PRESET_BOTTOM_LEFT)
	line.offset_left = 12
	line.offset_top = -30
	line.offset_bottom = -9
	tile.add_child(line)
	for control: Control in tile.find_children("*", "Control", true, false):
		control.mouse_filter = MOUSE_FILTER_IGNORE
	return tile


func _families(banner: BannerData) -> Array:
	return GameState.catalog.balance.families.filter(
		func(family: FamilyData) -> bool: return Summon.has_family(banner, family.id)
	)


## The focused family's troops, or every Legendary without a focus. Rarest first.
func _spotlight_troops(banner: BannerData, focus: StringName) -> Array[TroopData]:
	var troops: Array[TroopData] = []
	for troop: TroopData in banner.pool:
		if troop.family == focus if focus else troop.rarity == &"legendary":
			troops.append(troop)
	troops.sort_custom(
		func(a: TroopData, b: TroopData) -> bool:
			var ra := TroopData.RARITIES.find(a.rarity)
			var rb := TroopData.RARITIES.find(b.rarity)
			return ra > rb or (ra == rb and a.display_name < b.display_name)
	)
	return troops.slice(0, 10)


## The banner's troops inside the rings, with its name, guarantee and rates beside them.
func _spotlight() -> HBoxContainer:
	var banner := current_banner()
	var save := GameState.save
	var focus := Summon.focus_of(banner, save)
	var troops := _spotlight_troops(banner, focus)
	var box := HBoxContainer.new()
	box.name = "SummonSpotlight"
	box.size_flags_vertical = SIZE_EXPAND_FILL
	var fan := CardFan.new()
	fan.inspect.connect(func(card: TroopCard) -> void: inspect_troop(card.troop))
	var aim := func() -> void:
		var middle := fan.global_position + fan.size / 2
		var ring := minf(fan.size.x, fan.size.y) / 2
		_wheel.aim(middle, ring, save.pity.get(String(banner.id), 0), banner.pity)
	fan.item_rect_changed.connect(aim)
	box.add_child(fan)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = SIDE_WIDTH
	side.add_theme_constant_override("separation", 10)
	box.add_child(side)
	var title := heading(banner.display_name, 32, Palette.TEXT)
	title.label_settings.line_spacing = -10
	side.add_child(title)
	var owned := troops.filter(func(troop: TroopData) -> bool: return save.troops.has(troop.id))
	var pitch := "Any of these Legendaries can appear."
	if banner.featured_family:
		pitch = (
			"%s %d%% rate-up, exclusive troops."
			% [family_name(focus), roundi(banner.featured_share * 100)]
		)
	elif focus:
		pitch = "%s ×%d rate-up." % [family_name(focus), roundi(banner.focus_weight)]
	side.add_child(label("%s You own %d of %d." % [pitch, owned.size(), troops.size()], 16))
	var spacer := Control.new()
	spacer.size_flags_vertical = SIZE_EXPAND_FILL
	side.add_child(spacer)
	side.add_child(heading(_promise(banner, save), 23))
	side.add_child(label(_budget(banner, save), 16, Palette.TEXT))
	if banner.featured_family:
		side.add_child(_featured_rule(banner, 16))
	side.add_child(spacer.duplicate())
	var rates := VBoxContainer.new()
	rates.name = "Rates"
	rates.add_theme_constant_override("separation", 2)
	for rarity: StringName in banner.rates:
		var text := "%s %d%%" % [String(rarity).capitalize(), roundi(banner.rates[rarity] * 100)]
		rates.add_child(label(text, 17, Palette.rarity(rarity).lightened(0.25)))
	side.add_child(rates)
	for line: Label in side.find_children("*", "Label", true, false):
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for troop in troops:
		var card := TroopCard.new()
		card.setup_troop(troop, troop.base_stats, 1, 0, GameState.catalog.balance.max_stars)
		card.clickable = true
		card.tooltip_text = troop.display_name
		if not save.troops.has(troop.id):
			var tag := gold_tag("Unowned")
			tag.position = Vector2(6, 24)
			tag.mouse_filter = MOUSE_FILTER_IGNORE
			# The card is a container and would stretch the tag, so a plain holder takes its place.
			var holder := Control.new()
			holder.mouse_filter = MOUSE_FILTER_IGNORE
			holder.add_child(tag)
			card.add_child(holder)
		fan.add_card(card)
	return box


func _results() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "PullResults"
	box.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 14)
	bar.add_child(heading("Pull results", 26, Palette.TEXT))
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
	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(spacer)
	bar.add_child(button("Back to banner", _show_spotlight))
	box.add_child(bar)
	var grid := GridContainer.new()
	grid.name = "ResultGrid"
	grid.columns = 5
	grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	grid.size_flags_vertical = SIZE_EXPAND | SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	for i in _last.size():
		grid.add_child(_result_cell(_last[i], i))
	return box


## The two pull buttons. `compact` puts the guarantee above them, for the results.
func _controls(compact: bool) -> VBoxContainer:
	var banner := current_banner()
	var box := VBoxContainer.new()
	box.name = "SummonControls"
	if compact:
		var line := HBoxContainer.new()
		var title := label(_promise(banner, GameState.save), 18, Palette.GOLD)
		title.add_theme_font_override("font", Palette.BOLD_FONT)
		title.size_flags_horizontal = SIZE_EXPAND_FILL
		line.add_child(title)
		line.add_child(label(_budget(banner, GameState.save), 16, Palette.TEXT))
		box.add_child(line)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	buttons.add_child(_pull_button(banner, 1, 1.0, compact))
	buttons.add_child(_pull_button(banner, 10, 1.4, compact))
	return box


static func _promise(banner: BannerData, save: PlayerSave) -> String:
	var left: int = banner.pity - save.pity.get(String(banner.id), 0)
	var rarity_name := String(banner.pity_rarity).capitalize()
	if left <= 1:
		return "Next summon: guaranteed %s" % rarity_name
	return "%s guaranteed within %d summons" % [rarity_name, left]


static func _budget(banner: BannerData, save: PlayerSave) -> String:
	var done: int = save.pity.get(String(banner.id), 0)
	var gap := (banner.pity - done) * banner.cost - save.crystals
	var budget := "enough crystals to reach it"
	if gap > 0:
		budget = "%s %s short" % [_format_amount(gap), "crystal" if gap == 1 else "crystals"]
	return "%d of %d, %s" % [done, banner.pity, budget]


func _pull_button(banner: BannerData, count: int, share: float, compact: bool) -> Button:
	var cost := banner.cost * count
	var missing := cost - GameState.save.crystals
	var pull_button := button("Summon ×%d" % count, _start_pull.bind(count), missing > 0)
	if count > 1:
		pull_button.theme_type_variation = &"AccentButton"
	pull_button.size_flags_horizontal = SIZE_EXPAND_FILL
	pull_button.size_flags_stretch_ratio = share
	pull_button.custom_minimum_size.y = 50 if compact else 62
	pull_button.add_theme_font_size_override("font_size", 24)
	pull_button.tooltip_text = "%s Crystals" % _format_amount(cost)
	var price := HBoxContainer.new()
	price.set_anchors_preset(PRESET_CENTER_RIGHT)
	price.grow_horizontal = GROW_DIRECTION_BEGIN
	price.grow_vertical = GROW_DIRECTION_BOTH
	price.offset_left = -28
	price.offset_right = -28
	price.mouse_filter = MOUSE_FILTER_IGNORE
	price.add_theme_constant_override("separation", 6)
	pull_button.add_child(price)
	var ink := Palette.MUTED
	if missing <= 0:
		ink = Palette.INK if count > 1 else Palette.TEXT
	price.add_child(
		GameIcon.make(&"crystals", 20, Color("2467b5") if ink == Palette.INK else Color.TRANSPARENT)
	)
	var caption := _format_amount(cost)
	if missing > 0:
		caption += "  (%s short)" % _format_amount(missing)
	var amount := label(caption, 18, ink)
	amount.add_theme_font_override("font", Palette.BOLD_FONT)
	price.add_child(amount)
	return pull_button


## Says whether the banner's next pity-rarity pull is sure to be featured.
func _featured_rule(banner: BannerData, font_size: int) -> Label:
	var words := [String(banner.pity_rarity).capitalize(), family_name(banner.featured_family)]
	var rule: Label
	if GameState.save.featured_due.get(String(banner.id), false):
		rule = label("Your next %s is guaranteed %s." % words, font_size, Palette.GOLD)
	else:
		rule = label("If your next %s isn't %s, the one after is." % words, font_size)
	rule.name = "FeaturedRule"
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD
	return rule


func _focus_picker(banner: BannerData, save: PlayerSave) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	column.add_child(label("Focus one family", 16))
	var picker := OptionButton.new()
	picker.name = "FocusPicker"
	picker.size_flags_horizontal = SIZE_EXPAND_FILL
	picker.clip_text = true
	picker.fit_to_longest_item = false
	picker.add_item("All families")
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
	column.add_child(picker)
	return column


func set_focus_family(family_id: StringName) -> void:
	_last = []
	GameState.save.focus_family = family_id
	GameState.commit()


func _show_spotlight() -> void:
	_last = []
	refresh()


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
	# Keeps the text readable where the moon is behind it.
	tag.add_theme_color_override("font_outline_color", Palette.PANEL)
	tag.add_theme_constant_override("outline_size", 8)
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


## Races the rings first, then pulls. From the results, or without effects, it pulls at once.
func _start_pull(count: int) -> void:
	if _is_gathering:
		return
	if GameState.animated() and _last.is_empty():
		_is_gathering = true
		await _wheel.gather()
		_is_gathering = false
	pull(count)


func pull(count: int) -> void:
	Missions.sync(GameState.save, Clock.today())
	_last = Summon.pull(GameState.save, GameState.catalog, count, GameState.rng, current_banner())
	var legendary := _last.any(
		func(result: Dictionary) -> bool: return result.troop.rarity == &"legendary"
	)
	Sfx.play(&"summon_legendary" if legendary else &"summon")
	_reveal = true
	GameState.commit()
