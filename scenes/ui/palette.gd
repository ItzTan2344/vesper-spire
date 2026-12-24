class_name Palette
extends RefCounted
## Art direction "The Gilded Tower" (Updates/079-gilded-tower.md): dark walnut, gold line work and
## one color per room. Colors and fonts shared by every screen.
## Presentation only, so it lives in code rather than res://data.

const INK := Color("1b0f0b")
const PANEL := Color("341c12")
const PANEL_HI := Color("512d1c")
const LINE := Color("8a6034")
const TEXT := Color("fbeed0")
const MUTED := Color("d0b48c")
## The gold face of a claimed card.
const PAPER := Color("f3d592")
const GOLD := Color("f0c878")
## Gold where light catches it.
const GOLD_LIT := Color("ffe9b5")
const GOLD_DEEP := Color("9a6b22")
const GOOD := Color("5fd08a")
const WARN := Color("f0a54a")
const BAD := Color("e05a5a")
## Stage omens (field rules).
const OMEN := Color("a98bf0")
## Battlefield domains deployed by skills.
const DOMAIN := Color("4ce0d2")
## Elite affixes on stage enemies.
const ELITE := Color("ff5d73")
## Star tiers, as [top, bottom] gradient colors: tier 1 is 1–6★, tier 2 recolors from 7★ on.
const STAR_TIERS := [
	[Color("ffd75e"), Color("ffd75e")],
	[Color("b46cff"), Color("ff8a3d")],
]

const ELEMENTS := {
	&"fire": Color("ff6a3d"),
	&"nature": Color("5ccf6e"),
	&"water": Color("3fa2ff"),
	&"light": Color("ffd75e"),
	&"dark": Color("a970ff"),
}
const RARITIES := {
	&"common": Color("a7b0c0"),
	&"rare": Color("4fa8ff"),
	&"epic": Color("b46cff"),
	&"legendary": Color("ffc54d"),
}
## Each room of the tower, by its name in `SideMenu.LINKS`: [color, icon].
const ROOMS := {
	&"Home": [Color("5f1629"), &"home"],
	&"Stages": [Color("2f4a72"), &"atk"],
	&"The Spire": [Color("665a2c"), &"tower"],
	&"Rival Duels": [Color("702520"), &"swords"],
	&"Missions": [Color("0f4a40"), &"scroll"],
	&"Summon": [Color("1d3c7c"), &"crystals"],
	&"Troops": [Color("35602f"), &"star"],
	&"Team": [Color("1f5a56"), &"def"],
	&"Index": [Color("61385f"), &"book"],
	&"Settings": [Color("4f4a46"), &"cog"],
	&"Battle": [Color("6b1a20"), &"swords"],
}
const RARITY_GEMS := {&"common": 1, &"rare": 2, &"epic": 3, &"legendary": 4}
const FAMILIES := {
	&"hollowborn": Color("d0605a"),
	&"veil_clan": Color("7d8cf0"),
	&"crown_academy": Color("e9c46a"),
	&"iron_oath": Color("7aa4c9"),
	&"ash_choir": Color("e87a48"),
	&"gale_riders": Color("52c8b0"),
	&"tide_syndicate": Color("3ca8d6"),
	&"verdant_pact": Color("6cc858"),
	&"astral_conclave": Color("b59cff"),
	&"prism_wardens": Color("4ce0d2"),
	&"anima": Color("e58fb8"),
}

const DISPLAY_FONT: Font = preload("res://assets/fonts/display.tres")
const BOLD_FONT: Font = preload("res://assets/fonts/BarlowSemiCondensed-Bold.ttf")
const HEAVY_FONT: Font = preload("res://assets/fonts/BarlowSemiCondensed-ExtraBold.ttf")

static var _title_cache := {}
static var _text_cache := {}
static var _spaced_font_cache := {}


static func element(id: StringName) -> Color:
	return ELEMENTS.get(id, MUTED)


static func rarity(id: StringName) -> Color:
	return RARITIES.get(id, MUTED)


static func room(id: StringName) -> Color:
	return ROOMS[id][0] if ROOMS.has(id) else PANEL


static func room_icon(id: StringName) -> StringName:
	return ROOMS[id][1] if ROOMS.has(id) else &"star"


## A cached FontVariation with extra glyph spacing (shared across cards and banners).
static func spaced_font(base: Font, spacing: int) -> FontVariation:
	var key := [base, spacing]
	if _spaced_font_cache.has(key):
		return _spaced_font_cache[key]
	var variation := FontVariation.new()
	variation.base_font = base
	variation.spacing_glyph = spacing
	_spaced_font_cache[key] = variation
	return variation


## A Label in the display font, with an outline and a soft shadow for titles.
## Returned resource is shared; duplicate() it before mutating.
static func title_settings(font_size: int, color := GOLD) -> LabelSettings:
	var key := [font_size, color]
	if _title_cache.has(key):
		return _title_cache[key]
	var settings := LabelSettings.new()
	settings.font = DISPLAY_FONT
	settings.font_size = font_size
	settings.font_color = color
	@warning_ignore("integer_division")
	settings.outline_size = maxi(2, font_size / 10)
	settings.outline_color = Color(INK, 0.85)
	settings.shadow_size = 6
	settings.shadow_color = Color(INK, 0.45)
	settings.shadow_offset = Vector2(0, 3)
	_title_cache[key] = settings
	return settings


## Returned resource is shared; duplicate() it before mutating.
static func text_settings(font_size: int, color := TEXT, font: Font = BOLD_FONT) -> LabelSettings:
	var key := [font_size, color, font]
	if _text_cache.has(key):
		return _text_cache[key]
	var settings := LabelSettings.new()
	settings.font = font
	settings.font_size = font_size
	settings.font_color = color
	_text_cache[key] = settings
	return settings


## A rounded panel style. `accent` draws a thin colored top edge.
static func panel_style(
	bg := PANEL, border := LINE, radius := 10, accent := Color.TRANSPARENT
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	if accent.a > 0.0:
		style.border_color = accent
		style.border_width_top = 2
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(12)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	return style
