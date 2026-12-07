class_name TrialPanel
extends HBoxContainer
## The Spire's Trial tab: this week's Colossus, its weaknesses, the player's scores and the
## Challenge button. Display only; the rules are in `Trial`.

signal challenge(stage: StageData)


func setup(save: PlayerSave, catalog: Catalog) -> TrialPanel:
	name = "TrialPanel"
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 24)
	var stage := Trial.stage_for(catalog)
	var boss: TroopData = StageFlow.enemy_team(stage, catalog.balance)[0]

	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 14)
	add_child(left)
	left.add_child(Screen.heading("This week's Colossus", 22))
	var tags: Array[Control] = [
		Screen.chip_panel(&"up", "Lv %d" % stage.level, 15, Palette.GOLD),
		Screen.chip_panel(&"hp", "%s HP" % Screen._format_amount(boss.base_stats.hp), 15),
	]
	var weak_row := HFlowContainer.new()
	weak_row.name = "Weaknesses"
	weak_row.add_theme_constant_override("h_separation", 8)
	weak_row.add_child(Screen.label("Weak to", 15, Palette.MUTED))
	for element in Trial.weaknesses(boss, catalog.balance):
		weak_row.add_child(Screen.chip_panel(element, String(element).capitalize(), 14))
	var rows: Array[Control] = [weak_row]
	left.add_child(Screen.hero_header(boss, tags, rows))
	var rules := Screen.label(
		(
			(
				"One giant foe, a new one every week. Deal as much damage as you can before round "
				+ "%d. The Trial pays no rewards: it is a test of your best team."
			)
			% catalog.balance.round_cap
		),
		16,
		Palette.MUTED
	)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(rules)

	var card := VBoxContainer.new()
	card.custom_minimum_size.x = 360
	card.add_theme_constant_override("separation", 12)
	card.add_child(Screen.heading("Your scores", 22))
	card.add_child(_score("BestThisWeek", "Best this week", Trial.best_this_week(save)))
	card.add_child(_score("Record", "All-time record", save.trial_record))
	var days := Trial.days_left()
	card.add_child(
		Screen.chip_panel(
			&"hourglass", "New Colossus in %d day%s" % [days, "" if days == 1 else "s"], 15
		)
	)
	var go := Screen.accent_button("Challenge", challenge.emit.bind(stage))
	go.name = "Challenge"
	go.custom_minimum_size.y = 52
	go.disabled = not StageFlow.has_team(save)
	if go.disabled:
		go.tooltip_text = "Put at least one troop on your team first."
	card.add_child(go)
	var holder := Screen.panel(card, Palette.OMEN)
	holder.size_flags_vertical = SIZE_SHRINK_BEGIN
	add_child(holder)
	return self


static func _score(node_name: String, caption: String, value: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = node_name
	box.add_child(Screen.label(caption, 15, Palette.MUTED))
	var number := Screen.label(Screen._format_amount(value) if value else "—", 34, Palette.GOLD)
	number.name = "Value"
	number.add_theme_font_override("font", Palette.HEAVY_FONT)
	box.add_child(number)
	return box
