class_name StagePanel
extends VBoxContainer
## The side panel on Stages: who is in the picked stage, what it pays, and what to do with it.

signal fight_pressed(stage: StageData)
signal preview_pressed(stage: StageData)
signal suggest_pressed(stage: StageData)
signal repeat_pressed(stage: StageData, count: int)
signal stop_pressed

const REPEAT_COUNTS: Array[int] = [5, 10]

var repeat_row: HBoxContainer
var repeat_label: Label
var fight_button: Button

var _info: VBoxContainer
var _actions: VBoxContainer


func _init() -> void:
	name = "StagePanel"
	add_theme_constant_override("separation", 10)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_info = VBoxContainer.new()
	_info.size_flags_horizontal = SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", 8)
	scroll.add_child(_info)
	repeat_row = HBoxContainer.new()
	repeat_row.hide()
	add_child(repeat_row)
	repeat_label = Screen.label("", 16)
	repeat_label.size_flags_horizontal = SIZE_EXPAND_FILL
	repeat_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	repeat_row.add_child(repeat_label)
	repeat_row.add_child(Screen.button("Stop", stop_pressed.emit))
	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation", 8)
	add_child(_actions)


## Fills the side panel with `stage`. While `repeating`, fights wait.
func show_stage(stage: StageData, repeating: bool) -> void:
	var save := GameState.save
	var state := StageGlass.state(stage)
	Screen.clear(_info)
	Screen.clear(_actions)
	var parts := stage.display_name.split(" ", false, 1)
	var title := Screen.heading(parts[-1], 30, Palette.TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.label_settings = title.label_settings.duplicate()
	title.label_settings.line_spacing = -10.0
	_info.add_child(title)
	var level := "Stage %s, enemy level %d" % [parts[0], stage.level]
	if state != &"next":
		level += ", %s" % state
	_info.add_child(Screen.label(level, 16, Palette.MUTED))
	for slot in stage.enemies.size():
		if stage.enemies[slot]:
			_info.add_child(enemy_row(stage, slot, stage.enemies[slot]))
	if stage.omen:
		var omen := Screen.chip_panel(&"star", stage.omen.display_name, 15, Palette.OMEN)
		omen.tooltip_text = SkillText.omen(stage.omen)
		omen.size_flags_horizontal = SIZE_SHRINK_BEGIN
		_info.add_child(omen)
	_info.add_child(_reward_row(stage, state == &"cleared"))
	if state == &"cleared" and (stage.troop_shards or stage.universal_shards):
		var shards := Screen.label(shard_limit_text(stage), 15, Palette.MUTED)
		shards.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_info.add_child(shards)
	if not stage.gear_drops.is_empty():
		var names := stage.gear_drops.map(
			func(piece: GearData) -> String: return piece.display_name
		)
		var drops := Screen.label("Gear: " + ", ".join(names), 15, Palette.MUTED)
		drops.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_info.add_child(drops)

	var has_team := StageFlow.has_team(save)
	var can_fight := has_team and not repeating
	if not has_team:
		_actions.add_child(_note("Set up a team first", "Open Team in the menu.", Palette.WARN))
	elif state == &"next":
		# Only the next stage: an estimate costs ~70 ms, and it is the fight-or-upgrade question.
		_actions.add_child(odds_note(stage))
	elif state == &"cleared":
		var repeats := HBoxContainer.new()
		repeats.add_theme_constant_override("separation", 8)
		repeats.tooltip_text = "Fight again instantly for the rewards. Stops on a loss."
		for count in REPEAT_COUNTS:
			var again := Screen.button(
				"Repeat ×%d" % count, repeat_pressed.emit.bind(stage, count), not can_fight
			)
			again.size_flags_horizontal = SIZE_EXPAND_FILL
			repeats.add_child(again)
		_actions.add_child(repeats)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(Screen.button("Preview", preview_pressed.emit.bind(stage)))
	row.add_child(Screen.button("Suggest team", suggest_pressed.emit.bind(stage), repeating))
	for action: Button in row.get_children():
		action.size_flags_horizontal = SIZE_EXPAND_FILL
	_actions.add_child(row)
	fight_button = Screen.big_button(
		"Fight", fight_pressed.emit.bind(stage), state == &"locked" or not can_fight
	)
	_actions.add_child(fight_button)


## One enemy of `stage`: portrait, name, element, slot, and its elite trait or boss note.
static func enemy_row(stage: StageData, slot: int, enemy: TroopData) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var art := Screen.portrait(enemy)
	art.custom_minimum_size = Vector2(80, 54)
	row.add_child(art)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	var title := Screen.label(enemy.display_name, 17)
	title.add_theme_font_override("font", Palette.BOLD_FONT)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(title)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 5)
	text.add_child(line)
	line.add_child(GameIcon.make(enemy.element, 16))
	line.add_child(Screen.label(Screen.SLOT_NAMES[slot], 15, Palette.MUTED))
	var affix: AffixData = stage.affixes[slot] if slot < stage.affixes.size() else null
	if affix:
		var elite := Screen.label("Elite: %s" % affix.display_name, 15, Palette.ELITE)
		elite.tooltip_text = SkillText.affix(affix)
		elite.mouse_filter = MOUSE_FILTER_PASS
		line.add_child(elite)
	elif stage.is_boss and enemy == stage.boss_troop:
		var recruit := not GameState.save.troops.has(enemy.id)
		line.add_child(
			Screen.label("Boss, joins on first clear" if recruit else "Boss", 15, Palette.GOLD)
		)
	return row


func _reward_row(stage: StageData, cleared: bool) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_child(Screen.label("Each clear" if cleared else "First clear", 16, Palette.MUTED))
	for currency in StageReward.CURRENCIES:
		var amount: int = stage.get(currency)
		if currency == &"crystals":
			amount = 0 if cleared else amount + stage.first_clear_crystals
		if not amount:
			continue
		row.add_child(Screen.amount(currency, amount))
	return row


static func shard_limit_text(stage: StageData) -> String:
	var balance := GameState.catalog.balance
	var left := StageFlow.shard_wins_left(GameState.save, stage, balance)
	return "Shards today: %d of %d wins left" % [left, balance.shard_wins_per_day]


## The win chance of the player's team on `stage`, with its average level and open slots.
static func odds_note(stage: StageData) -> PanelContainer:
	var save := GameState.save
	var chance := StageFlow.win_chance(save, stage, GameState.catalog)
	var levels := 0
	var members := 0
	for id in save.team:
		if save.troops.has(id):
			levels += save.troops[id].level
			members += 1
	var line := "Your team averages level %d" % roundi(float(levels) / members)
	var open := save.team.size() - members
	if open:
		line += ", with %d empty slot%s" % [open, "" if open == 1 else "s"]
	var note := _note(
		"Win chance about %d%%" % (roundi(chance * 20.0) * 5), line + ".", Screen.odds_color(chance)
	)
	note.name = "WinChance"
	note.tooltip_text = (
		"Your current team won %d of %d simulated fights here. Real fights vary."
		% [roundi(chance * StageFlow.WIN_CHANCE_FIGHTS), StageFlow.WIN_CHANCE_FIGHTS]
	)
	return note


static func _note(title: String, line: String, tone: Color) -> PanelContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	var head := Screen.label(title, 18, tone.lightened(0.35))
	head.add_theme_font_override("font", Palette.BOLD_FONT)
	box.add_child(head)
	box.add_child(Screen.label(line, 15))
	var frame := PanelContainer.new()
	var style := Palette.panel_style(tone.lerp(Palette.PANEL, 0.72), tone, 10)
	style.set_content_margin_all(10)
	style.shadow_size = 0
	frame.add_theme_stylebox_override("panel", style)
	frame.add_child(box)
	return frame
