class_name DomainFx
extends RefCounted
## Manages battlefield domain presentation: arena shader tint shift, geometric floor ward,
## dramatic cast/clash banner, and the live Domain HUD chip (stacking cleanly with Stage Omens).

var banner: PanelContainer
var _host: Control
var _backdrop: ColorRect
var _floor_ward: Control
var _base_top := Color("121429")
var _base_glow := Color("4a3a8c")
var _base_floor := Color("171424")
var _tint_tween: Tween
var _active_domain: DomainData
var _active_side := -1
var _rounds_left := 0
var _ward_alpha := 0.0
var _ward_color := Palette.DOMAIN


static func passive_domain(sim: BattleSim, skill_id: StringName) -> DomainData:
	for dom: DomainData in sim.domains.values():
		if (
			(dom.ally_passive and skill_id == dom.ally_passive.id)
			or (dom.enemy_passive and skill_id == dom.enemy_passive.id)
		):
			return dom
	return null


func setup(host: Control, backdrop: ColorRect, insert_before: Node) -> void:
	_host = host
	_backdrop = backdrop
	capture_arena_base()
	banner = PanelContainer.new()
	banner.name = "DomainBanner"
	banner.mouse_filter = Control.MOUSE_FILTER_PASS
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.position.y = 148
	var lbl := Screen.label("", 14, Palette.TEXT)
	lbl.name = "DomainText"
	banner.add_child(lbl)
	banner.hide()
	_host.add_child(banner)
	_host.move_child(banner, insert_before.get_index())


func capture_arena_base() -> void:
	if not is_instance_valid(_backdrop):
		return
	var mat := _backdrop.material as ShaderMaterial
	if not mat:
		return
	_base_top = _read_color(mat, &"top_color", _base_top)
	_base_glow = _read_color(mat, &"glow_color", _base_glow)
	_base_floor = _read_color(mat, &"floor_color", _base_floor)


func _read_color(mat: ShaderMaterial, param: StringName, fallback: Color) -> Color:
	var val: Variant = mat.get_shader_parameter(param)
	return val as Color if val is Color else fallback


func attach_floor(arena: Control, floor_node: Control) -> void:
	_floor_ward = Control.new()
	_floor_ward.name = "DomainFloorWard"
	_floor_ward.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_floor_ward.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_ward.draw.connect(_draw_ward)
	arena.add_child(_floor_ward)
	arena.move_child(_floor_ward, floor_node.get_index() + 1)


func reset(has_omen: bool) -> void:
	_active_domain = null
	_active_side = -1
	_rounds_left = 0
	_ward_alpha = 0.0
	if banner:
		banner.position.y = 148 if has_omen else 114
		banner.hide()
	_apply_colors(_base_top, _base_glow, _base_floor, false)
	if is_instance_valid(_floor_ward):
		_floor_ward.queue_redraw()


func on_round_start() -> void:
	if not _active_domain:
		return
	_refresh_banner()


func on_deployed(
	domain: DomainData, unit: BattleUnit, rounds: int, clashed: bool, fx_overlay: Control
) -> float:
	_active_domain = domain
	_active_side = unit.side
	_rounds_left = rounds
	_ward_color = domain.color
	_refresh_banner()
	var reduce := GameState.save.reduce_effects
	var target_glow := _base_glow.lerp(domain.color, 0.72)
	var target_floor := _base_floor.lerp(domain.color.darkened(0.62), 0.55)
	var target_top := _base_top.lerp(domain.color.darkened(0.75), 0.45)
	_apply_colors(target_top, target_glow, target_floor, not reduce)
	_animate_ward(0.85 if not reduce else 0.45, not reduce)
	if reduce or not is_instance_valid(fx_overlay):
		return 0.15
	_spawn_cut_in(fx_overlay, domain, unit, clashed)
	return 0.55


func on_expired() -> void:
	_active_domain = null
	_active_side = -1
	_rounds_left = 0
	if banner:
		banner.hide()
	var animate := not GameState.save.reduce_effects
	_apply_colors(_base_top, _base_glow, _base_floor, animate)
	_animate_ward(0.0, animate)


func tick_display_round() -> void:
	if _active_domain and _rounds_left > 1:
		_rounds_left -= 1
		_refresh_banner()


func _refresh_banner() -> void:
	if not is_instance_valid(banner) or not _active_domain:
		return
	var accent := _active_domain.color
	var style := Palette.panel_style(Color(Palette.PANEL, 0.90), accent, 10)
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	style.content_margin_left = 12
	style.content_margin_right = 12
	banner.add_theme_stylebox_override("panel", style)
	var side_tag := "Ally" if _active_side == BattleSim.ATTACKER else "Enemy"
	var rules := SkillText.domain(_active_domain)
	var lbl: Label = banner.get_node("DomainText")
	lbl.text = (
		"Territory (%s) · %s (%dr) · %s"
		% [side_tag, _active_domain.display_name, _rounds_left, rules]
	)
	banner.tooltip_text = (
		"%s (%s, %d rounds)\n%s" % [_active_domain.display_name, side_tag, _rounds_left, rules]
	)
	banner.show()


func _apply_colors(top: Color, glow: Color, floor_col: Color, animate: bool) -> void:
	if not is_instance_valid(_backdrop):
		return
	var mat := _backdrop.material as ShaderMaterial
	if not mat:
		return
	if _tint_tween:
		_tint_tween.kill()
		_tint_tween = null
	if not animate or not _host.is_inside_tree():
		mat.set_shader_parameter("top_color", top)
		mat.set_shader_parameter("glow_color", glow)
		mat.set_shader_parameter("floor_color", floor_col)
		return
	var cur_top := _read_color(mat, &"top_color", _base_top)
	var cur_glow := _read_color(mat, &"glow_color", _base_glow)
	var cur_floor := _read_color(mat, &"floor_color", _base_floor)
	_tint_tween = _host.create_tween().set_parallel(true)
	_tint_tween.tween_method(
		func(t: float) -> void:
			mat.set_shader_parameter("top_color", cur_top.lerp(top, t))
			mat.set_shader_parameter("glow_color", cur_glow.lerp(glow, t))
			mat.set_shader_parameter("floor_color", cur_floor.lerp(floor_col, t)),
		0.0,
		1.0,
		0.45
	)


func _animate_ward(target_alpha: float, animate: bool) -> void:
	if not is_instance_valid(_floor_ward):
		return
	if not animate or not _host.is_inside_tree():
		_ward_alpha = target_alpha
		_floor_ward.queue_redraw()
		return
	var start_alpha := _ward_alpha
	var tw := _floor_ward.create_tween()
	tw.tween_method(
		func(a: float) -> void:
			_ward_alpha = a
			if is_instance_valid(_floor_ward):
				_floor_ward.queue_redraw(),
		start_alpha,
		target_alpha,
		0.4
	)


func _draw_ward() -> void:
	if _ward_alpha <= 0.01 or not is_instance_valid(_floor_ward):
		return
	var area := _host.size if _host.size.x > 0.0 else ArenaLayout.BASE_SIZE
	var center := Vector2(area.x * 0.5, area.y * 0.62)
	_floor_ward.draw_set_transform(center, 0.0, Vector2(1.0, 0.28))
	var outer := 360.0
	var inner := 230.0
	_floor_ward.draw_arc(
		Vector2.ZERO, outer, 0.0, TAU, 64, Color(_ward_color, 0.38 * _ward_alpha), 3.0, true
	)
	_floor_ward.draw_arc(
		Vector2.ZERO,
		inner,
		0.0,
		TAU,
		48,
		Color(_ward_color.lightened(0.35), 0.30 * _ward_alpha),
		2.0,
		true
	)
	var pts := PackedVector2Array()
	for i in 7:
		var ang := i * TAU / 6.0
		pts.append(Vector2(cos(ang), sin(ang)) * outer)
	_floor_ward.draw_polyline(pts, Color(_ward_color, 0.28 * _ward_alpha), 2.0, true)
	for i in 6:
		var ang := i * TAU / 6.0
		_floor_ward.draw_line(
			Vector2(cos(ang), sin(ang)) * inner,
			Vector2(cos(ang), sin(ang)) * outer,
			Color(_ward_color.lightened(0.4), 0.35 * _ward_alpha),
			1.8,
			true
		)
	_floor_ward.draw_set_transform(Vector2.ZERO)


func _spawn_cut_in(
	fx_overlay: Control, domain: DomainData, unit: BattleUnit, clashed: bool
) -> void:
	var band := PanelContainer.new()
	band.name = "DomainCutIn"
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var w := 620.0
	var h := 96.0
	band.offset_left = -w * 0.5
	band.offset_right = w * 0.5
	band.offset_top = -h * 0.5 - 40.0
	band.offset_bottom = h * 0.5 - 40.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.12, 0.92)
	style.border_color = domain.color.lightened(0.25)
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_width_left = 0
	style.border_width_right = 0
	style.set_content_margin_all(12)
	band.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	band.add_child(box)
	var kicker := Label.new()
	kicker.text = (
		("TERRITORY CLASH  ·  %s" if clashed else "TERRITORY CLAIMED  ·  %s")
		% unit.troop.display_name.to_upper()
	)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.label_settings = Palette.text_settings(
		13, domain.color.lightened(0.35), Palette.HEAVY_FONT
	)
	box.add_child(kicker)
	var title := Label.new()
	title.text = domain.display_name.to_upper()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.label_settings = Palette.title_settings(30, Palette.TEXT)
	box.add_child(title)
	fx_overlay.add_child(band)
	band.pivot_offset = Vector2(w * 0.5, h * 0.5)
	band.scale = Vector2(1.18, 0.72)
	band.modulate.a = 0.0
	var tw := band.create_tween().set_parallel(true)
	tw.tween_property(band, "modulate:a", 1.0, 0.14)
	tw.tween_property(band, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(
		Tween.EASE_OUT
	)
	tw.chain().tween_interval(0.38)
	tw.chain().tween_property(band, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(band.queue_free)
