class_name IndexFamiliesTab
extends RefCounted
## Builds the Index screen's Families tab: one spread per family, its crest and bonuses on the
## left page and its members' portraits on the right.

const TILTS := [-0.02, 0.015, 0.008, 0.026, 0.022, -0.012, 0.014, -0.02]
const CREST := 210.0


## Shows family number `at`. `open` gets a troop id, `turn` a step to another family.
static func build(parent: Control, at: int, open: Callable, turn: Callable) -> void:
	var families := GameState.catalog.balance.families
	var spread := HBoxContainer.new()
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation", 56)
	parent.add_child(spread)
	spread.add_child(_crest_page(families[at], at, families.size()))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.add_child(right)
	right.add_child(_members(families[at], open))
	var before: FamilyData = families[posmod(at - 1, families.size())]
	var after: FamilyData = families[(at + 1) % families.size()]
	var links := page_links(
		"‹ " + before.display_name, after.display_name + " ›", turn.bind(-1), turn.bind(1)
	)
	right.add_child(links)


## The two links at the foot of a page, named PrevPage and NextPage.
static func page_links(
	before: String, after: String, back: Callable, forward: Callable
) -> HBoxContainer:
	var row := HBoxContainer.new()
	for link: Array in [["PrevPage", before, back], ["NextPage", after, forward]]:
		var button := Button.new()
		button.name = link[0]
		button.text = link[1]
		button.pressed.connect(link[2])
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed", "disabled"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.add_theme_font_override("font", Palette.DISPLAY_FONT)
		button.add_theme_font_size_override("font_size", 22)
		button.add_theme_color_override("font_color", Parchment.ACCENT)
		button.add_theme_color_override("font_hover_color", Parchment.INK)
		button.add_theme_color_override("font_pressed_color", Parchment.INK)
		button.add_theme_color_override("font_focus_color", Parchment.ACCENT)
		button.add_theme_color_override("font_disabled_color", Color(Parchment.SOFT, 0.35))
		row.add_child(button)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	row.move_child(gap, 1)
	return row


static func _crest_page(family: FamilyData, at: int, total: int) -> Control:
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_theme_constant_override("separation", 4)
	var crest := Control.new()
	crest.custom_minimum_size = Vector2.ONE * CREST
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	crest.draw.connect(_draw_crest.bind(crest, Palette.FAMILIES.get(family.id, Parchment.SOFT)))
	Screen.center_icon(crest, family.id, 66, Palette.GOLD_LIT)
	page.add_child(crest)
	var title := Parchment.heading(family.display_name, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(title)
	var place := Screen.label("Family %d of %d" % [at + 1, total], 16, Palette.MUTED)
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(place)
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	page.add_child(gap)
	for bonus in family.bonuses:
		var line := HBoxContainer.new()
		line.custom_minimum_size.x = 380
		line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		line.add_theme_constant_override("separation", 10)
		line.add_child(_bold("%d members" % bonus.members))
		var dots := Control.new()
		dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dots.custom_minimum_size.x = 30
		dots.draw.connect(
			func() -> void:
				var y := dots.size.y - 8
				for i in floori(dots.size.x / 5):
					dots.draw_rect(Rect2(i * 5, y, 2, 2), Parchment.SOFT)
		)
		line.add_child(dots)
		line.add_child(_bold(SkillText.family_bonus(bonus)))
		page.add_child(line)
	var note := Screen.label("Team bonuses, for family members only", 15, Palette.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(note)
	return page


static func _bold(text: String) -> Label:
	var result := Screen.label(text, 19)
	result.add_theme_font_override("font", Palette.BOLD_FONT)
	return result


static func _draw_crest(crest: Control, color: Color) -> void:
	var middle := crest.size / 2
	var reach := CREST / 2 - 2
	Engraving.ring(crest, middle, reach, 1.2, Parchment.SOFT)
	Engraving.rays(crest, middle, reach * 0.6, reach - 5, 72, 1.0, 0.72, Parchment.SOFT)
	crest.draw_circle(middle, reach * 0.55, Parchment.SOFT, true, -1.0, true)
	crest.draw_circle(middle, reach * 0.52, color.darkened(0.12), true, -1.0, true)
	Engraving.ring(crest, middle, reach * 0.46, 1.2, Color(Palette.GOLD_LIT, 0.8))


static func _members(family: FamilyData, open: Callable) -> Control:
	var catalog := GameState.catalog
	var ids: Array = catalog.troops.keys().filter(
		func(id: StringName) -> bool: return catalog.troops[id].family == family.id
	)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var grid := GridContainer.new()
	grid.columns = 4 if ids.size() <= 8 else 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 14)
	center.add_child(grid)
	var area := Vector2(114, 182) if grid.columns == 4 else Vector2(92, 164)
	for i in ids.size():
		grid.add_child(_picture(catalog.troops[ids[i]], area, TILTS[i % TILTS.size()], open))
	return center


## A portrait stuck on the page like an old photograph.
static func _picture(troop: TroopData, area: Vector2, tilt: float, open: Callable) -> Button:
	var card := Button.new()
	card.name = "Member_%s" % troop.id
	card.tooltip_text = "See %s" % troop.display_name
	card.custom_minimum_size = area
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.pressed.connect(open.bind(troop.id))
	for lit in [false, true]:
		var paper := StyleBoxFlat.new()
		paper.bg_color = Color("fffaf0") if lit else Color("f9eccb")
		paper.border_color = Parchment.ACCENT if lit else Parchment.EDGE
		paper.set_border_width_all(2 if lit else 1)
		paper.shadow_color = Color(Parchment.INK, 0.35)
		paper.shadow_size = 5
		paper.shadow_offset = Vector2(1, 3)
		for state: String in ["hover", "pressed", "focus"] if lit else ["normal"]:
			card.add_theme_stylebox_override(state, paper)
	card.offset_transform_enabled = true
	card.offset_transform_rotation = tilt
	var art := Screen.portrait(troop)
	art.position = Vector2(6, 6)
	art.size = Vector2(area.x - 12, area.y - 60)
	card.add_child(art)
	var title := Parchment.heading(Screen.short_name(troop), 17)
	title.label_settings = title.label_settings.duplicate()
	title.label_settings.line_spacing = -5
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.position = Vector2(3, area.y - 52)
	title.size = Vector2(area.x - 6, 50)
	card.add_child(title)
	return card
