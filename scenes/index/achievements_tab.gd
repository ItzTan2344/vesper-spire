class_name IndexAchievementsTab
extends RefCounted
## Builds the Index screen's Achievements tab: twelve medals per spread, filled in once earned.

const PER_SPREAD := 12
const STAMP_GAP := 0.22


static func spreads() -> int:
	return maxi(1, ceili(float(GameState.catalog.achievements.size()) / PER_SPREAD))


## The spread that holds the first of `fresh`, or the first spread.
static func spread_of(fresh: Array) -> int:
	if fresh.is_empty():
		return 0
	@warning_ignore("integer_division")
	return maxi(0, GameState.catalog.achievements.find(fresh[0])) / PER_SPREAD


static func build(parent: Control, spread: int, fresh: Array, turn: Callable) -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var total := catalog.achievements.size()
	var earned := Achievements.earned_count(save, catalog)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.add_child(Parchment.heading("Achievements", 28))
	if fresh:
		head.add_child(Screen.chip_panel(&"star", "%d new" % fresh.size(), 15, Palette.GOLD))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(220, 8)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = maxi(total, 1)
	bar.value = earned
	head.add_child(bar)
	head.add_child(Parchment.heading("%d of %d earned" % [earned, total], 22))
	parent.add_child(head)

	var grid := GridContainer.new()
	grid.name = "AchievementGrid"
	grid.columns = 6
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 4)
	var stamped := 0
	for i in total:
		var achievement := catalog.achievements[i]
		var is_new := achievement in fresh
		var cell := _cell(achievement, i, is_new)
		@warning_ignore("integer_division")
		cell.visible = i / PER_SPREAD == spread
		grid.add_child(cell)
		if is_new and cell.visible:
			(cell.get_child(0) as Medal).stamp.call_deferred(0.5 + stamped * STAMP_GAP)
			stamped += 1
	parent.add_child(grid)
	var links := IndexFamiliesTab.page_links("‹ Back", "More medals ›", turn.bind(-1), turn.bind(1))
	(links.get_node("PrevPage") as Button).disabled = spread == 0
	(links.get_node("NextPage") as Button).disabled = spread == spreads() - 1
	parent.add_child(links)


static func _cell(achievement: AchievementData, at: int, is_new: bool) -> VBoxContainer:
	var save := GameState.save
	var catalog := GameState.catalog
	var goal := Achievements.goal(catalog, achievement)
	var value := mini(Achievements.value(save, catalog, achievement.stat), goal)
	var done := value >= goal
	var cell := VBoxContainer.new()
	cell.name = "Achievement_" + String(achievement.id)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cell.add_theme_constant_override("separation", 0)
	cell.add_child(Medal.new(achievement.icon, done, at))
	var title := Parchment.heading(
		achievement.display_name, 18, Parchment.INK if done else Parchment.SOFT
	)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.add_child(title)
	var about := Screen.label(achievement.description, 14, Palette.TEXT if done else Palette.MUTED)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.add_theme_constant_override("line_spacing", -3)
	cell.add_child(about)
	if is_new:
		var chip := Screen.label("NEW", 14, Palette.GOOD)
		chip.name = "NewChip"
		chip.add_theme_font_override("font", Palette.HEAVY_FONT)
		chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(chip)
	elif not done:
		cell.add_child(_progress(value, goal))
	return cell


static func _progress(value: int, goal: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(76, 6)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = goal
	bar.value = value
	row.add_child(bar)
	row.add_child(Screen.label("%d / %d" % [value, goal], 13, Palette.MUTED))
	return row
