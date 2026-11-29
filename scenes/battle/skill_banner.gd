extends Control
## Lightweight anime-style cut-in ribbon for active skills, rendered above the arena.

const HEIGHT := 60.0
const BAND_TOP := 112.0
const BAND_WIDTH := 456.0
const SLANT := 20.0

var _tint := Palette.GOLD
var _from_left := true
var _phase := 0.0
var _flash := 1.0


func play(troop: TroopData, skill_name: String, from_left: bool, duration: float) -> void:
	_tint = Palette.element(troop.element)
	_from_left = from_left
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(BAND_WIDTH, HEIGHT)
	var parent_width := get_parent_area_size().x
	if parent_width <= 0.0:
		parent_width = 1280.0
	var rest_x := (parent_width - BAND_WIDTH) * 0.5
	var start_x := rest_x + (-220.0 if from_left else 220.0)
	var drift_x := rest_x + (18.0 if from_left else -18.0)
	var exit_x := rest_x + (150.0 if from_left else -150.0)
	position = Vector2(start_x, BAND_TOP)
	modulate.a = 0.0

	_build_content(troop, skill_name)

	var enter_t := 0.11
	var exit_t := 0.14
	var hold_t := maxf(0.18, duration - enter_t)
	var total := enter_t + hold_t + exit_t

	var fx := create_tween().set_parallel(true)
	fx.tween_method(_set_flash, 1.0, 0.0, 0.20)
	fx.tween_method(_set_phase, 0.0, 1.0, total)

	var slide := create_tween().set_parallel(true)
	slide.tween_property(self, "position:x", rest_x, enter_t).set_trans(Tween.TRANS_EXPO).set_ease(
		Tween.EASE_OUT
	)
	slide.tween_property(self, "modulate:a", 1.0, 0.08)
	slide.chain().tween_property(self, "position:x", drift_x, hold_t).set_trans(Tween.TRANS_LINEAR)
	(
		slide
		. chain()
		. tween_property(self, "position:x", exit_x, exit_t)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_IN)
	)
	slide.tween_property(self, "modulate:a", 0.0, exit_t)
	slide.chain().tween_callback(queue_free)


func _build_content(troop: TroopData, skill_name: String) -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	margin.mouse_filter = MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = MOUSE_FILTER_IGNORE
	margin.add_child(row)

	var portrait_box := _make_portrait(troop)
	var text_col := _make_text(troop, skill_name)
	var badge := GameIcon.make(troop.element, 26, _tint.lightened(0.35))
	badge.size_flags_vertical = SIZE_SHRINK_CENTER

	if _from_left:
		row.add_child(portrait_box)
		row.add_child(text_col)
		row.add_child(badge)
	else:
		row.add_child(badge)
		row.add_child(text_col)
		row.add_child(portrait_box)


func _make_portrait(troop: TroopData) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(48, 48)
	frame.size_flags_vertical = SIZE_SHRINK_CENTER
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = _tint.darkened(0.75)
	style.border_color = _tint.lightened(0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(2)
	frame.add_theme_stylebox_override("panel", style)

	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(clip)

	if troop.art:
		var tex := TextureRect.new()
		tex.texture = troop.art
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		tex.mouse_filter = MOUSE_FILTER_IGNORE
		clip.add_child(tex)
	else:
		var icon := GameIcon.make(troop.element, 30, _tint.lightened(0.4))
		icon.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		clip.add_child(icon)
	return frame


func _make_text(troop: TroopData, skill_name: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	col.size_flags_vertical = SIZE_SHRINK_CENTER
	col.mouse_filter = MOUSE_FILTER_IGNORE

	var align := HORIZONTAL_ALIGNMENT_LEFT if _from_left else HORIZONTAL_ALIGNMENT_RIGHT

	var caster_label := Label.new()
	caster_label.text = troop.display_name.to_upper()
	var sub_font := FontVariation.new()
	sub_font.base_font = Palette.HEAVY_FONT
	sub_font.spacing_glyph = 2
	caster_label.label_settings = Palette.text_settings(12, _tint.lightened(0.45), sub_font)
	caster_label.horizontal_alignment = align
	caster_label.mouse_filter = MOUSE_FILTER_IGNORE
	col.add_child(caster_label)

	var title := Label.new()
	title.text = skill_name.to_upper()
	var settings := Palette.title_settings(26, Palette.TEXT)
	settings.outline_size = 5
	settings.outline_color = Color(0.03, 0.02, 0.08, 0.95)
	title.label_settings = settings
	title.horizontal_alignment = align
	title.mouse_filter = MOUSE_FILTER_IGNORE
	col.add_child(title)
	return col


func _set_phase(value: float) -> void:
	_phase = value
	queue_redraw()


func _set_flash(value: float) -> void:
	_flash = value
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var tilt := SLANT if _from_left else -SLANT
	var body := PackedVector2Array(
		[
			Vector2(maxf(0.0, tilt), 0.0),
			Vector2(w + minf(0.0, tilt), 0.0),
			Vector2(w - maxf(0.0, tilt), h),
			Vector2(-minf(0.0, tilt), h),
		]
	)
	# Soft outer aura behind the ribbon.
	var glow_poly := PackedVector2Array(
		[
			body[0] + Vector2(-8, -4),
			body[1] + Vector2(8, -4),
			body[2] + Vector2(8, 4),
			body[3] + Vector2(-8, 4),
		]
	)
	draw_colored_polygon(glow_poly, Color(_tint, 0.22 + _flash * 0.25))
	draw_colored_polygon(body, Color(0.05, 0.06, 0.13, 0.90))

	# Element tint gradient wedge on the caster's side.
	var accent_end := w * 0.42
	if _from_left:
		var wedge := PackedVector2Array(
			[body[0], Vector2(accent_end, 0.0), Vector2(accent_end - SLANT, h), body[3]]
		)
		draw_colored_polygon(wedge, Color(_tint, 0.24 + _flash * 0.18))
	else:
		var wedge := PackedVector2Array(
			[Vector2(w - accent_end, 0.0), body[1], body[2], Vector2(w - accent_end + SLANT, h)]
		)
		draw_colored_polygon(wedge, Color(_tint, 0.24 + _flash * 0.18))

	# Animated anime speed lines streaking across the ribbon.
	var dir := 1.0 if _from_left else -1.0
	for i in 5:
		var y := lerpf(11.0, h - 11.0, i / 4.0)
		var speed := 1.0 + (i % 3) * 0.35
		var t := fposmod(_phase * speed + i * 0.23, 1.0)
		var seg_len := 72.0 + (i % 2) * 48.0
		var x0 := lerpf(28.0, w - 28.0 - seg_len, t if dir > 0.0 else 1.0 - t)
		var alpha := sin(t * PI) * 0.42
		draw_line(
			Vector2(x0, y),
			Vector2(x0 + seg_len, y),
			Color(_tint.lightened(0.6), alpha),
			2.0 if i % 2 == 0 else 1.2,
			true
		)

	# Glowing top and bottom rails + crisp white highlight.
	var rail := _tint.lightened(0.35 + _flash * 0.45)
	draw_line(body[0], body[1], Color(_tint, 0.55), 6.0, true)
	draw_line(body[0], body[1], rail, 2.5, true)
	draw_line(body[3], body[2], Color(_tint, 0.55), 6.0, true)
	draw_line(body[3], body[2], rail, 2.5, true)

	# Side accent chevrons.
	draw_line(body[0], body[3], Color(rail, 0.9), 3.0, true)
	draw_line(body[1], body[2], Color(rail, 0.9), 3.0, true)
