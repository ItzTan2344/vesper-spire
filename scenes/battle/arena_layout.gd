class_name ArenaLayout
extends RefCounted
## Responsive battle arena math: centered formation slots, floor pads and bottom synergy labels.

const MOON_GATE := preload("res://assets/moon_gate.svg")
const BASE_SIZE := Vector2(1280.0, 720.0)
## Card centers for the attacker's slots (Front, Mid A, Mid B, Back). The defender mirrors them.
const SLOT_CENTERS := [Vector2(520, 404), Vector2(330, 274), Vector2(330, 534), Vector2(132, 404)]
## Where a beast's small card sits from its master's center: the same spot in every slot, so it's
## clear whose beast it is. The defender mirrors it.
const BEAST_OFFSET := Vector2(-80, -10)


static func make_backdrop() -> ColorRect:
	var sky := Screen.backdrop(Color("4a3a8c"), 1.0)
	var mat := sky.material as ShaderMaterial
	mat.set_shader_parameter("city", MOON_GATE)
	return sky


## Paints the backdrop with a chapter's scenery, sky, floor and skyline.
static func apply_arena(backdrop: ColorRect, chapter: ChapterData) -> void:
	var mat: ShaderMaterial = backdrop.material
	mat.set_shader_parameter("city", chapter.arena_scenery if chapter.arena_scenery else MOON_GATE)
	mat.set_shader_parameter("top_color", chapter.arena_top)
	mat.set_shader_parameter("bottom_color", chapter.arena_bottom)
	mat.set_shader_parameter("glow_color", chapter.arena_glow)
	mat.set_shader_parameter("floor_color", chapter.arena_floor)
	mat.set_shader_parameter("floor_style", chapter.arena_floor_style)
	mat.set_shader_parameter("ridge_color", chapter.arena_ridge)
	mat.set_shader_parameter("ridge_height", chapter.arena_ridge_height)
	mat.set_shader_parameter("ridge_sharpness", chapter.arena_ridge_sharpness)
	mat.set_shader_parameter("ridge_scale", chapter.arena_ridge_scale)


static func slot_center(viewport_size: Vector2, side: int, slot: int, beast := false) -> Vector2:
	var area := viewport_size if viewport_size.x > 0.0 and viewport_size.y > 0.0 else BASE_SIZE
	var center: Vector2 = SLOT_CENTERS[slot]
	if beast:
		center += BEAST_OFFSET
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


static func make_omen_banner() -> PanelContainer:
	var banner := PanelContainer.new()
	banner.name = "OmenBanner"
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.position.y = 114
	var style := Palette.panel_style(Color(Palette.PANEL, 0.88), Palette.OMEN, 10)
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	style.content_margin_left = 12
	style.content_margin_right = 12
	banner.add_theme_stylebox_override("panel", style)
	var lbl := Screen.label("", 14, Palette.TEXT)
	lbl.name = "OmenText"
	banner.add_child(lbl)
	banner.hide()
	return banner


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


static func synergy_summary(sim: BattleSim, side: int) -> String:
	if not sim:
		return ""
	var parts := PackedStringArray()
	for family in sim.balance.families:
		var count := 0
		for unit in sim.units:
			if unit.side == side and not unit.is_beast() and unit.troop.family == family.id:
				count += 1
		var active := family.active_bonuses(count)
		if active.is_empty():
			continue
		var bonus_texts := PackedStringArray()
		for b in active:
			bonus_texts.append(SkillText.family_bonus(b))
		parts.append("%s (%d): %s" % [family.display_name, count, ", ".join(bonus_texts)])
	return "  ·  ".join(parts)


static func style_hud(screen: Control, ally_glow: Color, enemy_glow: Color) -> void:
	for panel: PanelContainer in [screen.get_node("%Controls"), screen.get_node("RoundBanner")]:
		panel.add_theme_stylebox_override("panel", HudButton.glass())
	(screen.get_node("%RoundLabel") as Label).label_settings = Palette.title_settings(
		20, Palette.TEXT
	)
	var stage_label: Label = screen.get_node("%StageLabel")
	stage_label.label_settings = Palette.title_settings(20)
	var stage_glass := HudButton.glass()
	stage_glass.content_margin_left = 18
	stage_glass.content_margin_right = 18
	stage_label.add_theme_stylebox_override("normal", stage_glass)
	(screen.get_node("%YourTeamLabel") as Label).label_settings = Palette.text_settings(
		16, ally_glow.lightened(0.3), Palette.HEAVY_FONT
	)
	(screen.get_node("%EnemyLabel") as Label).label_settings = Palette.text_settings(
		16, enemy_glow.lightened(0.3), Palette.HEAVY_FONT
	)
	(screen.get_node("%ResultDetail") as Label).add_theme_font_size_override("font_size", 19)


## A big "ROUND N" that swells and fades in the middle of the arena.
static func round_callout(arena: Control, viewport_width: float, round_num: int) -> void:
	title_callout(arena, viewport_width, "ROUND %d" % round_num)


static func title_callout(arena: Control, viewport_width: float, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.label_settings = Palette.title_settings(54, Color(Palette.GOLD, 0.9))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arena.add_child(label)
	var label_size := label.get_combined_minimum_size()
	label.size = label_size
	label.pivot_offset = label_size / 2
	label.position = Vector2((viewport_width - label_size.x) / 2, 84)
	label.modulate.a = 0.0
	label.scale = Vector2(0.8, 0.8)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "modulate:a", 1.0, 0.12)
	tween.tween_property(label, "scale", Vector2.ONE, 0.4).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(label, "modulate:a", 0.0, 0.25)
	tween.chain().tween_callback(label.queue_free)


## A pill with a skill or passive name above the card.
static func callout(arena: Control, card: TroopCard, text: String, accent: Color) -> void:
	var style := Palette.panel_style(Color(0.04, 0.04, 0.09, 0.92), accent, 14)
	style.set_border_width_all(2)
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", style)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text_label := Label.new()
	text_label.text = text
	text_label.label_settings = Palette.text_settings(17, Palette.TEXT, Palette.HEAVY_FONT)
	pill.add_child(text_label)
	arena.add_child(pill)
	var pill_size := pill.get_combined_minimum_size()
	pill.size = pill_size
	pill.pivot_offset = pill_size / 2
	pill.position = card.position + Vector2((TroopCard.SIZE.x - pill_size.x) / 2, -pill_size.y - 6)
	pill.scale = Vector2(0.6, 0.6)
	pill.modulate.a = 0.0
	var tween := pill.create_tween().set_parallel()
	tween.tween_property(pill, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK)
	tween.tween_property(pill, "modulate:a", 1.0, 0.1)
	tween.chain().tween_interval(0.55)
	tween.chain().tween_property(pill, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(pill.queue_free)
