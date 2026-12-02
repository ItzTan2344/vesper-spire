class_name SignatureCutIn
extends Control
## Full-arena cut-in for a Legendary troop's Skill 2 (Update 035): the arena dims, a wide
## slanted band sweeps in with the troop's art and the skill name, then clears for the release.

const BAND_HEIGHT := 170.0
const SLANT := 90.0
## Fraction of the cast the cut-in holds before it clears for the release.
const HOLD := 0.45

var _tint := Palette.GOLD
var _from_left := true
var _t := 0.0
var _art: Control


## Legendary troops' Skill 2 is their signature.
static func is_signature(unit: BattleUnit, skill: SkillData) -> bool:
	return unit.troop.rarity == &"legendary" and skill != null and skill == unit.troop.skill_2


func play(troop: TroopData, skill_name: String, from_left: bool, duration: float) -> void:
	_tint = Palette.element(troop.element)
	_from_left = from_left
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build(troop, skill_name)
	_advance(0.0)
	var tween := create_tween()
	tween.tween_method(_advance, 0.0, 1.0, duration * HOLD)
	tween.tween_callback(queue_free)


## 0..1 over the cut-in's life: 0-0.2 sweep in, then hold, 0.75-1 clear.
func _advance(value: float) -> void:
	_t = value
	var enter := ease(clampf(value / 0.2, 0.0, 1.0), 0.25)
	var leave := smoothstep(0.75, 1.0, value)
	var side := -1.0 if _from_left else 1.0
	for child in get_children():
		child.modulate.a = enter * (1.0 - leave)
	if _art:
		_art.position.x = _art_rest_x() + side * (1.0 - enter) * 260.0 - side * value * 24.0
	queue_redraw()


func _band_center() -> float:
	return size.y * 0.5


func _art_rest_x() -> float:
	return size.x * 0.18 - 110.0 if _from_left else size.x * 0.82 - 110.0


func _build(troop: TroopData, skill_name: String) -> void:
	var frame := PanelContainer.new()
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = _tint.darkened(0.7)
	style.border_color = _tint.lightened(0.45)
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(3)
	style.shadow_color = Color(_tint, 0.5)
	style.shadow_size = 18
	frame.add_theme_stylebox_override("panel", style)
	var art := Screen.portrait(troop)
	art.custom_minimum_size = Vector2(214, 214)
	frame.add_child(art)
	frame.size = Vector2(220, 220)
	frame.position = Vector2(_art_rest_x(), _band_center() - 110.0)
	add_child(frame)
	_art = frame

	var col := VBoxContainer.new()
	col.mouse_filter = MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -4)
	col.size = Vector2(size.x * 0.56, BAND_HEIGHT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.position = Vector2(
		size.x * (0.34 if _from_left else 0.1), _band_center() - BAND_HEIGHT * 0.5
	)
	add_child(col)
	var align := HORIZONTAL_ALIGNMENT_LEFT if _from_left else HORIZONTAL_ALIGNMENT_RIGHT
	var tag := Label.new()
	tag.text = "SIGNATURE  ·  %s" % troop.display_name.to_upper()
	var tag_font := FontVariation.new()
	tag_font.base_font = Palette.HEAVY_FONT
	tag_font.spacing_glyph = 3
	tag.label_settings = Palette.text_settings(15, _tint.lightened(0.55), tag_font)
	tag.horizontal_alignment = align
	col.add_child(tag)
	var title := Label.new()
	title.text = skill_name.to_upper()
	var settings := Palette.title_settings(54, Palette.TEXT)
	settings.outline_size = 8
	settings.outline_color = Color(0.03, 0.02, 0.08, 0.95)
	title.label_settings = settings
	title.horizontal_alignment = align
	col.add_child(title)


func _draw() -> void:
	var enter := ease(clampf(_t / 0.2, 0.0, 1.0), 0.25)
	var leave := smoothstep(0.75, 1.0, _t)
	var a := enter * (1.0 - leave)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.0, 0.04, 0.55 * a))
	var cy := _band_center()
	var half := BAND_HEIGHT * 0.5 * (0.3 + 0.7 * enter)
	var tilt := SLANT if _from_left else -SLANT
	var band := PackedVector2Array(
		[
			Vector2(-40.0, cy - half + tilt * 0.5),
			Vector2(size.x + 40.0, cy - half - tilt * 0.5),
			Vector2(size.x + 40.0, cy + half - tilt * 0.5),
			Vector2(-40.0, cy + half + tilt * 0.5),
		]
	)
	draw_colored_polygon(band, Color(_tint.darkened(0.72), 0.94 * a))
	draw_line(band[0], band[1], Color(_tint.lightened(0.5), a), 4.0, true)
	draw_line(band[3], band[2], Color(_tint.lightened(0.5), a), 4.0, true)
	# Speed lines streak along the band away from the caster.
	var dir := 1.0 if _from_left else -1.0
	for i in 14:
		var f := (i + 0.5) / 14.0
		var t := fposmod(_t * (1.6 + (i % 4) * 0.4) + i * 0.37, 1.0)
		var x := lerpf(-200.0, size.x + 200.0, t if dir > 0.0 else 1.0 - t)
		var y := lerpf(cy - half, cy + half, f) - tilt * (x / size.x - 0.5)
		var length := 90.0 + (i % 3) * 70.0
		draw_line(
			Vector2(x, y),
			Vector2(x - dir * length, y + tilt * length / size.x),
			Color(_tint.lightened(0.7), 0.5 * a * sin(t * PI)),
			2.0 if i % 2 else 1.2,
			true
		)
	# A white flash as the band lands.
	var flash := 1.0 - clampf(_t / 0.25, 0.0, 1.0)
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.22 * flash * enter))
