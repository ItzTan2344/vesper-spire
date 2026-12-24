class_name MissionCard
extends Control
## One daily mission as an emerald tarot card: icon under a rayed arch, a star per step, the
## rewards and one action. Once claimed it lies on its gold back.

const CARD := Vector2(276, 438)
const DARK := Color("0a332c")
const ARCH := Color("0f4a40")
const HUB := Color("0d4238")
const GILT := Color("f1d793")
const GILT_INK := Color("3a2108")
const ARCH_FOOT := 238.0
const MIDDLE := Vector2(138, 132)
const SEAL := 98.0
const LIFT := 12.0
const FLIP_TIME := 0.16

var _tilt := Control.new()
var _front := Control.new()
var _back: Control


## `action` is the Go button, the Claim seal or null. `lean` tilts the card, in degrees.
static func make(
	mission: MissionData, icon: StringName, shown: int, action: Button, lean: float
) -> MissionCard:
	var card := MissionCard.new()
	card.name = "Mission_%s" % mission.id
	card.custom_minimum_size = CARD
	card.z_index = 1
	card.size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_CENTER
	card.size_flags_vertical = SIZE_SHRINK_END
	card._build(mission, icon, shown, action, lean)
	return card


## The red wax button that pays a finished mission.
static func seal_button(on_pressed: Callable) -> Button:
	var seal := Screen.button("Claim", on_pressed)
	for state in ["normal", "hover", "pressed", "focus"]:
		seal.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	seal.custom_minimum_size = Vector2.ONE * SEAL
	seal.pivot_offset = Vector2.ONE * SEAL / 2
	seal.add_theme_font_override("font", Palette.title_settings(26).font)
	seal.add_theme_font_size_override("font_size", 26)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		seal.add_theme_color_override(state, Color("fff0d8"))
	var wax := WaxSeal.new()
	wax.show_behind_parent = true
	wax.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	seal.add_child(wax)
	var swell := func(to: float) -> void:
		var tween := seal.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(seal, "scale", Vector2.ONE * to, 0.18)
	seal.mouse_entered.connect(swell.bind(1.08))
	seal.mouse_exited.connect(swell.bind(1.0))
	seal.focus_entered.connect(swell.bind(1.08))
	seal.focus_exited.connect(swell.bind(1.0))
	return seal


## Lays the card on its gold back. Without `animate` it is simply there.
func turn_over(animate: bool) -> void:
	_back = Control.new()
	_back.size = CARD
	_back.pivot_offset = CARD / 2
	_back.draw.connect(_draw_back)
	_tilt.add_child(_back)
	var check := GameIcon.make(&"check", 60, Palette.GOLD_LIT)
	_back.add_child(check)
	check.position = CARD / 2 - Vector2(30, 50)
	var caption := _line(Screen.heading("Claimed", 32, GILT_INK), CARD.y - 84)
	caption.label_settings.shadow_color = Color.TRANSPARENT
	_back.add_child(caption)
	_ignore_mouse(_back)
	_front.visible = animate
	if animate:
		_back.scale.x = 0.0
		ready.connect(_flip, CONNECT_ONE_SHOT)


func _flip() -> void:
	var tween := create_tween()
	tween.tween_property(_front, "scale:x", 0.0, FLIP_TIME).set_ease(Tween.EASE_IN)
	tween.tween_callback(_front.hide)
	(
		tween
		. tween_property(_back, "scale:x", 1.0, FLIP_TIME * 1.6)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	await get_tree().process_frame
	Sparks.burst(_tilt, Vector2(CARD.x / 2, CARD.y - 40), Sparks.WAX)
	Sparks.burst(_tilt, CARD / 2, Sparks.GILT, 24)


func _build(
	mission: MissionData, icon: StringName, shown: int, action: Button, lean: float
) -> void:
	# The row resets its children's rotation, so the lean sits on a child.
	_tilt.size = CARD
	_tilt.pivot_offset = CARD * Vector2(0.5, 1)
	_tilt.rotation_degrees = lean
	add_child(_tilt)
	_front.size = CARD
	_front.pivot_offset = CARD / 2
	_front.draw.connect(_draw_front.bind(shown, mission.target))
	_tilt.add_child(_front)
	var sign_icon := GameIcon.make(icon, 60, Palette.GOLD_LIT)
	sign_icon.name = "MissionIcon"
	_front.add_child(sign_icon)
	sign_icon.position = MIDDLE - Vector2(30, 30)
	_front.add_child(_line(Screen.heading(mission.display_name, 25, Palette.TEXT), ARCH_FOOT + 12))
	var count := Screen.label("%d / %d" % [shown, mission.target], 15, Palette.MUTED)
	_front.add_child(_line(count, ARCH_FOOT + 70))
	var rewards := HBoxContainer.new()
	rewards.alignment = BoxContainer.ALIGNMENT_CENTER
	rewards.add_theme_constant_override("separation", 18)
	for currency: StringName in [&"crystals", &"gold", &"xp_potions"]:
		if mission.get(currency):
			rewards.add_child(Screen.amount(currency, mission.get(currency), 20))
	rewards.position = Vector2(0, ARCH_FOOT + 94)
	rewards.size.x = CARD.x
	_front.add_child(rewards)
	_ignore_mouse(_tilt)
	if action:
		action.name = "Claim"
		_front.add_child(action)
		action.size = action.get_combined_minimum_size()
		action.position = Vector2((CARD.x - action.size.x) / 2, CARD.y - 14 - action.size.y)
		if action.size.y >= SEAL:
			action.position.y = CARD.y - SEAL * 0.84
	mouse_entered.connect(_raise.bind(-LIFT))
	mouse_exited.connect(_raise.bind(0.0))


func _raise(to: float) -> void:
	if GameState.animated():
		create_tween().tween_property(_tilt, "position:y", to, 0.14).set_ease(Tween.EASE_OUT)


static func _line(text: Label, y: float) -> Label:
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.position = Vector2(8, y)
	text.size.x = CARD.x - 16
	return text


static func _ignore_mouse(node: Control) -> void:
	node.mouse_filter = MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control:
			_ignore_mouse(child)


func _draw_front(shown: int, target: int) -> void:
	_front.draw_rect(Rect2(Vector2(5, 9), CARD), Color(0, 0, 0, 0.35))
	_front.draw_rect(Rect2(Vector2.ZERO, CARD), DARK)
	var arch := PackedVector2Array([Vector2(24, ARCH_FOOT)])
	for i in 33:
		arch.append(MIDDLE + Vector2.from_angle(PI + i * PI / 32) * 114)
	arch.append(Vector2(CARD.x - 24, ARCH_FOOT))
	_front.draw_colored_polygon(arch, ARCH)
	Engraving.rays(_front, MIDDLE, 58, 100, 48, 1.4)
	_front.draw_circle(MIDDLE, 50, HUB, true, -1.0, true)
	Engraving.ring(_front, MIDDLE, 50)
	arch.append(arch[0])
	_front.draw_polyline(arch, Palette.GOLD, 2.0, true)
	for y in [6.0, 11.0]:
		_front.draw_line(
			Vector2(13, ARCH_FOOT + y), Vector2(CARD.x - 13, ARCH_FOOT + y), Palette.GOLD, 1.2
		)
	Engraving.border(_front, Rect2(Vector2.ZERO, CARD))
	var gap := minf(27, 220.0 / target)
	for i in target:
		var at := Vector2(CARD.x / 2 + (i - (target - 1) / 2.0) * gap, ARCH_FOOT + 59)
		var tone := Palette.GOLD_LIT if i < shown else Color(Palette.GOLD, 0.65)
		Engraving.star(_front, at, 10, tone, i < shown)


func _draw_back() -> void:
	_back.draw_rect(Rect2(Vector2(5, 9), CARD), Color(0, 0, 0, 0.35))
	_back.draw_rect(Rect2(Vector2.ZERO, CARD), GILT)
	var middle := CARD / 2 - Vector2(0, 20)
	Engraving.rays(_back, middle, 74, 128, 40, 1.8, 0.75, Color(GILT_INK, 0.6))
	_back.draw_circle(middle, 60, HUB, true, -1.0, true)
	Engraving.border(_back, Rect2(Vector2.ZERO, CARD), 6, Color("8a6034"))
