class_name BoonCard
extends Button
## A tall, rarity-framed card for one Ascent boon: a ribbon with the rarity, a medallion with the
## boon's main stat icon, its name and what it does. Pressing it picks the boon.

## Distinct icon per Ascent boon ID. Display only; unknown boons fall back to TYPE_ICONS.
const BOON_ICONS := {
	&"duelist": &"swords",
	&"keen_eye": &"eye",
	&"heavy_blows": &"impact",
	&"ember_heart": &"fire",
	&"warlords_banner": &"banner",
	&"vital_bloom": &"hp",
	&"vampiric_pact": &"fang",
	&"gale_step": &"spd",
	&"mirage_veil": &"veil",
	&"stone_skin": &"def",
	&"ironwill": &"ward",
	&"hexbreaker": &"hex",
}
## Fallback icon for a boon's first bonus type. Display only.
const TYPE_ICONS := {
	FamilyBonus.Type.ATK_PCT: &"atk",
	FamilyBonus.Type.LIFESTEAL: &"fang",
	FamilyBonus.Type.SPD_FLAT: &"spd",
	FamilyBonus.Type.DODGE: &"veil",
	FamilyBonus.Type.COOLDOWN_REDUCTION: &"cog",
	FamilyBonus.Type.DEF_PCT: &"def",
	FamilyBonus.Type.HP_PCT: &"hp",
	FamilyBonus.Type.CRIT_RATE: &"eye",
	FamilyBonus.Type.CRIT_DMG: &"impact",
	FamilyBonus.Type.EFFECTIVENESS: &"hex",
	FamilyBonus.Type.RESISTANCE: &"ward",
}

var boon: BoonData


static func icon_for(data: BoonData) -> StringName:
	if BOON_ICONS.has(data.id):
		return BOON_ICONS[data.id]
	if data.bonuses.is_empty():
		return &"up"
	return TYPE_ICONS.get(data.bonuses[0].type, &"up")


static func make(data: BoonData, on_pressed: Callable) -> BoonCard:
	var card := BoonCard.new()
	card.boon = data
	card.name = "Boon_%s" % data.id
	card.custom_minimum_size = Vector2(232, 268)
	card.tooltip_text = "%s (%s): %s" % [data.display_name, data.rarity, data.description]
	card.pressed.connect(on_pressed)
	card._build()
	return card


func _build() -> void:
	var tone := Palette.rarity(boon.rarity)
	var epic := boon.rarity == &"epic"
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var fill := Palette.PANEL.lerp(tone, 0.08)
		if state == "hover" or state == "focus":
			fill = Palette.PANEL_HI.lerp(tone, 0.18)
		var style := Palette.panel_style(fill, tone, 14)
		style.set_border_width_all(3 if state == "hover" or state == "focus" else 2)
		style.shadow_color = Color(tone, 0.45 if epic or state == "hover" else 0.18)
		style.shadow_size = 16 if epic else 8
		add_theme_stylebox_override(state, style)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.offset_left = 14
	box.offset_right = -14
	box.offset_top = 12
	box.offset_bottom = -14
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(box)

	var ribbon := Screen.label(String(boon.rarity).to_upper(), 13, Palette.INK)
	ribbon.name = "Ribbon"
	ribbon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ribbon_panel := PanelContainer.new()
	var ribbon_style := Palette.panel_style(tone, tone, 6)
	ribbon_style.content_margin_top = 2
	ribbon_style.content_margin_bottom = 2
	ribbon_panel.add_theme_stylebox_override("panel", ribbon_style)
	ribbon_panel.size_flags_horizontal = SIZE_SHRINK_CENTER
	ribbon_panel.custom_minimum_size.x = 90
	ribbon_panel.add_child(ribbon)
	box.add_child(ribbon_panel)

	var icon_kind := icon_for(boon)
	var icon_accent: Color = GameIcon.DEFAULT_COLORS.get(
		icon_kind, Palette.ELEMENTS.get(icon_kind, tone)
	)
	var medallion := _Medallion.new()
	medallion.tone = tone
	medallion.accent = icon_accent
	medallion.custom_minimum_size = Vector2(0, 104)
	var icon := GameIcon.make(icon_kind, 52, tone.lerp(icon_accent, 0.55).lightened(0.18))
	icon.name = "BoonIcon"
	medallion.add_child(icon)
	box.add_child(medallion)

	var title := Screen.heading(boon.display_name, 22, tone.lightened(0.15))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(title)
	var text := Screen.label(boon.description, 16, Palette.TEXT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(text)
	for node in box.find_children("*", "Control", true, false):
		(node as Control).mouse_filter = MOUSE_FILTER_IGNORE


## A round, rayed badge behind the boon icon.
class _Medallion:
	extends CenterContainer
	var tone := Palette.GOLD
	var accent := Palette.GOLD

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.y * 0.5, 52.0) - 2
		for i in 12:
			var angle := TAU * i / 12.0
			var tip := center + Vector2.from_angle(angle) * (radius + 6)
			var side := Vector2.from_angle(angle + PI * 0.5) * 5
			var base := center + Vector2.from_angle(angle) * (radius - 6)
			draw_colored_polygon(
				PackedVector2Array([base + side, tip, base - side]), Color(tone, 0.35)
			)
		draw_circle(center, radius, Palette.INK)
		draw_circle(center, radius - 6, Palette.PANEL.lerp(accent, 0.22))
		draw_arc(center, radius, 0, TAU, 40, tone, 2.5, true)
		draw_arc(center, radius - 6, 0, TAU, 40, Color(accent, 0.55), 1.2, true)
