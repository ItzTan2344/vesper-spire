class_name Parchment
extends RefCounted
## Ink on parchment, for the pages of the Index and the orders on the Team table. `ink` rewrites
## controls built for the dark panels, so both looks share the same builders.

const INK := Color("3b1d10")
const SOFT := Color("7a4a22")
const ACCENT := Color("8a2438")
const GOOD := Color("2f6a35")
const WARN := Color("8f5208")
const BAD := Color("a3222f")
const OMEN := Color("5b3a9c")
const PAGE := Color("f3deae")
const CARD := Color(1, 0.97, 0.87, 0.55)
const EDGE := Color("b98d4f")
## Light colors for dark panels -> the ink that stands for them.
const INKS := {
	Palette.TEXT: INK,
	Palette.MUTED: SOFT,
	Palette.GOLD: ACCENT,
	Palette.GOOD: GOOD,
	Palette.WARN: WARN,
	Palette.BAD: BAD,
	Palette.OMEN: OMEN,
}

static var _fill := _bar(ACCENT)
static var _track := _bar(Color(EDGE, 0.55))


## The ink for a color made for dark panels. Unknown colors are darkened until they read.
static func tone(color: Color) -> Color:
	if INKS.has(color):
		return INKS[color]
	return color.darkened(0.55) if color.get_luminance() > 0.2 else color


## Title-font text without the glow that titles have on dark walls.
static func heading(text: String, font_size := 24, color := INK) -> Label:
	var result := Label.new()
	result.text = text
	result.label_settings = Palette.text_settings(font_size, color, Palette.DISPLAY_FONT)
	return result


## Rewrites `node` and everything in it. Chips, troop cards and hero plates keep their own look.
static func ink(node: Node) -> void:
	if (
		node is TroopCard
		or node is StatusSeal
		or node.name == &"HeroShowcase"
		or (node is PanelContainer and node.theme_type_variation == &"ChipPanel")
	):
		return
	if node is Label:
		_ink_label(node)
	elif node is ProgressBar:
		node.add_theme_stylebox_override("background", _track)
		node.add_theme_stylebox_override("fill", _fill)
	elif node is HSeparator:
		node.add_theme_stylebox_override("separator", _line())
	elif node is PanelContainer:
		_ink_panel(node)
	elif node is GameIcon and INKS.has(node.color):
		node.color = tone(node.color)
	for child in node.get_children():
		ink(child)


static func _ink_label(text: Label) -> void:
	if text.has_theme_stylebox_override("normal"):
		return  # a gold tag, already dark on light
	if text.label_settings:
		var old := text.label_settings
		text.label_settings = Palette.text_settings(old.font_size, tone(old.font_color), old.font)
	else:
		text.add_theme_color_override("font_color", tone(text.get_theme_color("font_color")))


static func _ink_panel(plate: PanelContainer) -> void:
	var accent := EDGE
	if plate.has_theme_stylebox_override("panel"):
		var old := plate.get_theme_stylebox("panel") as StyleBoxFlat
		if not old or old.corner_radius_top_left not in [10, 12]:
			return  # a small badge with colors of its own
		accent = tone(old.border_color)
	var style := Palette.panel_style(CARD, accent, 4)
	style.shadow_size = 0
	plate.add_theme_stylebox_override("panel", style)


static func _line() -> StyleBoxLine:
	var line := StyleBoxLine.new()
	line.color = Color(SOFT, 0.6)
	return line


static func _bar(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	return style
