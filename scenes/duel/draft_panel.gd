class_name DraftPanel
extends VBoxContainer
## The Draft Gauntlet tab inside Rival Duels: pick a squad one-of-three, arrange it, fight the next
## rival and swap in reinforcements. The Duels screen rebuilds it after every saved change.

const BATTLE := "res://scenes/battle/battle.tscn"
const TAB := 2
const CLOTH := Color("4a2a6a")

## The reinforcement being placed (&"" = none) and the squad slot being moved (-1 = none).
var chosen: StringName = &""
var moving := -1
## Whether the cover shows instead of a running draft.
var on_cover := false

var _offer_cards := {}
var _squad_cards: Array[TroopCard] = []


func _init() -> void:
	name = "DraftPanel"
	add_theme_constant_override("separation", 12)
	size_flags_vertical = SIZE_EXPAND_FILL
	var phase := Draft.phase(GameState.save, GameState.catalog.balance)
	if phase == Draft.Phase.NONE or phase == Draft.Phase.OVER:
		on_cover = true
		add_child(_cover(phase == Draft.Phase.OVER))
		return
	add_child(_header(phase))
	add_child(_rival() if phase == Draft.Phase.READY else _offer(phase))
	add_child(_squad(phase))


func begin() -> void:
	Draft.start(GameState.save, GameState.catalog, GameState.rng.randi())
	GameState.commit()


func retire() -> void:
	Draft.retire(GameState.save)
	GameState.commit()


## Drafts an offered troop, or marks it as the reinforcement to place.
func choose(id: StringName) -> void:
	if Draft.pick(GameState.save, id, GameState.catalog):
		GameState.commit()
		return
	chosen = &"" if chosen == id else id
	for offered: StringName in _offer_cards:
		_offer_cards[offered].selected = offered == chosen


## Places the chosen reinforcement in `slot`. Without one, two presses swap two squad slots.
func press_slot(slot: int) -> void:
	var save := GameState.save
	if chosen:
		if Draft.reinforce(save, chosen, slot, GameState.catalog.balance):
			GameState.commit()
		return
	if moving < 0:
		moving = slot
		_squad_cards[slot].selected = true
		return
	if moving == slot:
		moving = -1
		_squad_cards[slot].selected = false
		return
	Draft.swap(save, moving, slot)
	GameState.commit()


func skip_offer() -> void:
	Draft.skip_offer(GameState.save, GameState.catalog.balance)
	GameState.commit()


func fight() -> void:
	GameState.pending_stage = Draft.stage(GameState.save, GameState.catalog)
	GameState.pending_duel_tab = TAB
	GameState.change_screen(BATTLE)


func _cover(over: bool) -> Control:
	var save := GameState.save
	var balance := GameState.catalog.balance
	var wall := MarginContainer.new()
	wall.size_flags_vertical = SIZE_EXPAND_FILL
	wall.add_theme_constant_override("margin_top", 36)
	wall.add_theme_constant_override("margin_bottom", 104)
	var banner := HallBanner.new(CLOTH, 60)
	banner.size_flags_horizontal = SIZE_SHRINK_CENTER
	wall.add_child(banner)
	var box := VBoxContainer.new()
	box.name = "DraftCover"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	banner.add_child(box)
	var title := "Draft Gauntlet"
	if over:
		title = (
			"Gauntlet cleared!"
			if save.draft_wins >= Draft.goal(balance)
			else "Run over: %d win%s" % [save.draft_wins, "" if save.draft_wins == 1 else "s"]
		)
	var top := Screen.heading(title, 34)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(top)
	if over:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		for troop in Draft.troops(save.draft_team, GameState.catalog):
			if troop:
				row.add_child(_card(troop, balance.draft_level))
		box.add_child(row)
	else:
		box.add_child(_face_down(balance.draft_choices))
	var rules := Screen.label(
		(
			(
				"Draft four troops, one of %d at a time, from the whole roster.\n"
				+ "Everyone fights at set levels without gear, so your collection doesn't matter.\n"
				+ "Reach %d wins before %d losses. After each fight you may swap one troop.\n"
				+ "There are no rewards, only your best run."
			)
			% [balance.draft_choices, Draft.goal(balance), balance.draft_max_losses]
		),
		18,
		Palette.MUTED
	)
	rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(rules)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 14)
	actions.add_child(_best_chip())
	var go := Screen.accent_button("New Draft" if over else "Start Draft", begin)
	go.name = "StartDraft"
	go.custom_minimum_size = Vector2(180, 50)
	actions.add_child(go)
	box.add_child(actions)
	return wall


## One face-down card per choice, waiting to be drafted.
static func _face_down(count: int) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	for i in count:
		row.add_child(CardBack.make(&"Rival Duels", Vector2(84, 124)))
	return row


func _header(phase: Draft.Phase) -> Control:
	var save := GameState.save
	var balance := GameState.catalog.balance
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var text := "Next rival"
	if phase == Draft.Phase.PICKING:
		text = "Draft your %s" % Screen.SLOT_NAMES[save.draft_team.size()]
	elif phase == Draft.Phase.REINFORCING:
		text = "Reinforcements"
	row.add_child(Screen.heading(text, 26))
	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(spacer)
	var wins := Screen.chip_panel(
		&"star", "Wins %d / %d" % [save.draft_wins, Draft.goal(balance)], 18, Palette.GOLD
	)
	wins.name = "DraftWins"
	row.add_child(wins)
	var losses := Screen.chip_panel(
		&"skull", "Losses %d / %d" % [save.draft_losses, balance.draft_max_losses], 18, Palette.BAD
	)
	losses.name = "DraftLosses"
	row.add_child(losses)
	row.add_child(_best_chip())
	var leave := Screen.button("Retire", retire)
	leave.name = "RetireDraft"
	leave.tooltip_text = "End this run. Your best score stays."
	row.add_child(leave)
	return row


func _best_chip() -> Control:
	return Screen.chip_panel(&"star", "Best %d" % GameState.save.draft_best, 18)


func _offer(phase: Draft.Phase) -> Control:
	var row := HBoxContainer.new()
	row.name = "DraftOffer"
	row.add_theme_constant_override("separation", 12)
	for troop in Draft.troops(GameState.save.draft_offer, GameState.catalog):
		if not troop:
			continue
		var inner := HBoxContainer.new()
		inner.add_theme_constant_override("separation", 10)
		var card := _card(troop, GameState.catalog.balance.draft_level)
		card.clickable = true
		card.pressed.connect(choose.bind(troop.id))
		_offer_cards[troop.id] = card
		inner.add_child(card)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		info.add_child(Screen.label(_family_line(troop), 15, Palette.GOLD))
		var skills := Screen.label(_skills_text(troop), 13, Palette.MUTED)
		skills.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		skills.size_flags_vertical = SIZE_EXPAND_FILL
		skills.clip_text = true
		skills.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		skills.tooltip_text = _skills_text(troop)
		skills.mouse_filter = MOUSE_FILTER_PASS
		info.add_child(skills)
		var picking := phase == Draft.Phase.PICKING
		var take := Screen.accent_button("Draft" if picking else "Choose", choose.bind(troop.id))
		take.name = "Take_%s" % troop.id
		info.add_child(take)
		inner.add_child(info)
		var box := Screen.panel(inner)
		box.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(box)
	return row


func _rival() -> Control:
	var stage := Draft.stage(GameState.save, GameState.catalog)
	var row := HBoxContainer.new()
	row.name = "DraftRival"
	row.add_theme_constant_override("separation", 10)
	for enemy in stage.enemies:
		row.add_child(_card(enemy, stage.level))
	var side := _side_box()
	side.add_child(Screen.heading(stage.display_name, 22, Palette.BAD))
	_add_bonuses(side, stage.enemies)
	var go := Screen.accent_button("Fight", fight)
	go.name = "DraftFight"
	go.custom_minimum_size = Vector2(180, 52)
	go.size_flags_horizontal = SIZE_SHRINK_BEGIN
	side.add_child(go)
	row.add_child(side)
	return Screen.panel(row, Palette.BAD)


func _squad(phase: Draft.Phase) -> Control:
	var save := GameState.save
	var row := HBoxContainer.new()
	row.name = "DraftSquad"
	row.add_theme_constant_override("separation", 10)
	var squad := Draft.troops(save.draft_team, GameState.catalog)
	for slot in PlayerSave.TEAM_SIZE:
		if slot >= squad.size() or not squad[slot]:
			row.add_child(Screen.empty_slot(Screen.SLOT_NAMES[slot]))
			continue
		var card := _card(squad[slot], GameState.catalog.balance.draft_level)
		card.set_team_slot(slot)
		card.clickable = phase != Draft.Phase.PICKING
		card.pressed.connect(press_slot.bind(slot))
		_squad_cards.append(card)
		row.add_child(card)
	var side := _side_box()
	side.add_child(Screen.heading("Your squad", 22))
	_add_bonuses(side, squad)
	var hint := "The slots fill from Front to Back. You can rearrange them later."
	if phase == Draft.Phase.REINFORCING:
		hint = "Choose a reinforcement, then the squad troop it replaces."
	elif phase == Draft.Phase.READY:
		hint = "Press two troops to swap their places."
	var hint_label := Screen.label(hint, 15, Palette.MUTED)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(hint_label)
	if phase == Draft.Phase.REINFORCING:
		var skip := Screen.button("Keep My Squad", skip_offer)
		skip.name = "SkipOffer"
		skip.size_flags_horizontal = SIZE_SHRINK_BEGIN
		side.add_child(skip)
	row.add_child(side)
	return Screen.panel(row)


func _side_box() -> VBoxContainer:
	var side := VBoxContainer.new()
	side.size_flags_horizontal = SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 8)
	return side


func _card(troop: TroopData, level: int) -> TroopCard:
	var balance := GameState.catalog.balance
	var card := TroopCard.new()
	card.setup_troop(troop, Leveling.stats_at(troop.base_stats, level, balance.growth), level, 0, 0)
	card.tooltip_text = _skills_text(troop)
	card.mouse_filter = MOUSE_FILTER_PASS
	return card


func _skills_text(troop: TroopData) -> String:
	var lines := PackedStringArray()
	for skill: SkillData in [troop.skill_1, troop.skill_2, troop.passive]:
		if skill:
			lines.append("%s: %s" % [skill.display_name, SkillText.describe(skill)])
	return "\n".join(lines)


## The troop's family and how many squad members share it.
func _family_line(troop: TroopData) -> String:
	var kin := Draft.troops(GameState.save.draft_team, GameState.catalog).filter(
		func(other: TroopData) -> bool: return other and other.family == troop.family
	)
	var text := Screen.family_name(troop.family)
	return text if kin.is_empty() else "%s (%d in squad)" % [text, kin.size()]


func _add_bonuses(side: VBoxContainer, squad: Array[TroopData]) -> void:
	var counts := {}
	for troop in squad:
		if troop:
			counts[troop.family] = counts.get(troop.family, 0) + 1
	for id: StringName in counts:
		var family := GameState.catalog.balance.family(id)
		if not family:
			continue
		for bonus in family.bonuses:
			if counts[id] >= bonus.members:
				var text := "%s: %s" % [family.display_name, SkillText.family_bonus(bonus)]
				var line := Screen.label(text, 15, Palette.GOOD)
				line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				side.add_child(line)
