class_name OrderBar
extends VBoxContainer
## The player's battle orders, at the bottom of the arena. Picking Focus Fire holds playback
## until an enemy is chosen (or Esc).

## `target` is a unit id, or -1 for an order that needs none.
signal ordered(order: OrderData, target: int)

var left := 0
## The order waiting for an enemy, or null.
var choosing: OrderData
var _screen: BattleScreen
var _title: Label
var _buttons := {}


static func attach(screen: BattleScreen, z: int, orders: Array[OrderData]) -> OrderBar:
	var bar := OrderBar.new()
	bar._screen = screen
	bar.z_index = z
	screen.add_child(bar)
	bar._build(orders)
	return bar


func _init() -> void:
	name = "OrderBar"
	add_theme_constant_override("separation", 4)
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM, PRESET_MODE_MINSIZE)
	grow_horizontal = GROW_DIRECTION_BOTH
	grow_vertical = GROW_DIRECTION_BEGIN
	offset_top = -50
	offset_bottom = -50


func _build(orders: Array[OrderData]) -> void:
	_title = Screen.label("", 15, Palette.MUTED)
	_title.name = "OrderTitle"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	for order in orders:
		var button := Screen.button(order.display_name, pick.bind(order))
		button.name = String(order.id)
		button.add_theme_font_size_override("font_size", 16)
		var key := InputEventKey.new()
		key.keycode = (KEY_1 + _buttons.size()) as Key
		button.shortcut = Shortcut.new()
		button.shortcut.events = [key]
		button.shortcut_in_tooltip = false
		button.tooltip_text = "%s\nKey %d" % [order.description, _buttons.size() + 1]
		Screen.with_icon(button, order.icon)
		row.add_child(button)
		_buttons[order.id] = button


func reset(count: int) -> void:
	left = count
	choosing = null
	visible = count > 0
	for button: Button in _buttons.values():
		button.disabled = false
	_refresh()


## Closes the bar when the battle ends.
func close() -> void:
	_choose(null)
	hide()


func pick(order: OrderData) -> void:
	if not visible or left <= 0:
		return
	if order.needs_target():
		_choose(null if choosing == order else order)
		return
	_choose(null)
	ordered.emit(order, -1)


## Sends the waiting order at `unit`. Returns false when the click was not for this bar.
func take_target(unit: BattleUnit) -> bool:
	if not choosing:
		return false
	if unit.side == BattleSim.DEFENDER:
		var order := choosing
		_choose(null)
		ordered.emit(order, unit.id)
	return true


func spend(order: OrderData) -> void:
	left -= 1
	_buttons[order.id].disabled = true
	if left <= 0:
		for button: Button in _buttons.values():
			button.disabled = true
	_refresh()


func _choose(order: OrderData) -> void:
	choosing = order
	_screen.mark_targets(order != null)
	_refresh()


func _refresh() -> void:
	_title.text = (
		"Click an enemy to focus. Esc to cancel." if choosing else "Orders left: %d" % left
	)
	_title.add_theme_color_override("font_color", Palette.GOLD if choosing else Palette.MUTED)


func _unhandled_key_input(event: InputEvent) -> void:
	if choosing and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_choose(null)
