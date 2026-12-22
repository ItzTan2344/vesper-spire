class_name StatusSeal
extends Control
## A status effect's emblem, shared by battle cards, the unit inspector and the Index.
## The silhouette carries the meaning without color: buffs point up, debuffs point down,
## Burn and Stun sit in a round seal.

## Status -> GameIcon kind.
const ICONS := {
	EffectData.Status.BURN: &"fire",
	EffectData.Status.STUN: &"stun",
	EffectData.Status.ATK_UP: &"atk",
	EffectData.Status.ATK_DOWN: &"atk",
	EffectData.Status.DEF_UP: &"def",
	EffectData.Status.DEF_DOWN: &"def",
	EffectData.Status.SPD_UP: &"spd",
	EffectData.Status.SPD_DOWN: &"spd",
}
const AILMENT_TINTS := {
	EffectData.Status.BURN: Color("ff8a3d"), EffectData.Status.STUN: Color("ffe27a")
}
const ICON_COLOR := Color("fff6e0")
## Buff outline in a unit square, pointing up. Debuffs flip it.
const CREST: Array[Vector2] = [
	Vector2(0.5, 0.0),
	Vector2(0.93, 0.3),
	Vector2(0.93, 0.84),
	Vector2(0.8, 0.97),
	Vector2(0.2, 0.97),
	Vector2(0.07, 0.84),
	Vector2(0.07, 0.3),
]

var status := 0


static func make(p_status: int, px: float) -> StatusSeal:
	var seal := StatusSeal.new()
	seal.status = p_status
	seal.custom_minimum_size = Vector2(px, px)
	seal.size = seal.custom_minimum_size
	seal.pivot_offset = seal.size / 2
	seal.mouse_filter = MOUSE_FILTER_IGNORE
	var direction := EffectData.status_sign(p_status)
	var icon := GameIcon.make(
		ICONS.get(p_status, &"star"), px * 0.58, ICON_COLOR if direction else tint(p_status)
	)
	icon.size = icon.custom_minimum_size
	# The glyph sits in the wide part of the crest, away from its point.
	icon.position = (seal.size - icon.size) / 2 + Vector2(0, direction * px * 0.09)
	seal.add_child(icon)
	return seal


static func tint(p_status: int) -> Color:
	if AILMENT_TINTS.has(p_status):
		return AILMENT_TINTS[p_status]
	return Palette.GOOD if EffectData.status_sign(p_status) > 0 else Palette.BAD


func _draw() -> void:
	var color := tint(status)
	var direction := EffectData.status_sign(status)
	var outline := PackedVector2Array()
	if direction == 0:
		for i in 24:
			outline.append(Vector2(0.5, 0.5) + Vector2.from_angle(TAU * i / 24.0) * 0.48)
	else:
		for point in CREST:
			outline.append(point if direction > 0 else Vector2(point.x, 1.0 - point.y))
	var center := size / 2
	var top := color.darkened(0.3 if direction else 0.62)
	var bottom := color.darkened(0.75 if direction else 0.85)
	var backing := PackedVector2Array()
	var colors := PackedColorArray()
	for i in outline.size():
		colors.append(top.lerp(bottom, outline[i].y))
		outline[i] *= size
		backing.append(center + (outline[i] - center) * (1.0 + 3.0 / size.x))
	# Dark backing keeps the seal legible on bright card art.
	draw_colored_polygon(backing, Color(Palette.INK, 0.9))
	draw_polygon(outline, colors)
	outline.append(outline[0])
	draw_polyline(outline, color.lightened(0.3), maxf(1.5, size.x * 0.06), true)
