class_name MedalView
extends RefCounted
## Builds the stage medal displays: row pips, the preview checklist and the results chips.


## One small star per medal, gold once earned.
static func pips(stage: StageData) -> Control:
	var row := HBoxContainer.new()
	row.name = "MedalPips"
	row.add_theme_constant_override("separation", 3)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var lines := PackedStringArray()
	for medal in Medals.for_stage(stage, GameState.catalog):
		var earned := Medals.has(GameState.save, stage, medal)
		row.add_child(GameIcon.make(&"star", 17, Palette.GOLD if earned else Palette.LINE))
		var state := "Earned" if earned else "Not earned"
		lines.append("%s: %s (%s)" % [medal.display_name, medal.description, state])
	row.tooltip_text = "\n".join(lines)
	return row


static func checklist(stage: StageData) -> Control:
	var box := VBoxContainer.new()
	box.name = "MedalChecklist"
	box.add_theme_constant_override("separation", 6)
	box.add_child(Screen.heading("Medals", 20))
	for medal in Medals.for_stage(stage, GameState.catalog):
		var earned := Medals.has(GameState.save, stage, medal)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_child(GameIcon.make(&"star", 20, Palette.GOLD if earned else Palette.LINE))
		var title := Screen.label(medal.display_name, 17, Palette.GOLD if earned else Palette.TEXT)
		title.custom_minimum_size.x = 110
		row.add_child(title)
		var text := Screen.label(medal.description, 15, Palette.MUTED)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		box.add_child(row)
	return Screen.panel(box)


## A chip per medal after a win, with the ones earned just now marked.
static func result_chips(stage: StageData, fresh: Array[MedalData]) -> Control:
	var row := HFlowContainer.new()
	row.name = "MedalChips"
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	for medal in Medals.for_stage(stage, GameState.catalog):
		var earned := Medals.has(GameState.save, stage, medal)
		var text := "New medal: %s" % medal.display_name if fresh.has(medal) else medal.display_name
		var chip := Screen.chip_panel(&"star", text, 16, Palette.GOLD if earned else Palette.LINE)
		chip.tooltip_text = medal.description
		if not earned:
			chip.modulate = Color(1, 1, 1, 0.6)
		row.add_child(chip)
	return row
