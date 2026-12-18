class_name Screen
extends Control
## Base for menu screens: animated backdrop, a top bar (Back, title, currency chips) and a
## content area. Subclasses fill `content` in refresh(), which reruns whenever the save changes.

const HUB := "res://scenes/hub/hub.tscn"
const BACKDROP_SHADER := preload("res://assets/shaders/backdrop.gdshader")
const CURRENCY_NAMES := {
	&"crystals": "Crystals",
	&"gold": "Gold",
	&"xp_potions": "XP potions",
	&"universal_shards": "Universal shards",
}
const SLOT_NAMES := ["Front", "Middle A", "Middle B", "Back"]
## What each formation slot means in a fight, shown on open slots.
const SLOT_HINTS := ["Hit first", "Hit after the Front", "Hit after the Front", "Hit last"]
const SLOTS: Array[StringName] = [&"weapon", &"armor", &"charm"]
const SLOT_ICONS := {&"weapon": &"atk", &"armor": &"def", &"charm": &"crystals"}
const ROLE_ICONS := {
	&"tank": &"def",
	&"attacker": &"atk",
	&"support": &"up",
	&"healer": &"hp",
	&"controller": &"star"
}
const STAT_ROWS := [
	[&"hp", "HP"],
	[&"atk", "ATK"],
	[&"def", "DEF"],
	[&"spd", "SPD"],
	[&"star", "Crit"],
	[&"star", "Crit DMG"],
	[&"up", "Effectiveness"],
	[&"def", "Resistance"],
]

var content: VBoxContainer

## Currency id → the Label showing its amount.
var _currency_labels := {}
var _backdrop: ColorRect
var _dialog_scrim: ColorRect


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_backdrop = backdrop(_backdrop_glow())
	add_child(_backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 14)
	column.add_child(bar)
	if _has_back():
		var back := with_icon(button("Back", GameState.change_screen.bind(HUB)), &"back", 16)
		back.custom_minimum_size.y = 42
		bar.add_child(back)
	var title := Label.new()
	title.text = _title()
	title.label_settings = Palette.title_settings(36)
	bar.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(spacer)
	for currency in StageReward.CURRENCIES:
		var chip := chip_panel(currency, "0")
		chip.tooltip_text = CURRENCY_NAMES[currency]
		bar.add_child(chip)
		_currency_labels[currency] = chip.get_meta(&"label")
	column.add_child(divider())

	content = VBoxContainer.new()
	content.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	column.add_child(content)

	_dialog_scrim = ColorRect.new()
	_dialog_scrim.name = "DialogScrim"
	_dialog_scrim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dialog_scrim.color = Color(0.03, 0.04, 0.09, 0.62)
	_dialog_scrim.mouse_filter = MOUSE_FILTER_STOP
	_dialog_scrim.z_index = 100
	_dialog_scrim.visible = false
	add_child(_dialog_scrim)
	for child in get_children():
		_watch_dialog(child)
	child_entered_tree.connect(_watch_dialog)

	GameState.changed.connect(_on_changed)
	_on_changed()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)


func _title() -> String:
	return ""


func _has_back() -> bool:
	return true


## The backdrop's glow color. Screens override it for a little variety.
func _backdrop_glow() -> Color:
	return Color("4a3a8c")


## Rebuilds the content from GameState.save. Override in each screen.
func refresh() -> void:
	pass


func _on_changed() -> void:
	var save := GameState.save
	for currency in StageReward.CURRENCIES:
		_currency_labels[currency].text = _format_amount(save.get(currency))
	refresh()


func _watch_dialog(node: Node) -> void:
	if not node is Window:
		return
	var win := node as Window
	if not win.visibility_changed.is_connected(_update_dialog_scrim):
		win.visibility_changed.connect(_update_dialog_scrim)
	if not win.tree_exiting.is_connected(_update_dialog_scrim):
		win.tree_exiting.connect(_update_dialog_scrim)
	_update_dialog_scrim()


func _update_dialog_scrim() -> void:
	if not is_instance_valid(_dialog_scrim):
		return
	var any_open := false
	for child in get_children():
		if child is Window and not child.is_queued_for_deletion() and (child as Window).visible:
			any_open = true
			break
	_dialog_scrim.visible = any_open


## Full-rect animated background used by every screen and the battle.
static func backdrop(glow: Color, floor_amount := 0.0) -> ColorRect:
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	rect.mouse_filter = MOUSE_FILTER_IGNORE
	var shader_mat := ShaderMaterial.new()
	shader_mat.shader = BACKDROP_SHADER
	shader_mat.set_shader_parameter("glow_color", glow)
	shader_mat.set_shader_parameter("floor_amount", floor_amount)
	rect.material = shader_mat
	rect.resized.connect(_sync_backdrop_aspect.bind(rect))
	rect.ready.connect(_sync_backdrop_aspect.bind(rect))
	return rect


static func _sync_backdrop_aspect(rect: ColorRect) -> void:
	var mat := rect.material as ShaderMaterial
	if not mat or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	mat.set_shader_parameter("aspect", Vector2(rect.size.x / rect.size.y, 1.0))


## Applies a chapter's sky palette and skyline silhouette to a backdrop ColorRect.
static func apply_chapter_sky(
	rect: ColorRect, chapter: ChapterData, horizon := 0.56, glow_center := Vector2(0.35, 0.22)
) -> void:
	if not rect or not chapter:
		return
	var mat := rect.material as ShaderMaterial
	if not mat:
		return
	mat.set_shader_parameter("top_color", chapter.arena_top)
	mat.set_shader_parameter("bottom_color", chapter.arena_bottom)
	mat.set_shader_parameter("glow_color", chapter.arena_glow)
	mat.set_shader_parameter("glow_center", glow_center)
	mat.set_shader_parameter("ridge_color", chapter.arena_ridge)
	mat.set_shader_parameter("ridge_height", chapter.arena_ridge_height)
	mat.set_shader_parameter("ridge_sharpness", chapter.arena_ridge_sharpness)
	mat.set_shader_parameter("ridge_scale", chapter.arena_ridge_scale)
	mat.set_shader_parameter("horizon", horizon)


static func label(text: String, font_size := 18, color := Palette.TEXT) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	return result


## A section heading in the display font.
static func heading(text: String, font_size := 24, color := Palette.GOLD) -> Label:
	var result := Label.new()
	result.text = text
	result.label_settings = Palette.title_settings(font_size, color)
	return result


static func button(text: String, on_pressed: Callable, disabled := false) -> Button:
	var result := Button.new()
	result.text = text
	result.disabled = disabled
	result.pressed.connect(on_pressed)
	return result


## The gold call-to-action button.
static func accent_button(text: String, on_pressed: Callable, disabled := false) -> Button:
	var result := button(text, on_pressed, disabled)
	result.theme_type_variation = &"AccentButton"
	return result


## A rounded chip with an icon and a value. The value Label is in meta "label".
static func chip_panel(
	icon_kind: StringName, text: String, font_size := 18, icon_color := Color.TRANSPARENT
) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.theme_type_variation = &"ChipPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	chip.add_child(row)
	row.add_child(GameIcon.make(icon_kind, font_size + 2, icon_color))
	var value := label(text, font_size)
	value.add_theme_font_override("font", Palette.BOLD_FONT)
	row.add_child(value)
	chip.set_meta(&"label", value)
	return chip


## A panel wrapping `child`, optionally with a colored top edge.
## Good, warning or bad tone for a win chance, by `StageFlow.win_band`.
static func odds_color(chance: float) -> Color:
	match StageFlow.win_band(chance):
		&"likely":
			return Palette.GOOD
		&"even":
			return Palette.WARN
	return Palette.BAD


## A chip named "Odds" with the win band of `chance`, estimated over `fights` simulated fights.
static func odds_chip(chance: float, fights: int, font_size := 16) -> PanelContainer:
	var band := String(StageFlow.win_band(chance)).capitalize()
	var chip := chip_panel(&"check", "Odds: %s" % band, font_size, odds_color(chance))
	chip.name = "Odds"
	chip.tooltip_text = (
		"Win rate of your current team over %d simulated fights: %d%%."
		% [fights, roundi(chance * 100)]
	)
	return chip


static func panel(child: Control, accent := Color.TRANSPARENT) -> PanelContainer:
	var result := PanelContainer.new()
	if accent.a > 0.0:
		result.add_theme_stylebox_override(
			"panel", Palette.panel_style(Color(Palette.PANEL, 0.92), Palette.LINE, 12, accent)
		)
	result.add_child(child)
	return result


## A thin gold line that fades out at both ends.
static func divider() -> TextureRect:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray(
		[Color(Palette.GOLD, 0.0), Color(Palette.GOLD, 0.55), Color(Palette.GOLD, 0.0)]
	)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 1
	var line := TextureRect.new()
	line.texture = texture
	line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	line.stretch_mode = TextureRect.STRETCH_SCALE
	line.custom_minimum_size.y = 1
	line.mouse_filter = MOUSE_FILTER_IGNORE
	return line


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


## Puts a GameIcon at the left edge of `target`, widening its left padding to fit.
## Call after setting theme_type_variation.
static func with_icon(
	target: Button, kind: StringName, px := 22, color := Color.TRANSPARENT
) -> Button:
	var gap := 10.0
	var left := target.get_theme_stylebox("normal").content_margin_left
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style: StyleBox = target.get_theme_stylebox(state).duplicate()
		style.content_margin_left += px + gap
		target.add_theme_stylebox_override(state, style)
	var icon := GameIcon.make(kind, px, color)
	icon.anchor_top = 0.5
	icon.anchor_bottom = 0.5
	icon.offset_left = left
	icon.offset_right = left + px
	icon.offset_top = -px / 2.0
	icon.offset_bottom = px / 2.0
	target.add_child(icon)
	return target


static func _format_amount(amount: int) -> String:
	var digits := str(absi(amount))
	var grouped := ""
	while digits.length() > 3:
		grouped = "," + digits.right(3) + grouped
		digits = digits.left(-3)
	return ("-" if amount < 0 else "") + digits + grouped


## A collection-mode card for an owned troop, with its built stats.
static func owned_card(id: StringName) -> TroopCard:
	var save := GameState.save
	var catalog := GameState.catalog
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	var card := TroopCard.new()
	card.setup_troop(
		catalog.troops[id],
		StageFlow.owned_stats(save, id, catalog),
		owned.level,
		owned.stars,
		catalog.balance.max_stars
	)
	var cost := Upgrades.star_cost(owned, catalog.balance)
	card.set_dupes(owned.dupes, cost.dupes + cost.shards if cost else 0)
	return card


## An open card-sized formation slot: dashed outline, a "+" badge, a caption and an optional
## hint. With `on_pressed` it is a button that lights up on hover; without, it is inert.
static func empty_slot(caption: String, hint := "", on_pressed := Callable()) -> Button:
	var slot := Button.new()
	slot.name = "EmptySlot"
	slot.custom_minimum_size = TroopCard.SIZE
	slot.focus_mode = Control.FOCUS_ALL if on_pressed.is_valid() else Control.FOCUS_NONE
	slot.disabled = not on_pressed.is_valid()
	if on_pressed.is_valid():
		slot.pressed.connect(on_pressed)
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := Palette.panel_style(Color(0, 0, 0, 0.25), Color.TRANSPARENT, 10)
		style.set_border_width_all(0)
		style.shadow_size = 0
		if state in ["hover", "focus", "pressed"]:
			style.bg_color = Color(Palette.GOLD, 0.07)
		slot.add_theme_stylebox_override(state, style)
	slot.draw.connect(_draw_empty_slot.bind(slot))
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot.add_child(box)
	var plus := label("+", 34, Palette.GOLD if on_pressed.is_valid() else Palette.MUTED)
	plus.add_theme_font_override("font", Palette.HEAVY_FONT)
	plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(plus)
	var text := label(caption, 16, Palette.TEXT if on_pressed.is_valid() else Palette.MUTED)
	text.name = "SlotCaption"
	text.add_theme_font_override("font", Palette.BOLD_FONT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(text)
	if hint:
		var hint_label := label(hint, 13, Palette.MUTED)
		hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(hint_label)
	return slot


static func _draw_empty_slot(slot: Button) -> void:
	var lit := slot.is_hovered() or slot.has_focus()
	var color := Color(Palette.GOLD, 0.8) if lit else Color(Palette.MUTED, 0.45)
	var r := Rect2(Vector2(3, 3), slot.size - Vector2(6, 6))
	var corners := [
		r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)
	]
	for i in 4:
		slot.draw_dashed_line(corners[i], corners[(i + 1) % 4], color, 2.0, 8.0)
	var center := slot.size / 2 - Vector2(0, 22)
	slot.draw_arc(center, 24, 0, TAU, 40, color, 2.0, true)


## The troop's art cropped to fill, or its initials on an element tint when it has none.
static func portrait(troop: TroopData) -> Control:
	var box := Control.new()
	box.clip_contents = true
	box.mouse_filter = MOUSE_FILTER_IGNORE
	if troop.art:
		var art := TextureRect.new()
		art.texture = troop.art
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_fill_ignore(art)
		box.add_child(art)
		return box
	var bg := ColorRect.new()
	bg.color = Palette.element(troop.element).darkened(0.55)
	_fill_ignore(bg)
	box.add_child(bg)
	var initials := ""
	for word in troop.display_name.split(" ", false).slice(-2):
		initials += word[0]
	var text := label(initials, 16, Palette.TEXT)
	text.add_theme_font_override("font", Palette.HEAVY_FONT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fill_ignore(text)
	box.add_child(text)
	return box


## A framed troop detail header with a showcase portrait, rarity gems, identity chips and
## optional extra tags/rows. Shared by the Troops and Index detail panes.
static func hero_header(
	troop: TroopData,
	extra_tags: Array[Control] = [],
	extra_rows: Array[Control] = [],
	dim_portrait := false
) -> PanelContainer:
	var rarity_color := Palette.rarity(troop.rarity)
	var bg := Palette.element(troop.element).lerp(Palette.PANEL, 0.88)
	var style := Palette.panel_style(Color(bg, 0.94), rarity_color, 12, rarity_color)
	style.border_width_top = 3
	style.set_content_margin_all(14)
	var frame := PanelContainer.new()
	frame.name = "HeroShowcase"
	frame.add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	frame.add_child(row)

	var art_frame := PanelContainer.new()
	art_frame.name = "HeroPortrait"
	art_frame.custom_minimum_size = Vector2(138, 146)
	art_frame.size_flags_vertical = SIZE_SHRINK_CENTER
	var art_style := StyleBoxFlat.new()
	art_style.bg_color = Color("0f1220")
	art_style.border_color = rarity_color
	art_style.set_border_width_all(2)
	art_style.set_corner_radius_all(10)
	art_style.set_content_margin_all(2)
	art_style.shadow_color = Color(rarity_color, 0.25)
	art_style.shadow_size = 8
	art_frame.add_theme_stylebox_override("panel", art_style)
	row.add_child(art_frame)

	var stage := Control.new()
	stage.clip_contents = true
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	art_frame.add_child(stage)
	var pic := portrait(troop)
	if dim_portrait:
		pic.modulate = Color(1, 1, 1, 0.55)
	_fill_ignore(pic)
	stage.add_child(pic)

	var gems := HBoxContainer.new()
	gems.name = "HeroGems"
	gems.mouse_filter = MOUSE_FILTER_IGNORE
	gems.add_theme_constant_override("separation", 2)
	gems.position = Vector2(6, 6)
	for _i in int(Palette.RARITY_GEMS.get(troop.rarity, 1)):
		gems.add_child(GameIcon.make(&"rarity_gem", 14, rarity_color))
	stage.add_child(gems)

	var elem_pill := PanelContainer.new()
	elem_pill.mouse_filter = MOUSE_FILTER_IGNORE
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color(Palette.INK, 0.78)
	pill_style.set_corner_radius_all(12)
	pill_style.set_content_margin_all(4)
	elem_pill.add_theme_stylebox_override("panel", pill_style)
	elem_pill.anchor_left = 1.0
	elem_pill.anchor_right = 1.0
	elem_pill.offset_left = -30
	elem_pill.offset_right = -4
	elem_pill.offset_top = 4
	elem_pill.offset_bottom = 30
	elem_pill.add_child(GameIcon.make(troop.element, 18))
	stage.add_child(elem_pill)

	var fam_pill := PanelContainer.new()
	fam_pill.mouse_filter = MOUSE_FILTER_IGNORE
	fam_pill.add_theme_stylebox_override("panel", pill_style)
	fam_pill.anchor_top = 1.0
	fam_pill.anchor_bottom = 1.0
	fam_pill.offset_left = 4
	fam_pill.offset_right = 30
	fam_pill.offset_top = -30
	fam_pill.offset_bottom = -4
	fam_pill.add_child(GameIcon.make(troop.family, 18))
	stage.add_child(fam_pill)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 8)
	row.add_child(info)

	var title := heading(troop.display_name, 32, rarity_color)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)

	var tags := HFlowContainer.new()
	tags.add_theme_constant_override("h_separation", 8)
	tags.add_theme_constant_override("v_separation", 6)
	info.add_child(tags)
	tags.add_child(chip_panel(&"crystals", String(troop.rarity).capitalize(), 15, rarity_color))
	tags.add_child(chip_panel(ROLE_ICONS[troop.role], String(troop.role).capitalize(), 15))
	tags.add_child(chip_panel(troop.element, String(troop.element).capitalize(), 15))
	tags.add_child(chip_panel(troop.family, family_name(troop.family), 15))
	for extra_tag in extra_tags:
		tags.add_child(extra_tag)
	for extra_row in extra_rows:
		info.add_child(extra_row)
	return frame


static func _fill_ignore(node: Control) -> void:
	node.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	node.mouse_filter = MOUSE_FILTER_IGNORE


## The 8 stats as a 4-column icon grid.
static func stat_grid(stats: StatBlock) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	var values := stat_values(stats)
	for i in STAT_ROWS.size():
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 6)
		cell.custom_minimum_size.x = 150
		cell.add_child(GameIcon.make(STAT_ROWS[i][0], 16))
		cell.add_child(label(STAT_ROWS[i][1], 15, Palette.MUTED))
		var value := label(values[i], 17)
		value.size_flags_horizontal = SIZE_EXPAND_FILL
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cell.add_child(value)
		grid.add_child(cell)
	return grid


static func stat_values(stats: StatBlock) -> Array[String]:
	return [
		str(stats.hp),
		str(stats.atk),
		str(stats.def),
		str(stats.spd),
		"%d%%" % roundi(stats.crit_rate * 100),
		"×%.2f" % stats.crit_dmg,
		"%d%%" % roundi(stats.effectiveness * 100),
		"%d%%" % roundi(stats.resistance * 100),
	]


static func family_name(family: StringName) -> String:
	var data := GameState.catalog.balance.family(family)
	return data.display_name if data else String(family).capitalize()


static func gear_stats(piece: GearData) -> String:
	return stat_bonus_text(piece.stats)


static func stat_bonus_text(s: StatBlock) -> String:
	var parts := PackedStringArray()
	if s.hp:
		parts.append("HP+%d" % s.hp)
	if s.atk:
		parts.append("ATK+%d" % s.atk)
	if s.def:
		parts.append("DEF+%d" % s.def)
	if s.spd:
		parts.append("SPD+%d" % s.spd)
	if s.crit_rate:
		parts.append("Crit+%d%%" % roundi(s.crit_rate * 100))
	if s.crit_dmg:
		parts.append("CritDmg+%d%%" % roundi(s.crit_dmg * 100))
	if s.effectiveness:
		parts.append("Eff+%d%%" % roundi(s.effectiveness * 100))
	if s.resistance:
		parts.append("Res+%d%%" % roundi(s.resistance * 100))
	return " ".join(parts)
