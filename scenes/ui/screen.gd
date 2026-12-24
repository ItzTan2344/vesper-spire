class_name Screen
extends Control
## Base for menu screens: animated backdrop, side menu, top bar (title, currency chips) and a
## content area. Subclasses fill `content` in refresh(), which reruns whenever the save changes.

## Size of a `troop_tile` and the height of its art.
const TILE := Vector2(86, 112)
const TILE_ART := 68.0
const BACKDROP_SHADER := preload("res://assets/shaders/backdrop.gdshader")
## Dims every menu backdrop. Battles build their own and keep full brightness.
const BACKDROP_LIGHT := 0.85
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

## Shared by every `empty_tile`, since a roster holds dozens.
static var _tile_bare := StyleBoxEmpty.new()
static var _tile_lit: StyleBoxFlat

var content: VBoxContainer
var top_bar: HBoxContainer

## Currency id → the Label showing its amount.
var _currency_labels := {}
var _backdrop: ColorRect
var _dialog_scrim: ColorRect
var _side_menu: SideMenu


func _ready() -> void:
	Sfx.play_music(&"menu")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_backdrop = backdrop(_backdrop_glow())
	var sky := _backdrop.material as ShaderMaterial
	sky.set_shader_parameter("top_color", Palette.PANEL_HI.lerp(_backdrop_glow(), 0.3))
	sky.set_shader_parameter("bottom_color", Palette.INK)
	sky.set_shader_parameter("brightness", BACKDROP_LIGHT)
	add_child(_backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	if _has_menu():
		margin.offset_left = SideMenu.WIDTH
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)

	top_bar = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 14)
	column.add_child(top_bar)
	var title := Label.new()
	title.text = _title()
	title.label_settings = Palette.title_settings(36)
	top_bar.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	top_bar.add_child(spacer)
	for currency in StageReward.CURRENCIES:
		var chip := chip_panel(currency, "0")
		chip.tooltip_text = CURRENCY_NAMES[currency]
		top_bar.add_child(chip)
		_currency_labels[currency] = chip.get_meta(&"label")

	content = VBoxContainer.new()
	content.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	column.add_child(content)

	if _has_menu():
		_side_menu = SideMenu.new()
		add_child(_side_menu)
		_side_menu.setup(scene_file_path)

	_dialog_scrim = ColorRect.new()
	_dialog_scrim.name = "DialogScrim"
	_dialog_scrim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dialog_scrim.color = Color(Palette.INK, 0.7)
	_dialog_scrim.mouse_filter = MOUSE_FILTER_STOP
	_dialog_scrim.z_index = 100
	_dialog_scrim.visible = false
	add_child(_dialog_scrim)
	for child in get_children():
		_watch_dialog(child)
	child_entered_tree.connect(_watch_dialog)

	GameState.changed.connect(_on_changed)
	_on_changed()
	if not GameState.room_change.is_busy():
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.2)


func _title() -> String:
	return ""


## Whether the side menu shows. The Hub is a menu itself, so it turns this off.
func _has_menu() -> bool:
	return true


## The backdrop's glow, in the room's own color.
func _backdrop_glow() -> Color:
	return Palette.room(RoomChange.room_of(scene_file_path)).lerp(Palette.WARN, 0.25)


## Rebuilds the content from GameState.save. Override in each screen.
func refresh() -> void:
	pass


func _on_changed() -> void:
	var save := GameState.save
	for currency in StageReward.CURRENCIES:
		_currency_labels[currency].text = _format_amount(save.get(currency))
	if _side_menu:
		_side_menu.show_notices(Notices.for_save(save, GameState.catalog))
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


## The chapter's battle sky, warmed toward the menu purple so it never reads as black.
static func apply_menu_sky(
	rect: ColorRect, chapter: ChapterData, horizon: float, glow_center: Vector2
) -> void:
	apply_chapter_sky(rect, chapter, horizon, glow_center)
	var sky := rect.material as ShaderMaterial
	sky.set_shader_parameter("top_color", chapter.arena_top.lerp(Palette.PANEL_HI, 0.7))
	sky.set_shader_parameter("bottom_color", chapter.arena_bottom.lerp(Palette.INK, 0.8))
	sky.set_shader_parameter("ridge_color", chapter.arena_ridge.lerp(Palette.INK, 0.7))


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


## The main action of a side panel: a tall gold button in the title font.
static func big_button(text: String, on_press: Callable, disabled := false) -> Button:
	var result := accent_button(text, on_press, disabled)
	result.custom_minimum_size.y = 58
	result.add_theme_font_override("font", Palette.DISPLAY_FONT)
	result.add_theme_font_size_override("font_size", 28)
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


static func panel(child: Control, accent := Color.TRANSPARENT) -> PanelContainer:
	var result := PanelContainer.new()
	if accent.a > 0.0:
		result.add_theme_stylebox_override(
			"panel", Palette.panel_style(Color(Palette.PANEL, 0.92), Palette.LINE, 12, accent)
		)
	result.add_child(child)
	return result


## A solid panel down the right edge, `width` wide, behind the screen's content. Hides the top
## bar's divider. Keep the content over it `width - 48` wide to leave an even margin.
func add_side_panel(width: float) -> Panel:
	var side := Panel.new()
	side.name = "SidePanel"
	side.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	side.offset_left = -width
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.PANEL
	style.border_color = Palette.LINE
	style.border_width_left = 2
	side.add_theme_stylebox_override("panel", style)
	add_child(side)
	move_child(side, _backdrop.get_index() + 1)
	return side


## A dusk sky over the whole backdrop.
func add_sky() -> DuskSky:
	var sky := DuskSky.new()
	sky.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sky.offset_left = SideMenu.WIDTH
	add_child(sky)
	move_child(sky, _backdrop.get_index() + 1)
	return sky


## One round toggle per element. `on_pick` gets the chosen element, or &"" when none is on.
static func element_filter(chosen: StringName, on_pick: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "ElementFilter"
	row.add_theme_constant_override("separation", 6)
	var group := ButtonGroup.new()
	group.allow_unpress = true
	for element: StringName in Palette.ELEMENTS:
		var toggle := Button.new()
		toggle.name = "Element_%s" % element
		toggle.toggle_mode = true
		toggle.button_pressed = element == chosen
		toggle.button_group = group
		toggle.custom_minimum_size = Vector2(36, 36)
		toggle.size_flags_vertical = SIZE_SHRINK_CENTER
		toggle.tooltip_text = String(element).capitalize()
		center_icon(toggle, element, 20)
		toggle.pressed.connect(
			func() -> void: on_pick.call(element if toggle.button_pressed else &"")
		)
		row.add_child(toggle)
	return row


## Puts a GameIcon in the middle of `target`.
static func center_icon(
	target: Control, kind: StringName, px: float, color := Color.TRANSPARENT
) -> void:
	var icon := GameIcon.make(kind, px, color)
	icon.set_anchors_preset(PRESET_CENTER)
	icon.offset_left = -px / 2.0
	icon.offset_right = px / 2.0
	icon.offset_top = -px / 2.0
	icon.offset_bottom = px / 2.0
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	target.add_child(icon)


## A drop-down of `items` ([id, name] pairs) that keeps `caption` on its face.
static func menu_picker(caption: String, items: Array, on_pick: Callable) -> MenuButton:
	var menu := MenuButton.new()
	menu.text = "%s ▾" % caption
	menu.flat = false
	menu.custom_minimum_size.y = 36
	menu.size_flags_vertical = SIZE_SHRINK_CENTER
	var popup := menu.get_popup()
	for i in items.size():
		popup.add_item(items[i][1], i)
	popup.id_pressed.connect(func(idx: int) -> void: on_pick.call(items[idx][0]))
	return menu


## [id, name] pairs for a role `menu_picker`, starting with "All roles".
static func role_items() -> Array:
	var items: Array = [[&"", "All roles"]]
	for role: StringName in TroopData.ROLES:
		items.append([role, String(role).capitalize()])
	return items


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


## A collection-mode card for an owned troop, with its built stats. Sideways with a `slot_name`.
static func owned_card(id: StringName, slot_name := "") -> TroopCard:
	var save := GameState.save
	var catalog := GameState.catalog
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	var card := TroopCard.new()
	card.setup_troop(
		catalog.troops[id],
		StageFlow.owned_stats(save, id, catalog),
		owned.level,
		owned.stars,
		catalog.balance.max_stars,
		slot_name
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
		var style := Palette.panel_style(Color(Palette.PANEL, 0.5), Color.TRANSPARENT, 10)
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
	var color := Palette.GOLD if lit else Color(Palette.GOLD, 0.6)
	if slot.disabled:
		color = Color(Palette.MUTED, 0.45)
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
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	var values := stat_values(stats)
	for i in STAT_ROWS.size():
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 6)
		cell.custom_minimum_size.x = 134
		cell.size_flags_horizontal = SIZE_EXPAND_FILL
		cell.add_child(GameIcon.make(STAT_ROWS[i][0], 16))
		cell.add_child(label(STAT_ROWS[i][1], 15, Palette.MUTED))
		var value := label(values[i], 17)
		value.size_flags_horizontal = SIZE_EXPAND_FILL
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cell.add_child(value)
		grid.add_child(cell)
	return grid


## A stat's name over its value, for a one-line row of stats.
static func stat_cell(stat_name: String, value: String) -> VBoxContainer:
	var cell := VBoxContainer.new()
	cell.size_flags_horizontal = SIZE_EXPAND_FILL
	cell.add_theme_constant_override("separation", -2)
	var caption := label(stat_name, 15, Palette.MUTED)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.add_child(caption)
	var amount := label(value, 18)
	amount.add_theme_font_override("font", Palette.BOLD_FONT)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.add_child(amount)
	return cell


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


## A troop's name without its family tag, for tight places: "Cinder Ghoul". A name that would
## be left with one word stays whole: "Anima Master".
static func short_name(troop: TroopData) -> String:
	var data := GameState.catalog.balance.family(troop.family)
	var rest := troop.display_name.trim_prefix(data.name_tag + " ") if data else ""
	return rest if rest.contains(" ") else troop.display_name


## A small portrait button: art in its rarity frame, the element and the short name.
static func troop_tile(troop: TroopData, on_press: Callable, disabled := false) -> Button:
	var entry := empty_tile(on_press, disabled)
	fill_tile(entry, troop)
	return entry


## A `troop_tile` with nothing on it yet. `fill_tile` draws the troop.
static func empty_tile(on_press: Callable, disabled := false) -> Button:
	var entry := button("", on_press, disabled)
	entry.custom_minimum_size = TILE
	if not _tile_lit:
		_tile_lit = StyleBoxFlat.new()
		_tile_lit.bg_color = Color(Palette.GOLD, 0.16)
		_tile_lit.set_corner_radius_all(8)
		_tile_lit.set_expand_margin_all(3)
	entry.begin_bulk_theme_override()
	for state in ["normal", "disabled"]:
		entry.add_theme_stylebox_override(state, _tile_bare)
	for state in ["hover", "pressed", "focus"]:
		entry.add_theme_stylebox_override(state, _tile_lit)
	entry.end_bulk_theme_override()
	return entry


static func fill_tile(entry: Button, troop: TroopData) -> void:
	var art := framed_portrait(troop, Vector2(TILE.x, TILE_ART))
	entry.add_child(art)
	var element := GameIcon.make(troop.element, 16)
	element.position = Vector2(TILE.x - 21, 5)
	entry.add_child(element)
	var title := label(short_name(troop), 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.add_theme_constant_override("line_spacing", -3)
	title.set_anchors_preset(PRESET_FULL_RECT)
	title.offset_left = -3
	title.offset_right = 3
	title.offset_top = TILE_ART + 3
	entry.add_child(title)
	for control: Control in entry.find_children("*", "Control", true, false):
		control.mouse_filter = MOUSE_FILTER_IGNORE


## Troop art of `area` pixels with its rarity color as a thin frame.
static func framed_portrait(troop: TroopData, area: Vector2) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = area
	holder.size = area
	var art := portrait(troop)
	art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	art.mouse_filter = MOUSE_FILTER_IGNORE
	holder.add_child(art)
	var frame := Panel.new()
	frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	var edge := StyleBoxFlat.new()
	edge.draw_center = false
	edge.border_color = Palette.rarity(troop.rarity)
	edge.set_border_width_all(2)
	edge.set_corner_radius_all(4)
	frame.add_theme_stylebox_override("panel", edge)
	holder.add_child(frame)
	return holder


## An amount of a currency: its icon and a bold number, without a frame.
static func amount(currency: StringName, value: int, px := 16) -> HBoxContainer:
	var pair := HBoxContainer.new()
	pair.tooltip_text = CURRENCY_NAMES[currency]
	pair.add_theme_constant_override("separation", 4)
	pair.add_child(GameIcon.make(currency, px + 2))
	var number := label(_format_amount(value), px)
	number.add_theme_font_override("font", Palette.BOLD_FONT)
	pair.add_child(number)
	return pair


## Small dark text on a gold pill, such as "New" or "Front".
static func gold_tag(text: String) -> Label:
	var tag := label(text, 12, Palette.INK)
	tag.add_theme_font_override("font", Palette.BOLD_FONT)
	var pill := StyleBoxFlat.new()
	pill.bg_color = Palette.GOLD
	pill.set_corner_radius_all(8)
	pill.content_margin_left = 6
	pill.content_margin_right = 6
	tag.add_theme_stylebox_override("normal", pill)
	return tag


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
