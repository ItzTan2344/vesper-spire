class_name ArenaLayout
extends RefCounted
## Responsive battle arena math: centered formation slots, floor pads and bottom synergy labels.

const BASE_SIZE := Vector2(1280.0, 720.0)
## Card centers for the attacker's slots (Front, Mid A, Mid B, Back). The defender mirrors them.
const SLOT_CENTERS := [Vector2(520, 404), Vector2(330, 274), Vector2(330, 534), Vector2(132, 404)]


static func make_backdrop() -> ColorRect:
	var sky := Screen.backdrop(Color("4a3a8c"), 1.0)
	var mat := sky.material as ShaderMaterial
	mat.set_shader_parameter("city", preload("res://assets/moon_gate.svg"))
	return sky


static func slot_center(viewport_size: Vector2, side: int, slot: int) -> Vector2:
	var area := viewport_size if viewport_size.x > 0.0 and viewport_size.y > 0.0 else BASE_SIZE
	var center: Vector2 = SLOT_CENTERS[slot]
	if side == BattleSim.DEFENDER:
		center.x = BASE_SIZE.x - center.x
	return center + (area - BASE_SIZE) * 0.5


## Glowing platforms under every formation slot, redrawn dynamically for the live viewport.
static func make_floor(owner: Control, ally_glow: Color, enemy_glow: Color) -> Control:
	var floor_node := Control.new()
	floor_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	floor_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor_node.draw.connect(_draw_floor.bind(floor_node, owner, ally_glow, enemy_glow))
	return floor_node


static func _draw_floor(
	canvas: Control, owner: Control, ally_glow: Color, enemy_glow: Color
) -> void:
	for side in [BattleSim.ATTACKER, BattleSim.DEFENDER]:
		var glow: Color = ally_glow if side == BattleSim.ATTACKER else enemy_glow
		for slot in SLOT_CENTERS.size():
			var center := slot_center(owner.size, side, slot) + Vector2(0, TroopCard.SIZE.y / 2 - 4)
			canvas.draw_set_transform(center, 0.0, Vector2(1.0, 0.26))
			for ring in 6:
				canvas.draw_circle(
					Vector2.ZERO, 100.0 - ring * 13.0, Color(glow, 0.04 + ring * 0.02)
				)
			canvas.draw_arc(Vector2.ZERO, 94.0, 0, TAU, 48, Color(glow, 0.6), 2.0, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func make_synergy_label(
	node_name: String, align_right: bool, color: Color, align: HorizontalAlignment
) -> Label:
	var lbl := Screen.label("", 13, color)
	lbl.name = node_name
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if align_right:
		lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		lbl.offset_left = -608.0
		lbl.offset_right = -148.0
	else:
		lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		lbl.offset_left = 148.0
		lbl.offset_right = 608.0
	lbl.offset_top = -45.0
	lbl.offset_bottom = -21.0
	lbl.custom_minimum_size = Vector2(460, 24)
	lbl.horizontal_alignment = align
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return lbl
