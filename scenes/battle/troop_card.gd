class_name TroopCard
extends PanelContainer
## A troop card: element portrait with a monogram, rarity frame, archetype tag and name.
## Battle mode (setup) shows live HP and statuses; collection mode (setup_troop) shows
## level and stars. Built in code so every screen can make one with TroopCard.new().

signal pressed

const SIZE := Vector2(150, 206)
## The sideways card: art on the left, text on the right.
const SIDEWAYS_SIZE := Vector2(240, 130)
const SIDEWAYS_ART := 96.0
const PORTRAIT_SHADER := preload("res://assets/shaders/portrait.gdshader")
const FRAME_PATH := "res://assets/cards/frames/%s.svg"
const ACTIVE_BORDER := Palette.GOLD
## Status seal size, and the width they may fill beside the family icon.
const STATUS_PX := 25.0
const STATUS_ROW := 110.0
## A beast's whole card is this much smaller than its master's.
const BEAST_SCALE := 0.55

static var _frame_cache := {}
static var _framed_style_cache := {}

var max_hp := 1
var hp := 0
var troop: TroopData
var aura: StatusAura
var home_position := Vector2.ZERO
## Resting size: 1, or BEAST_SCALE for a beast.
var base_scale := 1.0
var clickable := false:
	set(value):
		clickable = value
		mouse_filter = MOUSE_FILTER_STOP if value else MOUSE_FILTER_IGNORE
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if value else CURSOR_ARROW
var selected := false:
	set(value):
		selected = value
		_refresh_border()

var _column: BoxContainer
var _slot_label: Label
var _style: StyleBoxFlat
var _rarity_color := Palette.MUTED
var _active := false
var _dead := false
var _hovered := false
var _has_art := false
var _motion_tween: Tween
var _flash_tween: Tween
var _foil_tween: Tween
var _shader_rect: ColorRect
var _art: TextureRect
var _frame_top: TextureRect
var _glow: Panel
var _glow_style: StyleBoxFlat
var _portrait_material: ShaderMaterial
var _watermark: GameIcon
var _monogram: Label
var _gems: HBoxContainer
var _element_icon: GameIcon
var _family_icon: GameIcon
var _corner_label: Label
var _statuses: HBoxContainer
var _skull: GameIcon
var _tag_label: Label
var _name_label: Label
var _stars: HBoxContainer
var _star_row: HBoxContainer
var _dupe_badge: PanelContainer
var _dupe_label: Label
var _team_badge: PanelContainer
var _team_label: Label
var _cooldown_row: HBoxContainer
var _cooldown_pills: Array[PanelContainer] = []
var _cooldown_labels: Array[Label] = []
var _stat_labels := {}
var _hp_bar: HealthBar


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	pivot_offset = SIZE / 2
	mouse_filter = MOUSE_FILTER_IGNORE
	_style = StyleBoxFlat.new()
	_style.bg_color = Color("0f1220")
	_style.set_border_width_all(2)
	_style.set_corner_radius_all(10)
	_style.set_content_margin_all(4)
	_style.shadow_color = Color(0, 0, 0, 0.5)
	_style.shadow_size = 8
	_style.shadow_offset = Vector2(0, 4)
	add_theme_stylebox_override("panel", _style)
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))
	_build()


func _build() -> void:
	_column = BoxContainer.new()
	_column.vertical = true
	_column.add_theme_constant_override("separation", 0)
	_column.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_column)

	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(0, 104)
	portrait.clip_contents = true
	portrait.mouse_filter = MOUSE_FILTER_IGNORE
	_column.add_child(portrait)
	_shader_rect = ColorRect.new()
	_portrait_material = ShaderMaterial.new()
	_portrait_material.shader = PORTRAIT_SHADER
	_shader_rect.material = _portrait_material
	_fill(_shader_rect)
	portrait.add_child(_shader_rect)
	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fill(_art)
	portrait.add_child(_art)
	# The frame's ornaments reach into the art window, so draw it over the art too (the
	# portrait clips it to the window). The panel's own stylebox draws it behind everything.
	_frame_top = TextureRect.new()
	_frame_top.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame_top.stretch_mode = TextureRect.STRETCH_SCALE
	_frame_top.mouse_filter = MOUSE_FILTER_IGNORE
	_frame_top.position = Vector2(-4, -4)
	_frame_top.size = SIZE
	portrait.add_child(_frame_top)
	_watermark = GameIcon.new()
	_watermark.modulate.a = 0.2
	_fill(_watermark)
	portrait.add_child(_watermark)
	_monogram = Label.new()
	_monogram.label_settings = Palette.title_settings(46, Palette.TEXT)
	_monogram.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_monogram.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fill(_monogram)
	portrait.add_child(_monogram)
	_gems = HBoxContainer.new()
	_gems.add_theme_constant_override("separation", 1)
	_gems.position = Vector2(6, 8)
	portrait.add_child(_gems)
	_team_badge = PanelContainer.new()
	_team_badge.name = "TeamBadge"
	_team_badge.mouse_filter = MOUSE_FILTER_IGNORE
	_team_badge.position = Vector2(6, 22)
	var team_style := _round_style(Palette.GOLD, Color.TRANSPARENT, 0)
	team_style.content_margin_left = 5
	team_style.content_margin_right = 5
	_team_badge.add_theme_stylebox_override("panel", team_style)
	_team_label = Label.new()
	_team_label.label_settings = Palette.text_settings(10, Palette.INK, Palette.HEAVY_FONT)
	_team_badge.add_child(_team_label)
	_team_badge.hide()
	portrait.add_child(_team_badge)
	var badge := PanelContainer.new()
	badge.theme_type_variation = &"ChipPanel"
	badge.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	badge.position = Vector2(-31, 6)
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	portrait.add_child(badge)
	_element_icon = GameIcon.make(&"fire", 18)
	badge.add_child(_element_icon)
	badge.add_theme_stylebox_override("panel", _round_style(Palette.INK, Palette.LINE, 3))
	_family_icon = GameIcon.make(&"hollowborn", 18)
	_family_icon.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_family_icon.position = Vector2(6, -24)
	portrait.add_child(_family_icon)
	_corner_label = Label.new()
	_corner_label.label_settings = Palette.text_settings(14, Palette.TEXT, Palette.HEAVY_FONT)
	_corner_label.label_settings.outline_size = 4
	_corner_label.label_settings.outline_color = Color(0, 0, 0, 0.8)
	_corner_label.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	_corner_label.grow_horizontal = GROW_DIRECTION_BEGIN
	_corner_label.grow_vertical = GROW_DIRECTION_BEGIN
	_corner_label.position = Vector2(-8, -22)
	portrait.add_child(_corner_label)
	_statuses = HBoxContainer.new()
	_statuses.add_theme_constant_override("separation", 2)
	_statuses.alignment = BoxContainer.ALIGNMENT_END
	_statuses.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_statuses.offset_top = -STATUS_PX - 4
	_statuses.offset_bottom = -3
	_statuses.offset_right = -4
	_statuses.mouse_filter = MOUSE_FILTER_IGNORE
	portrait.add_child(_statuses)
	aura = StatusAura.new()
	aura.attach(self)
	_skull = GameIcon.make(&"skull", 0, Color(0.85, 0.85, 0.9, 0.9))
	_fill(_skull)
	_skull.offset_top = 22
	_skull.offset_bottom = -22
	_skull.hide()
	portrait.add_child(_skull)

	var info_margin := MarginContainer.new()
	info_margin.size_flags_vertical = SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		info_margin.add_theme_constant_override("margin_" + side, 6)
	info_margin.add_theme_constant_override("margin_top", 4)
	info_margin.add_theme_constant_override("margin_bottom", 0)
	info_margin.mouse_filter = MOUSE_FILTER_IGNORE
	_column.add_child(info_margin)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	info.mouse_filter = MOUSE_FILTER_IGNORE
	info_margin.add_child(info)
	_tag_label = Label.new()
	_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tag_font := Palette.spaced_font(Palette.HEAVY_FONT, 2)
	_tag_label.label_settings = Palette.text_settings(11, Palette.GOLD, tag_font)
	info.add_child(_tag_label)
	_name_label = Label.new()
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Each card resizes its own name, so it needs its own copy of the shared settings.
	_name_label.label_settings = (
		Palette.text_settings(16, Palette.TEXT, Palette.BOLD_FONT).duplicate()
	)
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_label.custom_minimum_size.x = 10
	info.add_child(_name_label)
	_star_row = HBoxContainer.new()
	_star_row.add_theme_constant_override("separation", 4)
	_star_row.custom_minimum_size.y = 18
	info.add_child(_star_row)
	_stars = HBoxContainer.new()
	_stars.alignment = BoxContainer.ALIGNMENT_CENTER
	_stars.add_theme_constant_override("separation", 1)
	_stars.size_flags_horizontal = SIZE_EXPAND_FILL
	_stars.size_flags_vertical = SIZE_SHRINK_CENTER
	_star_row.add_child(_stars)
	_dupe_badge = PanelContainer.new()
	_dupe_badge.mouse_filter = MOUSE_FILTER_IGNORE
	_dupe_badge.hide()
	_star_row.add_child(_dupe_badge)
	_dupe_label = Label.new()
	_dupe_label.label_settings = Palette.text_settings(13, Palette.INK, Palette.HEAVY_FONT)
	_dupe_badge.add_child(_dupe_label)
	_cooldown_row = HBoxContainer.new()
	_cooldown_row.name = "CooldownRow"
	_cooldown_row.add_theme_constant_override("separation", 4)
	_cooldown_row.custom_minimum_size.y = 18
	_cooldown_row.mouse_filter = MOUSE_FILTER_IGNORE
	_cooldown_row.hide()
	for idx in 2:
		var pill := PanelContainer.new()
		pill.mouse_filter = MOUSE_FILTER_IGNORE
		pill.size_flags_horizontal = SIZE_EXPAND_FILL
		var pill_lbl := Label.new()
		pill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pill_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pill_lbl.label_settings = Palette.text_settings(11, Palette.TEXT, Palette.HEAVY_FONT)
		pill.add_child(pill_lbl)
		_cooldown_row.add_child(pill)
		_cooldown_pills.append(pill)
		_cooldown_labels.append(pill_lbl)
	info.add_child(_cooldown_row)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 2)
	info.add_child(stats)
	for stat: StringName in [&"atk", &"def", &"spd"]:
		var group := HBoxContainer.new()
		group.size_flags_horizontal = SIZE_EXPAND_FILL
		group.alignment = BoxContainer.ALIGNMENT_CENTER
		group.add_theme_constant_override("separation", 2)
		group.add_child(GameIcon.make(stat, 12))
		var value := Label.new()
		value.label_settings = Palette.text_settings(13, Palette.TEXT.darkened(0.1))
		group.add_child(value)
		stats.add_child(group)
		_stat_labels[stat] = value
	_hp_bar = HealthBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 14)
	_hp_bar.hide()
	info.add_child(_hp_bar)
	# Highlight ring and glow for the framed look (the texture frame has no border of its own).
	_glow_style = StyleBoxFlat.new()
	_glow_style.bg_color = Color.TRANSPARENT
	_glow_style.border_color = ACTIVE_BORDER
	_glow_style.set_corner_radius_all(8)
	_glow = Panel.new()
	_glow.add_theme_stylebox_override("panel", _glow_style)
	_glow.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_glow)


## Battle mode: live HP, statuses and the active highlight.
func setup(unit: BattleUnit) -> void:
	_apply_troop(unit.troop)
	set_battle_stats(unit)
	_star_row.hide()
	_team_badge.hide()
	_cooldown_row.show()
	set_cooldowns(0, 0)
	_corner_label.text = ""
	max_hp = unit.max_hp
	_hp_bar.show()
	if unit.is_beast():
		_shrink_to_beast()
	elif unit.side == BattleSim.DEFENDER and unit.troop.summons_beasts():
		_clear_right_edge()
	set_hp(max_hp)  # The sim has already run, so unit.hp is the final HP.


## A defender's beast covers its master's right edge, so the status badges and the family icon
## swap sides.
func _clear_right_edge() -> void:
	_statuses.alignment = BoxContainer.ALIGNMENT_BEGIN
	_statuses.offset_left = 4
	_family_icon.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	_family_icon.offset_left = -24
	_family_icon.offset_top = -24
	_family_icon.offset_right = -6
	_family_icon.offset_bottom = -6


## Drops what can't be read at BEAST_SCALE and enlarges the rest. The inspector has the details.
func _shrink_to_beast() -> void:
	base_scale = BEAST_SCALE
	scale = Vector2.ONE * base_scale
	_tag_label.hide()
	_cooldown_row.hide()
	_family_icon.hide()
	(_stat_labels[&"atk"] as Label).get_parent().get_parent().hide()
	_name_label.text = _name_label.text.trim_prefix("Beast ")
	_name_label.label_settings.font_size = 26
	_hp_bar.custom_minimum_size.y = 28
	_hp_bar.font_size = 21


func set_battle_stats(unit: BattleUnit) -> void:
	_set_stats(
		roundi(unit.get_atk(false)), roundi(unit.get_def(false)), roundi(unit.get_spd(false))
	)


## Collection mode: level and stars instead of HP. A `slot_name` lays the card on its side, headed
## by that formation slot.
func setup_troop(
	p_troop: TroopData, stats: StatBlock, level: int, stars: int, max_stars: int, slot_name := ""
) -> void:
	_apply_troop(p_troop)
	_set_stats(stats.atk, stats.def, stats.spd)
	_hp_bar.hide()
	_cooldown_row.hide()
	_corner_label.text = "Lv %d" % level
	Screen.clear(_stars)
	GameIcon.add_stars(_stars, stars, max_stars, 12)
	_star_row.show()
	if slot_name:
		_lay_sideways(slot_name)


## The rarity frame only fits an upright card, so a plain rarity border replaces it.
func _lay_sideways(slot_name: String) -> void:
	custom_minimum_size = SIDEWAYS_SIZE
	size = SIDEWAYS_SIZE
	pivot_offset = SIDEWAYS_SIZE / 2
	_column.vertical = false
	(_art.get_parent() as Control).custom_minimum_size = Vector2(SIDEWAYS_ART, 0)
	_frame_top.hide()
	add_theme_stylebox_override("panel", _style)
	var info := _name_label.get_parent()
	var info_margin := info.get_parent() as MarginContainer
	info_margin.size_flags_horizontal = SIZE_EXPAND_FILL
	info_margin.add_theme_constant_override("margin_bottom", 5)
	_slot_label = Label.new()
	_slot_label.name = "Caption"
	_slot_label.text = slot_name
	_slot_label.label_settings = Palette.text_settings(17).duplicate()
	info.add_child(_slot_label)
	info.move_child(_slot_label, 0)
	_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_stars.alignment = BoxContainer.ALIGNMENT_BEGIN
	# Equal columns along the bottom edge, so the stats line up from card to card.
	for value: Label in _stat_labels.values():
		(value.get_parent() as HBoxContainer).alignment = BoxContainer.ALIGNMENT_BEGIN
	var stats := (_stat_labels[&"atk"] as Label).get_parent().get_parent() as Control
	stats.size_flags_vertical = SIZE_EXPAND | SIZE_SHRINK_END
	_refresh_border()


## Collection mode: marks a troop that is assigned to an active team slot (-1 hides it).
func set_team_slot(slot_index: int) -> void:
	_team_badge.visible = slot_index >= 0
	if slot_index >= 0:
		var short_names := ["FRONT", "MID A", "MID B", "BACK"]
		_team_label.text = short_names[slot_index] if slot_index < short_names.size() else "TEAM"


## Battle mode: updates the S1/S2 skill cooldown pips (0 = ready, >0 = turns remaining).
func set_cooldowns(cd1: int, cd2: int) -> void:
	var values := [cd1, cd2]
	var skills: Array[SkillData] = [
		troop.skill_1 if troop else null,
		troop.skill_2 if troop else null,
	]
	for i in 2:
		var has_skill := skills[i] != null
		_cooldown_pills[i].visible = has_skill
		if not has_skill:
			continue
		var rem: int = maxi(0, values[i])
		var is_ready := rem == 0
		_cooldown_labels[i].text = (
			"S%d READY" % (i + 1) if is_ready else "S%d CD %d" % [i + 1, rem]
		)
		_cooldown_labels[i].label_settings.font_color = (
			Palette.GOLD.lightened(0.3) if is_ready else Palette.MUTED.lightened(0.15)
		)
		var bg := Color("302535") if is_ready else Palette.INK
		var border := Palette.GOLD_DEEP if is_ready else Palette.LINE
		var style := _round_style(bg, border, 1)
		style.set_corner_radius_all(3)
		_cooldown_pills[i].add_theme_stylebox_override("panel", style)


## Collection mode: a pill with unspent duplicates. Green once they pay for the next star.
## `needed` 0 means max stars.
func set_dupes(dupes: int, needed: int) -> void:
	_dupe_badge.visible = dupes > 0
	_dupe_label.text = "+%d" % dupes
	var is_ready := needed > 0 and dupes >= needed
	var style := _round_style(Palette.GOOD if is_ready else Palette.GOLD, Color.TRANSPARENT, 0)
	style.content_margin_left = 5
	style.content_margin_right = 5
	_dupe_badge.add_theme_stylebox_override("panel", style)


## Battle mode: an elite enemy's red affix chip. Its tooltip is the affix rule.
func set_elite(affix: AffixData) -> void:
	var chip := PanelContainer.new()
	var style := _round_style(Palette.ELITE.darkened(0.25), Palette.ELITE, 0)
	style.content_margin_left = 5
	style.content_margin_right = 5
	chip.add_theme_stylebox_override("panel", style)
	chip.position = Vector2(6, 24)
	chip.tooltip_text = SkillText.affix(affix)
	var text := Label.new()
	text.label_settings = Palette.text_settings(11, Palette.TEXT, Palette.HEAVY_FONT)
	text.text = "ELITE · %s" % affix.display_name
	chip.add_child(text)
	_gems.get_parent().add_child(chip)


func set_hp(value: int) -> void:
	hp = value
	_hp_bar.set_ratio(float(hp) / max_hp, "%d / %d" % [hp, max_hp])


func set_active(active: bool) -> void:
	_active = active
	_refresh_border()
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", _rest_scale(), 0.15)


func flash(tint := Color.WHITE) -> void:
	if _flash_tween:
		_flash_tween.kill()
	var peak := Color(1.0 + tint.r * 1.15, 1.0 + tint.g * 1.15, 1.0 + tint.b * 1.15)
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, "self_modulate", peak, 0.04)
	_flash_tween.tween_property(self, "self_modulate", Color.WHITE, 0.18)


func play_lunge(aim: Vector2, duration: float) -> void:
	if _dead:
		return
	var base := _base_position()
	var side := signf(aim.x)
	if is_zero_approx(side):
		side = 1.0
	_reset_motion()
	z_index = 2
	_motion_tween = create_tween()
	_motion_tween.set_parallel(true)
	_motion_tween.tween_property(self, "position", base - aim * 12.0, 0.06)
	_motion_tween.tween_property(self, "rotation", -side * 0.11, 0.06)
	_motion_tween.tween_property(self, "scale", _rest_scale() * 1.04, 0.06)
	var lunge_t := maxf(0.08, duration - 0.06)
	_motion_tween.chain()
	(
		_motion_tween
		. tween_property(self, "position", base + aim * 48.0, lunge_t)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	_motion_tween.tween_property(self, "rotation", side * 0.15, lunge_t)
	_motion_tween.tween_property(self, "scale", _rest_scale() * 1.10, lunge_t)
	_motion_tween.chain()
	_motion_tween.tween_property(self, "position", base, 0.14).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_OUT
	)
	_motion_tween.tween_property(self, "rotation", 0.0, 0.14)
	_motion_tween.tween_property(self, "scale", _rest_scale(), 0.14)
	_motion_tween.chain().tween_callback(func() -> void: z_index = 0)


func play_cast_surge(color: Color, aim: Vector2, duration: float, is_active_skill: bool) -> void:
	if _dead:
		return
	flash(color)
	var base := _base_position()
	_reset_motion()
	if not is_active_skill:
		_motion_tween = create_tween()
		(
			_motion_tween
			. tween_property(self, "scale", _rest_scale() * 1.09, 0.09)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
		_motion_tween.tween_property(self, "scale", _rest_scale(), 0.16)
		return
	var side := signf(aim.x)
	if is_zero_approx(side):
		side = 1.0
	var windup := duration * 0.36
	var release := duration * 0.34
	z_index = 2
	_motion_tween = create_tween()
	_motion_tween.set_parallel(true)
	(
		_motion_tween
		. tween_property(self, "position", base + Vector2(-aim.x * 8.0, -16.0), windup)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)
	(
		_motion_tween
		. tween_property(self, "scale", _rest_scale() * 1.15, windup)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	_motion_tween.tween_property(self, "rotation", -side * 0.08, windup)
	_motion_tween.chain()
	(
		_motion_tween
		. tween_property(self, "position", base + Vector2(aim.x * 24.0, -6.0), release)
		. set_trans(Tween.TRANS_EXPO)
		. set_ease(Tween.EASE_OUT)
	)
	_motion_tween.tween_property(self, "rotation", side * 0.10, release)
	_motion_tween.chain()
	_motion_tween.tween_property(self, "position", base, 0.18).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_OUT
	)
	_motion_tween.tween_property(self, "rotation", 0.0, 0.18)
	_motion_tween.tween_property(self, "scale", _rest_scale(), 0.18)
	_motion_tween.chain().tween_callback(func() -> void: z_index = 0)


func play_hit_recoil(knock_dir: Vector2, heavy: bool, tint := Color.WHITE) -> void:
	flash(tint)
	if _dead or GameState.save.reduce_effects:
		return
	var base := _base_position()
	var dist := 26.0 if heavy else 15.0
	var tilt := signf(knock_dir.x) * (0.14 if heavy else 0.08)
	var squash := Vector2(0.92, 1.07) if heavy else Vector2(0.96, 1.03)
	_reset_motion()
	_motion_tween = create_tween()
	_motion_tween.set_parallel(true)
	(
		_motion_tween
		. tween_property(self, "position", base + knock_dir * dist, 0.055)
		. set_trans(Tween.TRANS_EXPO)
		. set_ease(Tween.EASE_OUT)
	)
	_motion_tween.tween_property(self, "rotation", tilt, 0.055)
	_motion_tween.tween_property(self, "scale", _rest_scale() * squash, 0.055)
	_motion_tween.chain()
	(
		_motion_tween
		. tween_property(self, "position", base, 0.18 if heavy else 0.14)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	_motion_tween.tween_property(self, "rotation", 0.0, 0.16)
	_motion_tween.tween_property(self, "scale", _rest_scale(), 0.16)


func play_dodge_step() -> void:
	if _dead or GameState.save.reduce_effects:
		return
	var base := _base_position()
	_reset_motion()
	_motion_tween = create_tween()
	_motion_tween.set_parallel(true)
	_motion_tween.tween_property(self, "position", base + Vector2(0.0, -22.0), 0.07)
	_motion_tween.tween_property(self, "rotation", 0.10, 0.07)
	_motion_tween.tween_property(self, "modulate:a", 0.52, 0.07)
	_motion_tween.chain()
	_motion_tween.tween_property(self, "position", base, 0.16).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_OUT
	)
	_motion_tween.tween_property(self, "rotation", 0.0, 0.16)
	_motion_tween.tween_property(self, "modulate:a", 1.0, 0.16)


func play_support_glow(tint: Color) -> void:
	flash(tint)
	if _dead or GameState.save.reduce_effects:
		return
	var base := _base_position()
	_reset_motion()
	_motion_tween = create_tween()
	_motion_tween.set_parallel(true)
	_motion_tween.tween_property(self, "position", base + Vector2(0.0, -10.0), 0.10)
	_motion_tween.tween_property(self, "scale", _rest_scale() * 1.06, 0.10)
	_motion_tween.chain()
	_motion_tween.tween_property(self, "position", base, 0.16).set_trans(Tween.TRANS_SINE)
	_motion_tween.tween_property(self, "scale", _rest_scale(), 0.16)


func die() -> void:
	_dead = true
	_reset_motion()
	set_active(false)
	clear_statuses()
	_skull.show()
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position", _base_position(), 0.18)
	tween.tween_property(self, "rotation", 0.0, 0.18)
	# A fallen beast leaves the field, so the next one can take its place.
	var is_beast := troop is BeastData
	if is_beast:
		clickable = false
	tween.tween_property(self, "modulate", Color(0.42, 0.4, 0.48, 0.0 if is_beast else 0.6), 0.35)
	tween.tween_property(self, "scale", Vector2.ONE * 0.94 * base_scale, 0.35)


func _rest_scale() -> Vector2:
	return Vector2.ONE * base_scale * (1.08 if _active else 1.0)


func _base_position() -> Vector2:
	return home_position if home_position != Vector2.ZERO else position


func _reset_motion() -> void:
	z_index = 0
	if _motion_tween:
		_motion_tween.kill()
		_motion_tween = null


func add_status(status: int) -> void:
	_drop_badge(status)
	var badge := StatusSeal.make(status, STATUS_PX)
	badge.name = "Status%d" % status
	_statuses.add_child(badge)
	_fit_statuses()
	badge.scale = Vector2.ONE * 1.8
	badge.create_tween().tween_property(badge, "scale", Vector2.ONE, 0.25).set_trans(
		Tween.TRANS_BACK
	)
	if not GameState.save.reduce_effects:
		aura.add(status)
		_stamp(status)


func remove_status(status: int) -> void:
	aura.remove(status)
	_drop_badge(status)
	_fit_statuses()


## Matches the lasting visuals to Reduce Effects when it changes mid-battle.
func refresh_effects() -> void:
	aura.clear()
	if not GameState.save.reduce_effects:
		for seal: StatusSeal in _statuses.get_children():
			aura.add(seal.status)


func _drop_badge(status: int) -> void:
	var badge := _statuses.get_node_or_null("Status%d" % status)
	if badge:
		_statuses.remove_child(badge)
		badge.queue_free()


## Overlaps the seals once they would run into the family icon.
func _fit_statuses() -> void:
	var count := _statuses.get_child_count()
	var gap := 2
	if count > 1:
		gap = mini(gap, floori((STATUS_ROW - count * STATUS_PX) / (count - 1)))
	_statuses.add_theme_constant_override("separation", gap)


## The seal slams onto the portrait as the status lands, below the floating numbers.
func _stamp(status: int) -> void:
	var stamp := StatusSeal.make(status, 46)
	_statuses.get_parent().add_child(stamp)
	stamp.position = Vector2((SIZE.x - 8 - stamp.size.x) / 2, 54)
	stamp.scale = Vector2.ONE * 1.7
	stamp.modulate.a = 0.0
	var tween := stamp.create_tween()
	tween.tween_property(stamp, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	tween.parallel().tween_property(stamp, "modulate:a", 0.95, 0.08)
	tween.tween_interval(0.22)
	tween.tween_property(stamp, "modulate:a", 0.0, 0.22)
	tween.parallel().tween_property(stamp, "scale", Vector2.ONE * 0.6, 0.22)
	tween.tween_callback(stamp.queue_free)


func clear_statuses() -> void:
	Screen.clear(_statuses)
	aura.clear()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if clickable and click and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed:
		accept_event()
		pressed.emit()


func _apply_troop(p_troop: TroopData) -> void:
	troop = p_troop
	var element := Palette.element(troop.element)
	_rarity_color = Palette.rarity(troop.rarity)
	_tag_label.label_settings.font_color = _rarity_color.lightened(0.35)
	var words := troop.display_name.split(" ", false)
	var tag := _family_tag(troop.family)
	if words.size() > 1 and words[0] == tag:
		_tag_label.text = tag.to_upper()
		words.remove_at(0)
	else:
		_tag_label.text = String(troop.family).capitalize().to_upper()
	_name_label.text = " ".join(words) if words else String(troop.id)
	var name_size := 16
	while (
		name_size > 12
		and (
			(
				Palette
				. BOLD_FONT
				. get_string_size(_name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size)
				. x
			)
			> SIZE.x - 22
		)
	):
		name_size -= 1
	_name_label.label_settings.font_size = name_size
	_monogram.text = ""
	for word in words.slice(-2):
		_monogram.text += word[0]
	_monogram.label_settings.outline_color = element.darkened(0.7)
	_portrait_material.set_shader_parameter("base_color", element)
	_portrait_material.set_shader_parameter("deep_color", element.darkened(0.88))
	var foil: float = {&"epic": 0.6, &"legendary": 1.0}.get(troop.rarity, 0.0)
	_portrait_material.set_shader_parameter("foil", 0.0 if GameState.save.reduce_effects else foil)
	_portrait_material.set_shader_parameter("seed", float(hash(troop.id) % 997) / 997.0)
	_watermark.kind = troop.element
	_watermark.color = element.lightened(0.3)
	_element_icon.kind = troop.element
	_family_icon.kind = troop.family
	Screen.clear(_gems)
	for i in Palette.RARITY_GEMS.get(troop.rarity, 1):
		_gems.add_child(GameIcon.make(&"rarity_gem", 12, _rarity_color))
	_style.set_border_width_all(3 if troop.rarity == &"legendary" else 2)
	_apply_art()
	_refresh_border()


## Card art: the portrait plus the rarity frame. Without either, the old monogram look stays.
func _apply_art() -> void:
	var frame := _rarity_frame(troop.rarity)
	_has_art = troop.art != null and frame != null
	_portrait_material.set_shader_parameter("illustrated", _has_art)
	_art.material = _portrait_material
	_shader_rect.visible = not _has_art
	_watermark.visible = not _has_art
	_monogram.visible = not _has_art
	_art.visible = _has_art
	_frame_top.visible = _has_art
	if not _has_art:
		add_theme_stylebox_override("panel", _style)
		return
	_art.texture = troop.art
	_frame_top.texture = frame
	add_theme_stylebox_override("panel", _framed_style(troop.rarity, frame))


static func _rarity_frame(rarity: StringName) -> Texture2D:
	if _frame_cache.has(rarity):
		return _frame_cache[rarity]
	var frame_path := FRAME_PATH % rarity
	var frame: Texture2D = (
		load(frame_path) as Texture2D if ResourceLoader.exists(frame_path) else null
	)
	_frame_cache[rarity] = frame
	return frame


static func _framed_style(rarity: StringName, frame: Texture2D) -> StyleBoxTexture:
	if _framed_style_cache.has(rarity):
		return _framed_style_cache[rarity]
	var framed := StyleBoxTexture.new()
	framed.texture = frame
	framed.set_content_margin_all(4)
	_framed_style_cache[rarity] = framed
	return framed


func _set_stats(atk: int, def: int, spd: int) -> void:
	_stat_labels[&"atk"].text = str(atk)
	_stat_labels[&"def"].text = str(def)
	_stat_labels[&"spd"].text = str(spd)


func _refresh_border() -> void:
	var lit := _active or selected or (_hovered and clickable)
	# Ring only: a StyleBoxFlat shadow would also tint the card's transparent middle.
	_glow_style.set_border_width_all(3)
	_glow.visible = _frame_top.visible and lit
	if _slot_label:
		_slot_label.label_settings.font_color = Palette.GOLD if selected else Palette.TEXT
	_style.border_color = ACTIVE_BORDER if lit else _rarity_color.darkened(0.15)
	_style.shadow_color = Color(Palette.GOLD, 0.45) if lit else Color(0, 0, 0, 0.5)
	_style.shadow_size = 14 if lit else 8
	_style.shadow_offset = Vector2.ZERO if lit else Vector2(0, 4)


func _set_hovered(value: bool) -> void:
	_hovered = value
	_refresh_border()
	if not value or not clickable or not _has_art or GameState.save.reduce_effects:
		return
	if troop.rarity in [&"epic", &"legendary"]:
		if _foil_tween:
			_foil_tween.kill()
		_foil_tween = create_tween()
		_foil_tween.tween_method(_set_sweep, 0.0, 1.0, 0.7)


func _set_sweep(progress: float) -> void:
	_portrait_material.set_shader_parameter("sweep", progress)


static func _family_tag(family: StringName) -> String:
	var data := GameState.catalog.balance.family(family) if GameState.catalog else null
	return data.name_tag if data else ""


static func _fill(control: Control) -> void:
	control.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	control.mouse_filter = MOUSE_FILTER_IGNORE


static func _round_style(bg: Color, border := Color.TRANSPARENT, pad := 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(10)
	style.set_content_margin_all(pad)
	if border.a > 0.0:
		style.border_color = border
		style.set_border_width_all(1)
	return style


## HP bar with a trailing "damage chip" that drains after the real value drops.
class HealthBar:
	extends Control

	var ratio := 1.0
	var lag := 1.0
	var text := ""
	var font_size := 11
	var _lag_tween: Tween

	func set_ratio(value: float, p_text: String) -> void:
		var dropped := value < ratio
		ratio = clampf(value, 0.0, 1.0)
		text = p_text
		if _lag_tween:
			_lag_tween.kill()
		if dropped and is_inside_tree():
			_lag_tween = create_tween()
			_lag_tween.tween_interval(0.25)
			_lag_tween.tween_method(_set_lag, lag, ratio, 0.35)
		else:
			lag = ratio
		queue_redraw()

	func _set_lag(value: float) -> void:
		lag = value
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		_box(rect, Color("07080f"), Color("2f3858"))
		var inner := rect.grow(-2)
		if lag > ratio:
			_box(Rect2(inner.position, Vector2(inner.size.x * lag, inner.size.y)), Color("f4e2b8"))
		var fill := Palette.GOOD
		if ratio < 0.25:
			fill = Palette.BAD
		elif ratio < 0.5:
			fill = Palette.WARN
		if ratio > 0.0:
			var width := maxf(inner.size.x * ratio, 3.0)
			_box(Rect2(inner.position, Vector2(width, inner.size.y)), fill)
			var shine := Rect2(inner.position, Vector2(width, inner.size.y * 0.4))
			_box(shine, Color(1, 1, 1, 0.18))
		var font := Palette.HEAVY_FONT
		var width_px := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var baseline := Vector2((size.x - width_px) / 2, size.y / 2 + font_size * 0.36)
		draw_string_outline(
			font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(0, 0, 0, 0.9)
		)
		draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Palette.TEXT)

	func _box(rect: Rect2, bg: Color, border := Color.TRANSPARENT) -> void:
		var style := StyleBoxFlat.new()
		style.bg_color = bg
		style.set_corner_radius_all(4)
		if border.a > 0.0:
			style.border_color = border
			style.set_border_width_all(1)
		draw_style_box(style, rect)
