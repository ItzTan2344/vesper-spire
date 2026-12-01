extends Screen
## Main menu: the game's title, the current team and big links to every screen.

const TEAM := "res://scenes/team/team.tscn"
const LINKS := [
	["Stages", "res://scenes/stages/stages.tscn", &"atk"],
	["Summon", "res://scenes/summon/summon.tscn", &"crystals"],
	["Troops", "res://scenes/troops/troops.tscn", &"star"],
	["Team", TEAM, &"def"],
	["Index", "res://scenes/index/index.tscn", &"check"],
	["Settings", "res://scenes/settings/settings.tscn", &"cog"],
]
const BADGE_TOOLTIP_LINES := 8


func _has_back() -> bool:
	return false


func refresh() -> void:
	clear(content)
	var row := HBoxContainer.new()
	row.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 40)
	content.add_child(row)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 6)
	row.add_child(left)
	left.add_child(heading("Vesper Spire", 88))
	var tagline := label("Summon. Build your four. Watch them clash.", 22, Palette.MUTED)
	left.add_child(tagline)
	var gap := Control.new()
	gap.custom_minimum_size.y = 26
	left.add_child(gap)
	left.add_child(heading("Your team", 26, Palette.TEXT))
	var team := HBoxContainer.new()
	team.add_theme_constant_override("separation", 12)
	left.add_child(team)
	var save := GameState.save
	for slot in PlayerSave.TEAM_SIZE:
		var id: StringName = save.team[slot]
		var holder := VBoxContainer.new()
		holder.add_theme_constant_override("separation", 4)
		var caption := label(SLOT_NAMES[slot].to_upper(), 13, Palette.MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		holder.add_child(caption)
		holder.add_child(
			(
				owned_card(id)
				if id
				else empty_slot("Add troop", SLOT_HINTS[slot], GameState.change_screen.bind(TEAM))
			)
		)
		team.add_child(holder)
	left.add_child(_next_stage_hint())

	var menu := VBoxContainer.new()
	menu.custom_minimum_size.x = 340
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_theme_constant_override("separation", 12)
	row.add_child(menu)
	var notices := Notices.for_save(save, GameState.catalog)
	for link: Array in LINKS:
		var tile := button(link[0], GameState.change_screen.bind(link[1]))
		tile.theme_type_variation = &"TileButton"
		tile.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tile.custom_minimum_size.y = 68
		menu.add_child(with_icon(tile, link[2], 30))
		if notices.has(link[0]):
			_add_badge(tile, notices[link[0]])
	var quit := button("Quit", get_tree().quit)
	quit.custom_minimum_size.y = 44
	menu.add_child(quit)
	menu.get_child(0).grab_focus.call_deferred()


## A count pill at the tile's right edge. Hovering the tile lists what is ready.
func _add_badge(tile: Button, notice: Dictionary) -> void:
	var badge := chip_panel(&"check", str(notice.count), 16, Palette.GOLD)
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


func _next_stage_hint() -> Label:
	var save := GameState.save
	var text := "Every chapter cleared. Repeat stages to grow stronger."
	for stage in GameState.catalog.stages:
		if not save.cleared.has(stage.id):
			text = "Next battle:  %s  (Lv %d)" % [stage.display_name, stage.level]
			break
	var hint := label(text, 18, Palette.GOLD)
	hint.add_theme_constant_override("line_spacing", 0)
	return hint
