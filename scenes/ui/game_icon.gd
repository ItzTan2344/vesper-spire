class_name GameIcon
extends Control
## Vector icons drawn in code, so the game ships no icon art: elements, family sigils,
## currencies and stats. Shapes are built in a unit square and scaled to fit.

const KINDS: Array[StringName] = [
	&"fire",
	&"nature",
	&"water",
	&"light",
	&"dark",
	&"hollowborn",
	&"veil_clan",
	&"crown_academy",
	&"iron_oath",
	&"ash_choir",
	&"gale_riders",
	&"tide_syndicate",
	&"verdant_pact",
	&"astral_conclave",
	&"prism_wardens",
	&"anima",
	&"crystals",
	&"rarity_gem",
	&"gold",
	&"xp_potions",
	&"universal_shards",
	&"star",
	&"lock",
	&"check",
	&"hp",
	&"atk",
	&"def",
	&"spd",
	&"home",
	&"skull",
	&"up",
	&"down",
	&"cog",
	&"chest",
	&"tower",
	&"swords",
	&"scroll",
	&"book",
	&"hourglass",
	&"eye",
	&"impact",
	&"banner",
	&"fang",
	&"veil",
	&"ward",
	&"hex",
	&"stun",
]
## Star slots in a row. Stars past this start a new tier that recolors slots from the left.
const STAR_SLOTS := 6
const DEFAULT_COLORS := {
	&"crystals": Color("7fd8ff"),
	&"gold": Color("f2c14e"),
	&"xp_potions": Color("c77dff"),
	&"universal_shards": Color("9ef0c4"),
	&"star": Color("ffd75e"),
	&"hp": Color("ff6b7a"),
	&"atk": Color("ff9a5c"),
	&"def": Color("7fb2ff"),
	&"spd": Color("8ff0a4"),
	&"chest": Color("d9a441"),
	&"tower": Color("a98bf0"),
	&"swords": Color("ff9a5c"),
	&"scroll": Color("e9d8a6"),
	&"book": Color("7fb2ff"),
	&"hourglass": Color("c9b37e"),
	&"eye": Color("7fd8ff"),
	&"impact": Color("ff9a5c"),
	&"banner": Color("f2c14e"),
	&"fang": Color("ff6b7a"),
	&"veil": Color("b8a8ff"),
	&"ward": Color("8fd3ff"),
	&"hex": Color("c77dff"),
	&"stun": Color("ffe27a"),
}

@export var kind: StringName = &"star":
	set(value):
		kind = value
		queue_redraw()
## Transparent = the kind's default color.
@export var color := Color.TRANSPARENT:
	set(value):
		color = value
		queue_redraw()
## Stars only: when set, the star fades from `color` at the top to this at the bottom.
@export var color_2 := Color.TRANSPARENT:
	set(value):
		color_2 = value
		queue_redraw()


static func make(p_kind: StringName, px := 20.0, p_color := Color.TRANSPARENT) -> GameIcon:
	var icon := GameIcon.new()
	icon.kind = p_kind
	icon.color = p_color
	icon.custom_minimum_size = Vector2(px, px)
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	return icon


## The tier slot `slot` (0-based) shows for a troop with `stars` stars. 0 = empty.
static func star_tier(stars: int, slot: int) -> int:
	return 0 if slot >= stars else floori(float(stars - 1 - slot) / STAR_SLOTS) + 1


## Adds a star row to `parent`: at most STAR_SLOTS stars, colored by tier.
static func add_stars(parent: Control, stars: int, max_stars: int, px: float) -> void:
	for i in mini(max_stars, STAR_SLOTS):
		var tier := star_tier(stars, i)
		if tier == 0:
			parent.add_child(make(&"star", px, Color(1, 1, 1, 0.15)))
			continue
		var colors: Array = Palette.STAR_TIERS[mini(tier, Palette.STAR_TIERS.size()) - 1]
		var star := make(&"star", px, colors[0])
		star.color_2 = colors[1]
		parent.add_child(star)


func resolved_color() -> Color:
	if color.a > 0.0:
		return color
	if Palette.ELEMENTS.has(kind):
		return Palette.ELEMENTS[kind]
	if Palette.FAMILIES.has(kind):
		return Palette.FAMILIES[kind]
	return DEFAULT_COLORS.get(kind, Palette.TEXT)


func _draw() -> void:
	var side := minf(size.x, size.y)
	var offset := (size - Vector2(side, side)) / 2
	draw_set_transform(offset, 0.0, Vector2(side, side))
	var c := resolved_color()
	var lighter := c.lightened(0.45)
	var darker := c.darkened(0.45)
	match kind:
		&"fire":
			_poly(_flame(), c)
			var inner := _flame()
			for i in inner.size():
				inner[i] = (inner[i] - _v(0.5, 0.95)) * 0.55 + _v(0.5, 0.95)
			_poly(inner, lighter)
		&"water":
			_poly(_drop(), c)
			draw_circle(_v(0.4, 0.62), 0.07, lighter.lerp(Color.WHITE, 0.4))
		&"nature":
			_poly(_leaf(), c)
			draw_line(_v(0.2, 0.8), _v(0.72, 0.28), darker, 0.05, true)
		&"light":
			for i in 8:
				var a := TAU * i / 8.0
				var dir := Vector2.from_angle(a)
				var side_dir := dir.orthogonal() * 0.07
				_poly(
					[
						_v(0.5, 0.5) + dir * 0.3 + side_dir,
						_v(0.5, 0.5) + dir * 0.48,
						_v(0.5, 0.5) + dir * 0.3 - side_dir
					],
					c
				)
			draw_circle(_v(0.5, 0.5), 0.24, c)
			draw_circle(_v(0.5, 0.5), 0.15, lighter)
		&"dark":
			for shape in Geometry2D.clip_polygons(
				_circle(_v(0.48, 0.52), 0.38), _circle(_v(0.66, 0.38), 0.32)
			):
				_poly(shape, c)
			_star_shape(_v(0.74, 0.7), 0.1, 0.04, lighter)
		&"hollowborn":
			var skull := (
				Geometry2D
				. merge_polygons(_circle(_v(0.5, 0.42), 0.34), _rect(0.3, 0.55, 0.4, 0.3))[0]
			)
			for hole in [
				_circle(_v(0.37, 0.44), 0.09),
				_circle(_v(0.63, 0.44), 0.09),
				PackedVector2Array([_v(0.5, 0.56), _v(0.45, 0.66), _v(0.55, 0.66)])
			]:
				var cut := Geometry2D.clip_polygons(skull, hole)
				if cut:
					skull = cut[0]
			_poly(skull, c)
			for x in [0.4, 0.5, 0.6]:
				draw_line(_v(x, 0.74), _v(x, 0.85), darker, 0.035)
		&"veil_clan":
			var points := PackedVector2Array()
			for i in 8:
				var a := TAU * i / 8.0 + PI / 8.0
				points.append(_v(0.5, 0.5) + Vector2.from_angle(a) * (0.48 if i % 2 == 0 else 0.15))
			for shape in Geometry2D.clip_polygons(points, _circle(_v(0.5, 0.5), 0.07)):
				_poly(shape, c)
		&"crown_academy":
			_poly(
				[
					_v(0.12, 0.78),
					_v(0.12, 0.36),
					_v(0.32, 0.56),
					_v(0.5, 0.22),
					_v(0.68, 0.56),
					_v(0.88, 0.36),
					_v(0.88, 0.78)
				],
				c
			)
			_poly(_rect(0.12, 0.72, 0.76, 0.1), darker.lightened(0.2))
			for p in [_v(0.12, 0.32), _v(0.5, 0.17), _v(0.88, 0.32)]:
				draw_circle(p, 0.06, lighter)
		&"iron_oath":
			_poly(
				[
					_v(0.2, 0.1),
					_v(0.8, 0.1),
					_v(0.8, 0.56),
					_v(0.5, 0.92),
					_v(0.2, 0.56),
				],
				c
			)
			_poly(
				[
					_v(0.29, 0.19),
					_v(0.71, 0.19),
					_v(0.71, 0.53),
					_v(0.5, 0.8),
					_v(0.29, 0.53),
				],
				darker
			)
			draw_line(_v(0.26, 0.36), _v(0.74, 0.36), lighter, 0.08)
			draw_line(_v(0.5, 0.2), _v(0.5, 0.68), lighter, 0.07)
			draw_polyline(
				PackedVector2Array([_v(0.34, 0.52), _v(0.5, 0.68), _v(0.66, 0.52)]),
				lighter,
				0.075,
				true
			)
		&"ash_choir":
			draw_circle(_v(0.5, 0.19), 0.07, darker)
			draw_circle(_v(0.5, 0.19), 0.035, lighter)
			_poly(
				[
					_v(0.36, 0.25),
					_v(0.64, 0.25),
					_v(0.72, 0.58),
					_v(0.84, 0.74),
					_v(0.16, 0.74),
					_v(0.28, 0.58),
				],
				c
			)
			_poly(_rect(0.16, 0.66, 0.68, 0.08), darker)
			draw_circle(_v(0.5, 0.81), 0.07, darker)
			_poly([_v(0.5, 0.33), _v(0.6, 0.47), _v(0.5, 0.61), _v(0.4, 0.47)], lighter)
		&"gale_riders":
			_poly(
				[
					_v(0.12, 0.42),
					_v(0.52, 0.14),
					_v(0.88, 0.22),
					_v(0.54, 0.36),
					_v(0.34, 0.5),
				],
				c
			)
			_poly(
				[
					_v(0.18, 0.68),
					_v(0.54, 0.44),
					_v(0.86, 0.5),
					_v(0.54, 0.64),
					_v(0.34, 0.78),
				],
				lighter
			)
			draw_polyline(
				PackedVector2Array([_v(0.14, 0.86), _v(0.48, 0.74), _v(0.76, 0.78)]),
				darker.lightened(0.25),
				0.06,
				true
			)
		&"tide_syndicate":
			draw_line(_v(0.5, 0.14), _v(0.5, 0.88), c, 0.08)
			_poly([_v(0.5, 0.06), _v(0.6, 0.24), _v(0.4, 0.24)], lighter)
			_poly([_v(0.2, 0.22), _v(0.32, 0.34), _v(0.24, 0.4)], c)
			_poly([_v(0.8, 0.22), _v(0.76, 0.4), _v(0.68, 0.34)], c)
			draw_polyline(
				PackedVector2Array(
					[_v(0.24, 0.32), _v(0.26, 0.48), _v(0.5, 0.52), _v(0.74, 0.48), _v(0.76, 0.32)]
				),
				c,
				0.07,
				true
			)
			draw_polyline(
				PackedVector2Array([_v(0.24, 0.72), _v(0.5, 0.9), _v(0.76, 0.72)]),
				lighter,
				0.08,
				true
			)
			draw_circle(_v(0.5, 0.66), 0.07, darker)
		&"verdant_pact":
			draw_polyline(
				PackedVector2Array(
					[_v(0.46, 0.84), _v(0.22, 0.62), _v(0.18, 0.28), _v(0.28, 0.12)]
				),
				c,
				0.075,
				true
			)
			draw_line(_v(0.2, 0.46), _v(0.36, 0.34), c, 0.06, true)
			draw_polyline(
				PackedVector2Array(
					[_v(0.54, 0.84), _v(0.78, 0.62), _v(0.82, 0.28), _v(0.72, 0.12)]
				),
				c,
				0.075,
				true
			)
			draw_line(_v(0.8, 0.46), _v(0.64, 0.34), c, 0.06, true)
			_poly([_v(0.5, 0.22), _v(0.66, 0.44), _v(0.5, 0.7), _v(0.34, 0.44)], lighter)
			draw_line(_v(0.5, 0.28), _v(0.5, 0.66), darker, 0.045, true)
		&"astral_conclave":
			draw_arc(_v(0.5, 0.5), 0.38, 0.0, TAU, 40, darker, 0.05, true)
			_star_shape(_v(0.5, 0.5), 0.3, 0.12, c)
			draw_circle(_v(0.5, 0.5), 0.06, lighter)
			draw_circle(_v(0.84, 0.3), 0.06, lighter)
		&"prism_wardens":
			draw_arc(_v(0.5, 0.5), 0.4, -0.5, 0.5, 16, darker, 0.06, true)
			draw_arc(_v(0.5, 0.5), 0.4, PI - 0.5, PI + 0.5, 16, darker, 0.06, true)
			_poly([_v(0.5, 0.1), _v(0.76, 0.5), _v(0.5, 0.9), _v(0.24, 0.5)], c)
			_poly([_v(0.5, 0.1), _v(0.76, 0.5), _v(0.5, 0.46), _v(0.24, 0.5)], lighter)
			draw_line(_v(0.5, 0.14), _v(0.5, 0.86), darker, 0.045, true)
			draw_circle(_v(0.5, 0.5), 0.06, lighter)
		&"anima":  # a paw print
			_poly([_v(0.5, 0.46), _v(0.76, 0.72), _v(0.66, 0.9), _v(0.34, 0.9), _v(0.24, 0.72)], c)
			draw_circle(_v(0.5, 0.62), 0.15, c)
			for toe: Vector2 in [_v(0.18, 0.46), _v(0.38, 0.24), _v(0.62, 0.24), _v(0.82, 0.46)]:
				draw_circle(toe, 0.1, lighter)
		&"crystals", &"rarity_gem":
			var gem := [_v(0.5, 0.06), _v(0.85, 0.36), _v(0.5, 0.94), _v(0.15, 0.36)]
			if kind == &"rarity_gem":
				draw_polyline(PackedVector2Array(gem + [gem[0]]), Palette.INK, 0.15, true)
			_poly(gem, c)
			_poly([_v(0.5, 0.06), _v(0.85, 0.36), _v(0.5, 0.42), _v(0.15, 0.36)], lighter)
			_poly([_v(0.5, 0.42), _v(0.85, 0.36), _v(0.5, 0.94)], darker.lightened(0.15))
		&"gold":
			draw_circle(_v(0.5, 0.5), 0.42, c.darkened(0.25))
			draw_circle(_v(0.5, 0.47), 0.4, c)
			draw_circle(_v(0.5, 0.47), 0.28, c.darkened(0.15))
			_star_shape(_v(0.5, 0.47), 0.17, 0.07, lighter)
		&"xp_potions":
			_poly(_rect(0.4, 0.12, 0.2, 0.28), c.darkened(0.2))
			draw_circle(_v(0.5, 0.64), 0.3, c)
			draw_circle(_v(0.5, 0.64), 0.2, lighter)
			_poly(_rect(0.36, 0.06, 0.28, 0.1), Color("c9a27a"))
		&"universal_shards":
			_poly([_v(0.36, 0.08), _v(0.6, 0.42), _v(0.42, 0.92), _v(0.2, 0.5)], c)
			_poly([_v(0.68, 0.22), _v(0.86, 0.5), _v(0.68, 0.86), _v(0.54, 0.56)], c.darkened(0.2))
			_poly([_v(0.36, 0.08), _v(0.6, 0.42), _v(0.4, 0.46)], lighter)
		&"stun":
			# A dizzy spiral with a spark at its tail.
			var spiral := PackedVector2Array()
			for i in 34:
				spiral.append(_v(0.46, 0.54) + Vector2.from_angle(i * 0.36) * (0.03 + i * 0.0115))
			draw_polyline(spiral, c, 0.1, true)
			_star_shape(_v(0.8, 0.2), 0.2, 0.07, lighter)
		&"star":
			_star_shape(_v(0.5, 0.53), 0.48, 0.2, c, color_2)
		&"lock":
			draw_arc(_v(0.5, 0.42), 0.2, PI, TAU, 16, c, 0.09, true)
			_poly(_rect(0.22, 0.44, 0.56, 0.44), c)
			draw_circle(_v(0.5, 0.62), 0.06, darker)
		&"check":
			draw_polyline(
				PackedVector2Array([_v(0.16, 0.52), _v(0.4, 0.76), _v(0.86, 0.26)]), c, 0.14, true
			)
		&"hp":
			var heart := (
				Geometry2D
				. merge_polygons(_circle(_v(0.33, 0.38), 0.21), _circle(_v(0.67, 0.38), 0.21))[0]
			)
			heart = (
				Geometry2D
				. merge_polygons(
					heart, PackedVector2Array([_v(0.14, 0.46), _v(0.86, 0.46), _v(0.5, 0.88)])
				)[0]
			)
			_poly(heart, c)
		&"atk":
			_poly([_v(0.78, 0.1), _v(0.9, 0.22), _v(0.42, 0.7), _v(0.3, 0.58)], c)
			_poly([_v(0.2, 0.56), _v(0.44, 0.8), _v(0.38, 0.86), _v(0.14, 0.62)], c.darkened(0.25))
			draw_line(_v(0.3, 0.7), _v(0.12, 0.88), c.darkened(0.25), 0.09)
		&"def":
			# A chestplate. The shield shape is reserved for a future Shield effect.
			_poly(
				[
					_v(0.1, 0.2),
					_v(0.3, 0.08),
					_v(0.38, 0.22),
					_v(0.5, 0.28),
					_v(0.62, 0.22),
					_v(0.7, 0.08),
					_v(0.9, 0.2),
					_v(0.86, 0.46),
					_v(0.74, 0.54),
					_v(0.72, 0.92),
					_v(0.28, 0.92),
					_v(0.26, 0.54),
					_v(0.14, 0.46)
				],
				c
			)
			_poly([_v(0.27, 0.3), _v(0.48, 0.4), _v(0.48, 0.62), _v(0.32, 0.56)], lighter)
			_poly([_v(0.73, 0.3), _v(0.52, 0.4), _v(0.52, 0.62), _v(0.68, 0.56)], lighter)
			draw_line(_v(0.32, 0.76), _v(0.68, 0.76), darker, 0.06)
		&"spd":
			_poly(
				[
					_v(0.6, 0.04),
					_v(0.2, 0.56),
					_v(0.46, 0.56),
					_v(0.38, 0.96),
					_v(0.82, 0.4),
					_v(0.54, 0.4)
				],
				c
			)
		&"home":
			_poly([_v(0.5, 0.1), _v(0.95, 0.52), _v(0.05, 0.52)], c)
			_poly([_v(0.18, 0.5), _v(0.82, 0.5), _v(0.82, 0.9), _v(0.18, 0.9)], c)
			_poly([_v(0.42, 0.62), _v(0.58, 0.62), _v(0.58, 0.9), _v(0.42, 0.9)], darker)
		&"cog":
			var teeth := PackedVector2Array()
			for i in 32:
				var r := 0.46 if (i >> 1) % 2 == 0 else 0.34
				teeth.append(_v(0.5, 0.5) + Vector2.from_angle(TAU * i / 32.0) * r)
			for shape in Geometry2D.clip_polygons(teeth, _circle(_v(0.5, 0.5), 0.15)):
				_poly(shape, c)
		&"up":
			_poly([_v(0.5, 0.15), _v(0.9, 0.8), _v(0.1, 0.8)], c)
		&"down":
			_poly([_v(0.1, 0.2), _v(0.9, 0.2), _v(0.5, 0.85)], c)
		&"skull":
			_poly(_circle(_v(0.5, 0.45), 0.36), c)
			draw_circle(_v(0.37, 0.46), 0.09, darker)
			draw_circle(_v(0.63, 0.46), 0.09, darker)
		&"chest", &"tower", &"swords", &"scroll", &"book", &"hourglass":
			_draw_place(c, lighter, darker)
		&"eye", &"impact", &"banner", &"fang", &"veil", &"ward", &"hex":
			_draw_boon(c, lighter, darker)
	draw_set_transform(Vector2.ZERO)


## Icons for places and goals (Hub tiles, missions).
func _draw_place(c: Color, lighter: Color, darker: Color) -> void:
	match kind:
		&"chest":
			_poly(_rect(0.1, 0.44, 0.8, 0.44), c)
			var lid := PackedVector2Array([_v(0.1, 0.44), _v(0.9, 0.44)])
			for i in 9:
				lid.append(_v(0.5, 0.44) + Vector2.from_angle(-PI * i / 8.0) * Vector2(0.4, 0.28))
			_poly(lid, lighter)
			_poly(_rect(0.22, 0.2, 0.08, 0.68), darker)
			_poly(_rect(0.7, 0.2, 0.08, 0.68), darker)
			_poly(_rect(0.42, 0.38, 0.16, 0.18), Palette.GOLD)
			draw_circle(_v(0.5, 0.48), 0.03, darker)
		&"tower":
			_poly([_v(0.3, 0.94), _v(0.7, 0.94), _v(0.62, 0.36), _v(0.38, 0.36)], c)
			_poly([_v(0.3, 0.38), _v(0.7, 0.38), _v(0.5, 0.04)], lighter)
			_poly(_rect(0.45, 0.5, 0.1, 0.16), darker)
			_poly(_rect(0.42, 0.76, 0.16, 0.18), darker)
		&"swords":
			for flip in [1.0, -1.0]:
				var a := _v(0.5 - 0.36 * flip, 0.12)
				var b := _v(0.5 + 0.3 * flip, 0.78)
				draw_line(a, b, lighter, 0.09)
				var guard := (b - a).normalized().orthogonal() * 0.13
				var hilt := a.lerp(b, 0.8)
				draw_line(hilt - guard, hilt + guard, c, 0.08)
				draw_line(hilt, b + (b - a).normalized() * 0.08, darker, 0.08)
		&"scroll":
			_poly(_rect(0.24, 0.2, 0.52, 0.6), lighter)
			_poly(_rect(0.16, 0.12, 0.68, 0.12), c)
			_poly(_rect(0.16, 0.76, 0.68, 0.12), c)
			for i in 3:
				_poly(_rect(0.32, 0.34 + i * 0.13, 0.36 - i * 0.08, 0.05), darker)
		&"book":
			_poly([_v(0.06, 0.2), _v(0.48, 0.28), _v(0.48, 0.88), _v(0.06, 0.8)], c)
			_poly([_v(0.94, 0.2), _v(0.52, 0.28), _v(0.52, 0.88), _v(0.94, 0.8)], lighter)
			for i in 3:
				var y := 0.42 + i * 0.12
				draw_line(_v(0.62, y), _v(0.84, y - 0.04), c, 0.04)
		&"hourglass":
			_poly(_rect(0.2, 0.06, 0.6, 0.1), c)
			_poly(_rect(0.2, 0.84, 0.6, 0.1), c)
			_poly([_v(0.28, 0.16), _v(0.72, 0.16), _v(0.5, 0.5)], lighter)
			_poly([_v(0.5, 0.5), _v(0.72, 0.84), _v(0.28, 0.84)], lighter)
			_poly([_v(0.38, 0.84), _v(0.62, 0.84), _v(0.5, 0.64)], darker)


## Icons for Ascent boons so each boon reads distinctly in offers and chips.
func _draw_boon(c: Color, lighter: Color, darker: Color) -> void:
	match kind:
		&"eye":
			var outer := PackedVector2Array()
			for i in 17:
				var t := i / 16.0
				outer.append(_v(0.08 + t * 0.84, 0.5 - sin(PI * t) * 0.28))
			for i in range(15, 0, -1):
				var t := i / 16.0
				outer.append(_v(0.08 + t * 0.84, 0.5 + sin(PI * t) * 0.28))
			_poly(outer, c)
			draw_circle(_v(0.5, 0.5), 0.19, darker)
			draw_circle(_v(0.5, 0.5), 0.12, lighter)
			draw_circle(_v(0.5, 0.5), 0.055, darker)
			draw_circle(_v(0.56, 0.44), 0.035, Color.WHITE)
		&"impact":
			var burst := PackedVector2Array()
			for i in 16:
				var a := -PI * 0.5 + TAU * i / 16.0
				var r := 0.47 if i % 2 == 0 else (0.2 if i % 4 == 1 else 0.28)
				burst.append(_v(0.5, 0.5) + Vector2.from_angle(a) * r)
			_poly(burst, c)
			_star_shape(_v(0.5, 0.5), 0.24, 0.1, lighter)
			draw_circle(_v(0.5, 0.5), 0.07, Color.WHITE)
		&"banner":
			draw_line(_v(0.24, 0.1), _v(0.24, 0.92), lighter, 0.08)
			draw_circle(_v(0.24, 0.1), 0.06, lighter)
			_poly(
				[
					_v(0.28, 0.16),
					_v(0.86, 0.16),
					_v(0.86, 0.62),
					_v(0.57, 0.78),
					_v(0.28, 0.62),
				],
				c
			)
			_poly([_v(0.57, 0.28), _v(0.7, 0.44), _v(0.57, 0.6), _v(0.44, 0.44)], lighter)
		&"fang":
			_poly([_v(0.22, 0.12), _v(0.44, 0.12), _v(0.32, 0.64)], lighter)
			_poly([_v(0.56, 0.12), _v(0.78, 0.12), _v(0.68, 0.64)], lighter)
			_poly([_v(0.5, 0.44), _v(0.64, 0.72), _v(0.5, 0.92), _v(0.36, 0.72)], c)
			draw_circle(_v(0.47, 0.72), 0.04, lighter)
		&"veil":
			for i in 3:
				var y := 0.26 + i * 0.22
				var pts := PackedVector2Array()
				for step in 13:
					var t := step / 12.0
					pts.append(_v(0.12 + t * 0.76, y + sin(t * TAU + i * 1.1) * 0.07))
				draw_polyline(pts, lighter if i == 1 else c, 0.085, true)
		&"ward":
			_poly([_v(0.5, 0.08), _v(0.86, 0.5), _v(0.5, 0.92), _v(0.14, 0.5)], c)
			_poly([_v(0.5, 0.22), _v(0.72, 0.5), _v(0.5, 0.78), _v(0.28, 0.5)], darker)
			draw_line(_v(0.5, 0.28), _v(0.5, 0.72), lighter, 0.07)
			draw_line(_v(0.34, 0.5), _v(0.66, 0.5), lighter, 0.07)
		&"hex":
			var ring := PackedVector2Array()
			for i in 6:
				var a := -PI * 0.5 + TAU * i / 6.0
				ring.append(_v(0.5, 0.5) + Vector2.from_angle(a) * 0.42)
			_poly(ring, c)
			var inner := PackedVector2Array()
			for i in 6:
				var a := -PI * 0.5 + TAU * i / 6.0
				inner.append(_v(0.5, 0.5) + Vector2.from_angle(a) * 0.24)
			_poly(inner, darker)
			draw_line(_v(0.18, 0.82), _v(0.82, 0.18), lighter, 0.1, true)


static func _v(x: float, y: float) -> Vector2:
	return Vector2(x, y)


func _poly(points: Variant, fill: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), fill)


func _star_shape(
	center: Vector2, outer: float, inner: float, fill: Color, fill_2 := Color.TRANSPARENT
) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + TAU * i / 10.0
		points.append(center + Vector2.from_angle(a) * (outer if i % 2 == 0 else inner))
	if fill_2.a <= 0.0 or fill_2 == fill:
		_poly(points, fill)
		return
	var colors := PackedColorArray()
	for point in points:
		colors.append(fill.lerp(fill_2, clampf((point.y - center.y + outer) / (2 * outer), 0, 1)))
	draw_polygon(points, colors)


static func _circle(center: Vector2, radius: float, steps := 24) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in steps:
		points.append(center + Vector2.from_angle(TAU * i / steps) * radius)
	return points


static func _rect(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([_v(x, y), _v(x + w, y), _v(x + w, y + h), _v(x, y + h)])


static func _flame() -> PackedVector2Array:
	return PackedVector2Array(
		[
			_v(0.5, 0.04),
			_v(0.62, 0.22),
			_v(0.78, 0.38),
			_v(0.86, 0.58),
			_v(0.8, 0.78),
			_v(0.64, 0.92),
			_v(0.5, 0.95),
			_v(0.36, 0.92),
			_v(0.2, 0.78),
			_v(0.14, 0.58),
			_v(0.22, 0.4),
			_v(0.32, 0.3),
			_v(0.36, 0.46),
			_v(0.44, 0.26),
		]
	)


static func _drop() -> PackedVector2Array:
	var points := PackedVector2Array([_v(0.5, 0.04)])
	for i in 21:
		var a := deg_to_rad(-30.0 + 240.0 * i / 20.0)
		points.append(_v(0.5, 0.62) + Vector2(cos(a), sin(a)) * 0.32)
	return points


static func _leaf() -> PackedVector2Array:
	var start := _v(0.16, 0.84)
	var end := _v(0.86, 0.14)
	var normal := (end - start).normalized().orthogonal()
	var points := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		points.append(start.lerp(end, t) + normal * sin(PI * t) * 0.26)
	for i in range(15, 0, -1):
		var t := i / 16.0
		points.append(start.lerp(end, t) - normal * sin(PI * t) * 0.26)
	return points
