class_name BattleReport
extends RefCounted
## The results screen's per-troop breakdown: portrait, damage and healing bars on one scale,
## HP taken, KOs and an MVP badge. Fallen troops are dimmed.

const DAMAGE_COLOR := Color("ff9a5c")
const HEAL_COLOR := Color("5fd08a")
const PORTRAIT := 46


## One row per unit on `side`, in slot order. Each row's tooltip is its BattleStats.report line.
static func fill(
	box: VBoxContainer, units: Array[BattleUnit], stats: BattleStats, side: int
) -> void:
	var lines := stats.report(side)
	var scale := 1
	for unit in units:
		if unit.side == side:
			scale = maxi(scale, maxi(stats.damage[unit.id], stats.healing[unit.id]))
	var mvp := stats.mvp(side)
	var i := 0
	for unit in units:
		if unit.side != side:
			continue
		var row := _row(unit, stats, scale, unit.id == mvp)
		row.tooltip_text = lines[i]
		box.add_child(row)
		i += 1


static func _row(unit: BattleUnit, stats: BattleStats, scale: int, is_mvp: bool) -> HBoxContainer:
	var id := unit.id
	var row := HBoxContainer.new()
	row.name = "Report%d" % id
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 10)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(PORTRAIT, PORTRAIT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := Palette.panel_style(
		Palette.PANEL, Palette.GOLD if is_mvp else Palette.rarity(unit.troop.rarity), 8
	)
	style.set_border_width_all(2)
	style.set_content_margin_all(2)
	frame.add_theme_stylebox_override("panel", style)
	frame.add_child(portrait(unit.troop))
	row.add_child(frame)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation", 3)
	row.add_child(body)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 6)
	body.add_child(head)
	var title := Screen.label(unit.troop.display_name, 16, Palette.TEXT)
	title.add_theme_font_override("font", Palette.BOLD_FONT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title)
	if is_mvp:
		head.add_child(_tag("MVP", Palette.GOLD))
	if stats.kos[id]:
		head.add_child(_tag("%d KO" % stats.kos[id], Palette.BAD))
	if stats.taken[id]:
		head.add_child(Screen.label("took %d" % stats.taken[id], 13, Palette.MUTED))
	body.add_child(_bar(stats.damage[id], scale, DAMAGE_COLOR, "dmg"))
	if stats.healing[id]:
		body.add_child(_bar(stats.healing[id], scale, HEAL_COLOR, "heal"))
	if not unit.is_alive():
		row.modulate = Color(1, 1, 1, 0.7)
		head.add_child(_tag("down", Palette.MUTED))
	return row


## The troop's art cropped to fill, or its initials on an element tint when it has none.
static func portrait(troop: TroopData) -> Control:
	var box := Control.new()
	box.clip_contents = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if troop.art:
		var art := TextureRect.new()
		art.texture = troop.art
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_fill(art)
		box.add_child(art)
		return box
	var bg := ColorRect.new()
	bg.color = Palette.element(troop.element).darkened(0.55)
	_fill(bg)
	box.add_child(bg)
	var initials := ""
	for word in troop.display_name.split(" ", false).slice(-2):
		initials += word[0]
	var text := Screen.label(initials, 16, Palette.TEXT)
	text.add_theme_font_override("font", Palette.HEAVY_FONT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fill(text)
	box.add_child(text)
	return box


static func _fill(node: Control) -> void:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE


static func _bar(value: int, scale: int, color: Color, unit_name: String) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 8)
	var bar := ProgressBar.new()
	bar.name = unit_name.capitalize() + "Bar"
	bar.max_value = scale
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 9)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Array in [
		["background", Palette.INK, Palette.LINE], ["fill", color, color.lightened(0.25)]
	]:
		var style := Palette.panel_style(part[1], part[2], 4)
		style.set_content_margin_all(0)
		bar.add_theme_stylebox_override(part[0], style)
	line.add_child(bar)
	var amount := Screen.label("%d %s" % [value, unit_name], 13, color if value else Palette.MUTED)
	amount.custom_minimum_size.x = 76
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(amount)
	return line


static func _tag(text: String, color: Color) -> PanelContainer:
	var tag := PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := Palette.panel_style(Color(color, 0.16), color, 6)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	tag.add_theme_stylebox_override("panel", style)
	var caption := Screen.label(text, 12, color)
	caption.add_theme_font_override("font", Palette.HEAVY_FONT)
	tag.add_child(caption)
	return tag
