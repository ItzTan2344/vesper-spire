class_name BattleTurnBar
extends HBoxContainer
## The turn order strip under the round banner: one portrait chip per turn this round.

signal unit_clicked(unit_id: int)

var _units: Array[BattleUnit] = []
var _chips := {}
var _active_id := -1
var _round := 0
var _acted := {}
var _dead := {}


func _init() -> void:
	name = "TurnBar"
	add_theme_constant_override("separation", 5)
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_CENTER_TOP, PRESET_MODE_MINSIZE)
	grow_horizontal = GROW_DIRECTION_BOTH
	position.y = 66


## Empties the bar for a new battle between `units`.
func reset(units: Array[BattleUnit]) -> void:
	Screen.clear(self)
	_units = units
	_chips.clear()
	_active_id = -1
	_acted.clear()
	_dead.clear()


func begin_round(events: Array[BattleEvent], round_num: int) -> void:
	Screen.clear(self)
	_chips.clear()
	_active_id = -1
	_acted.clear()
	_round = round_num
	add_child(Screen.label("Round %d:" % round_num, 18, Palette.TEXT))
	for event in events:
		if event.round_num == round_num and event.type == BattleEvent.Type.TURN_START:
			var unit := _units[event.actor]
			var chip := _turn_chip(unit)
			add_child(chip)
			_chips[unit.id] = chip
			_style_chip(unit.id)


## Rebuilds the current round's chips after an order changed who gets to act.
func refresh_round(events: Array[BattleEvent]) -> void:
	if _chips.is_empty():
		return
	var active := _active_id
	var acted := _acted.duplicate()
	begin_round(events, _round)
	_acted = acted
	_active_id = active
	for id: int in _chips:
		_style_chip(id)


func set_active(unit_id: int) -> void:
	var prev := _active_id
	_active_id = unit_id
	if prev != -1 and prev != unit_id:
		_acted[prev] = true
		_style_chip(prev)
	_style_chip(unit_id)


func mark_dead(unit_id: int) -> void:
	_dead[unit_id] = true
	_style_chip(unit_id)


func is_dead(unit_id: int) -> bool:
	return _dead.has(unit_id)


func _turn_chip(unit: BattleUnit) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.name = "Turn%d" % unit.id
	chip.custom_minimum_size = Vector2(50, 44)
	chip.pivot_offset = Vector2(25, 22)
	chip.mouse_filter = MOUSE_FILTER_STOP
	chip.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	chip.gui_input.connect(_on_chip_input.bind(unit.id))
	chip.tooltip_text = (
		"%s (SPD %d) — click to inspect" % [unit.troop.display_name, roundi(unit.get_spd(false))]
	)
	var box := Screen.portrait(unit.troop)
	chip.add_child(box)
	var elem := GameIcon.make(unit.troop.element, 14)
	elem.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	elem.position = Vector2(-16, -16)
	elem.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(elem)
	return chip


func _on_chip_input(event: InputEvent, unit_id: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		unit_clicked.emit(unit_id)


func _style_chip(unit_id: int) -> void:
	var chip: PanelContainer = _chips.get(unit_id)
	if not is_instance_valid(chip):
		return
	var unit := _units[unit_id]
	var is_active := unit_id == _active_id
	var border := (
		Palette.GOLD
		if is_active
		else (
			BattleScreen.ALLY_GLOW if unit.side == BattleSim.ATTACKER else BattleScreen.ENEMY_GLOW
		)
	)
	var style := Palette.panel_style(Color(Palette.PANEL, 0.95), border, 8)
	style.set_border_width_all(3 if is_active else 2)
	style.set_content_margin_all(2)
	chip.add_theme_stylebox_override("panel", style)
	if _dead.has(unit_id):
		chip.modulate = Color(0.42, 0.36, 0.44, 0.35)
		chip.scale = Vector2(0.92, 0.92)
	elif is_active:
		chip.modulate = Color.WHITE
		chip.scale = Vector2(1.12, 1.12)
	elif _acted.has(unit_id):
		chip.modulate = Color(0.58, 0.58, 0.65, 0.45)
		chip.scale = Vector2(0.95, 0.95)
	else:
		chip.modulate = Color.WHITE
		chip.scale = Vector2.ONE
