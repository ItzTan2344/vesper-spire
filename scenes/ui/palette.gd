class_name Palette
extends RefCounted
## Art direction "Moonlit Arcana" in dusk purple (Updates/074-dusk-ui.md): colors and fonts
## shared by every screen.
## Presentation only, so it lives in code rather than res://data.

const INK := Color("1d1342")
const PANEL := Color("2b1d5a")
const PANEL_HI := Color("3d2c78")
const LINE := Color("57439a")
const TEXT := Color("fdf3dc")
const MUTED := Color("bcaee0")
## The cream edge of the Hub's decks.
const PAPER := Color("fffaf4")
const GOLD := Color("ffcf6a")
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
