class_name UnitInspector
extends PanelContainer
## Docked live battle unit inspector. Clicking any troop card during battle shows its
## live HP, combat stats, active statuses, elite affix, skills and live cooldowns.
## Docks on the opposite side of the arena from the inspected unit so it never covers it.

const PANEL_WIDTH := 336
const MARGIN := 14

var inspected_id := -1

var _body: VBoxContainer
var _cards := {}
var _units := {}
var _statuses := {}
var _cooldowns := {}


static func attach(parent: Control, z: int) -> UnitInspector:
	var panel := UnitInspector.new()
	panel.name = "UnitInspector"
	panel.z_index = z
	panel.custom_minimum_size.x = PANEL_WIDTH
	panel.hide()
	parent.add_child(panel)
	return panel


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	add_theme_stylebox_override(
		"panel", Palette.panel_style(Color(Palette.PANEL, 0.96), Palette.LINE, 12, Palette.GOLD)
	)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	scroll.add_child(_body)


func reset(units: Array[BattleUnit], cards: Dictionary, cooldowns: Dictionary) -> void:
	dismiss()
	_cards = cards
	_cooldowns = cooldowns
	_units.clear()
	_statuses.clear()
	for unit in units:
		add_unit(unit)


func add_unit(unit: BattleUnit) -> void:
	_units[unit.id] = unit
	_statuses[unit.id] = []


func toggle(unit_id: int) -> void:
	if inspected_id == unit_id and visible:
		dismiss()
		return
	inspect(unit_id)


func inspect(unit_id: int) -> void:
	if not _units.has(unit_id) or not _cards.has(unit_id):
		return
	_set_selected(inspected_id, false)
	inspected_id = unit_id
	_set_selected(inspected_id, true)
	var unit: BattleUnit = _units[unit_id]
	_dock_opposite(unit.side)
	_rebuild()
	show()


func dismiss() -> void:
	_set_selected(inspected_id, false)
	inspected_id = -1
	hide()


func on_event(event: BattleEvent) -> void:
	match event.type:
		BattleEvent.Type.STATUS_APPLIED:
			var list: Array = _statuses.get(event.target, [])
			if not list.has(event.status):
				list.append(event.status)
		BattleEvent.Type.STATUS_EXPIRED:
			var list: Array = _statuses.get(event.target, [])
			list.erase(event.status)
		BattleEvent.Type.DEATH:
			_statuses[event.target] = []
	var territory_changed := (
		event.type in [BattleEvent.Type.DOMAIN_DEPLOYED, BattleEvent.Type.DOMAIN_EXPIRED]
	)
	if (
		visible
		and (territory_changed or event.target == inspected_id or event.actor == inspected_id)
	):
		_rebuild()


func _set_selected(unit_id: int, value: bool) -> void:
	var card: TroopCard = _cards.get(unit_id)
	if is_instance_valid(card):
		card.selected = value


func _dock_opposite(side: int) -> void:
	if side == BattleSim.ATTACKER:
		set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
		offset_left = -(PANEL_WIDTH + MARGIN)
		offset_right = -MARGIN
	else:
		set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
		offset_left = MARGIN
		offset_right = PANEL_WIDTH + MARGIN
	offset_top = 68
	offset_bottom = -54


func _rebuild() -> void:
	Screen.clear(_body)
	var unit: BattleUnit = _units.get(inspected_id)
	var card: TroopCard = _cards.get(inspected_id)
	if unit == null or not is_instance_valid(card):
		return
	var troop := unit.troop
	var side_color := (
		BattleScreen.ALLY_GLOW if unit.side == BattleSim.ATTACKER else BattleScreen.ENEMY_GLOW
	)
	var side_label := "ALLY" if unit.side == BattleSim.ATTACKER else "ENEMY"

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_body.add_child(head)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(52, 52)
	var fstyle := Palette.panel_style(Palette.PANEL, Palette.rarity(troop.rarity), 8)
	fstyle.set_border_width_all(2)
	fstyle.set_content_margin_all(2)
	frame.add_theme_stylebox_override("panel", fstyle)
	frame.add_child(Screen.portrait(troop))
	head.add_child(frame)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	head.add_child(title_col)
	var name_lbl := Screen.label(troop.display_name, 18, Palette.GOLD)
	name_lbl.name = "InspectedName"
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_col.add_child(name_lbl)
	title_col.add_child(
		Screen.label(
			(
				"%s · %s · %s"
				% [side_label, Screen.SLOT_NAMES[unit.slot], String(troop.role).capitalize()]
			),
			13,
			side_color.lightened(0.25)
		)
	)
	title_col.add_child(
		Screen.label(
			"%s · %s" % [String(troop.element).capitalize(), String(troop.rarity).capitalize()],
			12,
			Palette.MUTED
		)
	)

	var close := Screen.button("×", dismiss)
	close.name = "CloseInspector"
	close.custom_minimum_size = Vector2(32, 32)
	close.size_flags_vertical = SIZE_SHRINK_BEGIN
	head.add_child(close)

	var hp_text := (
		"HP: %d / %d" % [card.hp, card.max_hp] if card.hp > 0 else "FALLEN (0 / %d)" % card.max_hp
	)
	var hp_lbl := Screen.label(hp_text, 15, Palette.GOOD if card.hp > 0 else Palette.BAD)
	hp_lbl.name = "InspectedHp"
	_body.add_child(hp_lbl)
	var bar := ProgressBar.new()
	bar.max_value = card.max_hp
	bar.value = card.hp
	bar.show_percentage = false
	bar.custom_minimum_size.y = 10
	bar.add_theme_stylebox_override(
		"fill",
		Palette.panel_style(
			Palette.GOOD if unit.side == BattleSim.ATTACKER else Palette.BAD, Color.TRANSPARENT, 5
		)
	)
	_body.add_child(bar)

	_add_stats(unit)
	_add_statuses(unit.id)
	if unit.affix:
		_add_section(
			"ELITE · %s" % unit.affix.display_name, SkillText.affix(unit.affix), Palette.ELITE
		)
	_add_skills(unit)


func _add_stats(unit: BattleUnit) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	_body.add_child(grid)
	var pairs := [
		["ATK", str(roundi(unit.get_atk(false)))],
		["DEF", str(roundi(unit.get_def(false)))],
		["SPD", str(roundi(unit.get_spd(false)))],
		["Crit", "%d%% / ×%.2f" % [roundi(unit.crit_rate * 100.0), unit.crit_dmg]],
		["Eff", "%d%%" % roundi(unit.effectiveness * 100.0)],
		["Res", "%d%%" % roundi(unit.resistance * 100.0)],
	]
	if unit.dodge > 0.0:
		pairs.append(["Dodge", "%d%%" % roundi(unit.dodge * 100.0)])
	if unit.lifesteal > 0.0:
		pairs.append(["Lifesteal", "%d%%" % roundi(unit.lifesteal * 100.0)])
	for pair: Array in pairs:
		var row := HBoxContainer.new()
		row.size_flags_horizontal = SIZE_EXPAND_FILL
		var key := Screen.label(pair[0], 13, Palette.MUTED)
		key.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(key)
		row.add_child(Screen.label(pair[1], 13, Palette.TEXT))
		grid.add_child(row)


func _add_statuses(unit_id: int) -> void:
	_body.add_child(Screen.label("Active Statuses", 14, Palette.GOLD))
	var list: Array = _statuses.get(unit_id, [])
	if list.is_empty():
		_body.add_child(Screen.label("None", 13, Palette.MUTED))
		return
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 4)
	_body.add_child(flow)
	for status: int in list:
		var color := StatusSeal.tint(status)
		var pill := PanelContainer.new()
		var style := Palette.panel_style(Color(color, 0.2), color, 6)
		style.set_border_width_all(1)
		style.set_content_margin_all(3)
		style.content_margin_left = 7
		style.content_margin_right = 7
		pill.add_theme_stylebox_override("panel", style)
		pill.tooltip_text = SkillText.STATUS_INFO[status][1]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		row.add_child(StatusSeal.make(status, 22))
		row.add_child(Screen.label(SkillText.status_name(status), 13, color.lightened(0.2)))
		pill.add_child(row)
		flow.add_child(pill)


func _add_skills(unit: BattleUnit) -> void:
	var cds: Array = _cooldowns.get(unit.id, [0, 0])
	var troop := unit.troop
	if unit.is_beast():
		_add_section(troop.basic.display_name, SkillText.describe(troop.basic), Palette.GOOD)
	if troop.skill_1:
		var cd1: int = cds[0] if cds.size() > 0 else 0
		var tag1 := "Ready" if cd1 == 0 else "CD: %dt" % cd1
		_add_section(
			"%s  [%s]" % [troop.skill_1.display_name, tag1],
			SkillText.describe(troop.skill_1),
			Palette.GOOD if cd1 == 0 else Palette.WARN
		)
	if troop.skill_2:
		var cd2: int = cds[1] if cds.size() > 1 else 0
		var tag2 := "Ready" if cd2 == 0 else "CD: %dt" % cd2
		_add_section(
			"%s  [%s]" % [troop.skill_2.display_name, tag2],
			SkillText.describe(troop.skill_2),
			Palette.GOOD if cd2 == 0 else Palette.WARN
		)
	if troop.passive:
		_add_section(
			"%s  [Passive]" % troop.passive.display_name,
			SkillText.describe(troop.passive),
			Palette.OMEN
		)


func _add_section(title: String, desc: String, title_color: Color) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(Screen.label(title, 13, title_color))
	var body := Screen.label(desc, 12, Palette.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	_body.add_child(box)
