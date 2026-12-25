class_name SkirmishPanel
extends VBoxContainer
## Practice Skirmish sandbox tab inside Rival Duels: pick any 4 enemy troops, set level and
## optional Omen, run an instant 20-battle simulation, or launch a zero-stakes live fight.

const BATTLE := "res://scenes/battle/battle.tscn"
const DUEL := "res://scenes/duel/duel.tscn"
const SIM_FIGHTS := 20
const CLOTH := Color("2a3a52")

var enemy_ids: Array[StringName] = []
var enemy_level := 1
var omen_id: StringName = &""

var _sorted_troop_ids: Array[StringName] = []
var _sorted_omen_ids: Array[StringName] = []
var _level_label: Label
var _sim_label: Label
var _fight_button: Button
var _sim_button: Button
var _slots_row: HBoxContainer
var _omen_picker: OptionButton


func _init() -> void:
	name = "SkirmishPanel"
	add_theme_constant_override("separation", 14)
	size_flags_vertical = SIZE_EXPAND_FILL
	var catalog := GameState.catalog
	_sorted_troop_ids.assign(catalog.troops.keys())
	_sorted_troop_ids.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			return catalog.troops[a].display_name < catalog.troops[b].display_name
	)
	_sorted_omen_ids.assign(catalog.omens.keys())
	_sorted_omen_ids.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			return catalog.omens[a].display_name < catalog.omens[b].display_name
	)
	enemy_ids = Skirmish.mirror_ids(GameState.save)
	if not enemy_ids.any(func(id: StringName) -> bool: return id != &""):
		enemy_ids = Skirmish.random_ids(catalog, GameState.rng)
	enemy_level = Skirmish.team_avg_level(GameState.save)
	_build()


func _build() -> void:
	var note := Screen.label(
		"Test your team against any squad. Practice costs no attempts and pays no rewards.",
		15,
		Palette.MUTED
	)
	add_child(note)

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 10)
	add_child(controls)
	controls.add_child(Screen.label("Enemy level", 16, Palette.TEXT))
	controls.add_child(Screen.button("-5", _adjust_level.bind(-5)))
	controls.add_child(Screen.button("-1", _adjust_level.bind(-1)))
	_level_label = Screen.label("", 18, Palette.GOLD)
	_level_label.name = "SkirmishLevel"
	_level_label.custom_minimum_size.x = 64
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_child(_level_label)
	controls.add_child(Screen.button("+1", _adjust_level.bind(1)))
	controls.add_child(Screen.button("+5", _adjust_level.bind(5)))
	controls.add_child(Screen.button("Match my team", _match_team_level))
	var mirror := Screen.button("Mirror my team", _use_mirror)
	mirror.name = "MirrorPreset"
	controls.add_child(mirror)
	var random_btn := Screen.button("Random squad", _use_random)
	random_btn.name = "RandomPreset"
	controls.add_child(random_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	controls.add_child(spacer)

	controls.add_child(Screen.label("Omen", 16, Palette.TEXT))
	_omen_picker = OptionButton.new()
	_omen_picker.name = "OmenPicker"
	_omen_picker.custom_minimum_size = Vector2(180, 38)
	_omen_picker.add_item("None", 0)
	for i in _sorted_omen_ids.size():
		var omen: OmenData = GameState.catalog.omens[_sorted_omen_ids[i]]
		_omen_picker.add_item(omen.display_name, i + 1)
	_omen_picker.item_selected.connect(_on_omen_selected)
	controls.add_child(_omen_picker)

	var wall := MarginContainer.new()
	wall.add_theme_constant_override("margin_top", 18)
	wall.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(wall)
	_slots_row = HBoxContainer.new()
	_slots_row.add_theme_constant_override("separation", 14)
	wall.add_child(_slots_row)

	var footer := HBoxContainer.new()
	footer.custom_minimum_size.y = 84
	footer.add_theme_constant_override("separation", 14)
	add_child(footer)
	_sim_label = Screen.label(
		"Simulate %d battles to see your win rate." % SIM_FIGHTS, 16, Palette.MUTED
	)
	_sim_label.name = "SimResult"
	_sim_label.size_flags_horizontal = SIZE_EXPAND_FILL
	footer.add_child(_sim_label)
	_sim_button = Screen.button("Simulate", _run_sim)
	_sim_button.name = "SimButton"
	_sim_button.custom_minimum_size = Vector2(128, 46)
	_sim_button.size_flags_vertical = SIZE_SHRINK_CENTER
	footer.add_child(_sim_button)
	_fight_button = Screen.accent_button("Fight", _start_fight)
	_fight_button.name = "FightSkirmish"
	_fight_button.custom_minimum_size = Vector2(168, 46)
	_fight_button.size_flags_vertical = SIZE_SHRINK_CENTER
	footer.add_child(_fight_button)

	_refresh_slots()


func _refresh_slots() -> void:
	_level_label.text = "Lv %d" % enemy_level
	Screen.clear(_slots_row)
	for slot in PlayerSave.TEAM_SIZE:
		_slots_row.add_child(_slot_card(slot))
	var can_fight := (
		StageFlow.has_team(GameState.save)
		and enemy_ids.any(func(id: StringName) -> bool: return id != &"")
	)
	_sim_button.disabled = not can_fight
	_fight_button.disabled = not can_fight


func _slot_card(slot: int) -> Control:
	var id := enemy_ids[slot]
	var troop: TroopData = GameState.catalog.troops.get(id) if id else null
	var banner := HallBanner.new(CLOTH, 10)
	banner.cord = 20.0
	banner.size_flags_horizontal = SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	banner.add_child(col)
	var place := Screen.heading(Screen.SLOT_NAMES[slot], 20)
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(place)

	var card: Control
	if troop:
		var balance := GameState.catalog.balance
		var stats := Leveling.stats_at(troop.base_stats, enemy_level, balance.growth)
		var troop_card := TroopCard.new()
		troop_card.setup_troop(troop, stats, enemy_level, 0, 0)
		card = troop_card
	else:
		var empty := Screen.label("Empty", 18, Palette.MUTED)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		card = Screen.panel(empty)
		card.custom_minimum_size = TroopCard.SIZE
	card.size_flags_horizontal = SIZE_SHRINK_CENTER
	col.add_child(card)

	var picker := OptionButton.new()
	picker.name = "EnemySlot_%d" % slot
	picker.custom_minimum_size = Vector2(236, 38)
	picker.size_flags_horizontal = SIZE_SHRINK_CENTER
	picker.clip_text = true
	picker.add_item("(Empty)", 0)
	var selected := 0
	for i in _sorted_troop_ids.size():
		var tid := _sorted_troop_ids[i]
		picker.add_item(GameState.catalog.troops[tid].display_name, i + 1)
		if tid == id:
			selected = i + 1
	picker.select(selected)
	picker.item_selected.connect(_on_slot_picked.bind(slot))
	col.add_child(picker)
	return banner


func _adjust_level(delta: int) -> void:
	enemy_level = clampi(enemy_level + delta, 1, Skirmish.max_level(GameState.catalog.balance))
	_sim_label.text = "The level changed. Simulate again to see your win rate."
	_sim_label.add_theme_color_override("font_color", Palette.MUTED)
	_refresh_slots()


func _match_team_level() -> void:
	enemy_level = Skirmish.team_avg_level(GameState.save)
	_refresh_slots()


func _on_omen_selected(index: int) -> void:
	omen_id = _sorted_omen_ids[index - 1] if index > 0 else &""


func _on_slot_picked(index: int, slot: int) -> void:
	enemy_ids[slot] = _sorted_troop_ids[index - 1] if index > 0 else &""
	_refresh_slots()


func _use_mirror() -> void:
	enemy_ids = Skirmish.mirror_ids(GameState.save)
	enemy_level = Skirmish.team_avg_level(GameState.save)
	_refresh_slots()


func _use_random() -> void:
	enemy_ids = Skirmish.random_ids(GameState.catalog, GameState.rng)
	_refresh_slots()


func _run_sim() -> void:
	var result := Skirmish.simulate(
		GameState.save,
		enemy_ids,
		enemy_level,
		omen_id,
		GameState.catalog,
		SIM_FIGHTS,
		GameState.rng.randi()
	)
	var pct := roundi(float(result.win_rate) * 100.0)
	_sim_label.text = (
		"Win rate: %d%% (%d / %d), %.1f rounds on average"
		% [pct, result.wins, result.fights, result.avg_rounds]
	)
	_sim_label.add_theme_color_override("font_color", Screen.odds_color(result.win_rate))


func _start_fight() -> void:
	GameState.pending_replay = Skirmish.build_entry(
		GameState.save, enemy_ids, enemy_level, omen_id, GameState.rng.randi(), GameState.catalog
	)
	GameState.replay_return_screen = DUEL
	GameState.pending_duel_tab = 1
	GameState.change_screen(BATTLE)
