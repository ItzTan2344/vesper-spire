class_name TrialPanel
extends VBoxContainer
## The Spire's Trial side panel: this week's Colossus, its weaknesses, the player's scores and
## the Challenge button. Display only; the rules are in `Trial`.

signal challenge(stage: StageData)


func setup(save: PlayerSave, catalog: Catalog) -> TrialPanel:
	name = "TrialPanel"
	add_theme_constant_override("separation", 12)
	var stage := Trial.stage_for(catalog)
	var boss: TroopData = StageFlow.enemy_team(stage, catalog.balance)[0]
	var title := Screen.heading(boss.display_name, 30, Palette.TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(title)
	var days := Trial.days_left()
	add_child(
		Screen.label(
			"This week's Colossus, %d day%s left" % [days, "" if days == 1 else "s"],
			16,
			Palette.MUTED
		)
	)
	var tags := HFlowContainer.new()
	tags.add_theme_constant_override("h_separation", 6)
	tags.add_child(
		Screen.chip_panel(&"hp", "%s HP" % Screen._format_amount(boss.base_stats.hp), 15)
	)
	tags.add_child(Screen.chip_panel(&"up", "Lv %d" % stage.level, 15, Palette.GOLD))
	tags.add_child(Screen.chip_panel(boss.family, Screen.family_name(boss.family), 15))
	add_child(tags)
	var weak_row := HFlowContainer.new()
	weak_row.name = "Weaknesses"
	weak_row.add_theme_constant_override("h_separation", 8)
	weak_row.add_child(Screen.label("Weak to", 16, Palette.MUTED))
	for element in Trial.weaknesses(boss, catalog.balance):
		weak_row.add_child(Screen.chip_panel(element, String(element).capitalize(), 15))
	add_child(weak_row)
	var rules := Screen.label(
		(
			(
				"Deal as much damage as you can before round %d. The Trial pays no rewards: it is "
				+ "a test of your best team."
			)
			% catalog.balance.round_cap
		),
		17
	)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(rules)
	add_child(Screen.divider())

	var scores := HBoxContainer.new()
	add_child(scores)
	scores.add_child(_score("BestThisWeek", "Best this week", Trial.best_this_week(save)))
	scores.add_child(_score("Record", "All-time record", save.trial_record))
	var spacer := Control.new()
	spacer.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(spacer)
	var go := Screen.big_button(
		"Challenge", challenge.emit.bind(stage), not StageFlow.has_team(save)
	)
	go.name = "Challenge"
	if go.disabled:
		go.tooltip_text = "Put at least one troop on your team first."
	add_child(go)
	return self


static func _score(node_name: String, caption: String, value: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = node_name
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	box.add_child(Screen.label(caption, 15, Palette.MUTED))
	var number := Screen.label(Screen._format_amount(value) if value else "—", 34, Palette.GOLD)
	number.name = "Value"
	number.add_theme_font_override("font", Palette.HEAVY_FONT)
	box.add_child(number)
	return box
