class_name SideMenu
extends PanelContainer
## The slim menu on the left of every menu screen: one click to any other screen. The current
## screen is highlighted, and a dot marks screens with something ready to do.

const WIDTH := 80.0
const HUB := "res://scenes/hub/hub.tscn"
## Every screen the Hub and this menu link to: [name, scene, icon].
const LINKS := [
	["Stages", "res://scenes/stages/stages.tscn", &"atk"],
	["The Spire", "res://scenes/spire/spire.tscn", &"tower"],
	["Rival Duels", "res://scenes/duel/duel.tscn", &"swords"],
	["Missions", "res://scenes/missions/missions.tscn", &"scroll"],
	["Summon", "res://scenes/summon/summon.tscn", &"crystals"],
	["Troops", "res://scenes/troops/troops.tscn", &"star"],
	["Team", "res://scenes/team/team.tscn", &"def"],
	["Index", "res://scenes/index/index.tscn", &"book"],
	["Settings", "res://scenes/settings/settings.tscn", &"cog"],
]
const ICON_SIZE := 26.0
const TOOLTIP_LINES := 8

## Link name -> its Button.
var _buttons := {}
## Link name -> its "ready" dot.
var _dots := {}


## Builds the menu. `current` is the scene path of the screen it is shown on.
func setup(current: String) -> void:
	name = "SideMenu"
	theme_type_variation = &"RailPanel"
	set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	custom_minimum_size.x = WIDTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	add_child(column)
	for link: Array in [["Home", HUB, &"home"]] + LINKS:
		var on: bool = current == link[1]
		var item := Button.new()
		item.text = link[0]
		item.theme_type_variation = &"RailButton"
		item.size_flags_vertical = SIZE_EXPAND_FILL
		item.disabled = on
		item.pressed.connect(GameState.change_screen.bind(link[1]))
		column.add_child(item)
		var icon := GameIcon.make(link[2], ICON_SIZE, Palette.GOLD if on else Palette.MUTED)
		_pin_top(icon, -ICON_SIZE / 2, 11, ICON_SIZE)
		item.add_child(icon)
		var dot := Panel.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Palette.WARN
		style.set_corner_radius_all(6)
		dot.add_theme_stylebox_override("panel", style)
		dot.mouse_filter = MOUSE_FILTER_IGNORE
		dot.visible = false
		_pin_top(dot, 14, 7, 11)
		item.add_child(dot)
		_buttons[link[0]] = item
		_dots[link[0]] = dot


## Shows a dot on each link in `notices` (from Notices.for_save) and lists what is ready on hover.
func show_notices(notices: Dictionary) -> void:
	for link: String in _buttons:
		_dots[link].visible = notices.has(link)
		_buttons[link].tooltip_text = ready_text(notices[link]) if notices.has(link) else ""


## The tooltip for one notice, cut to a readable length.
static func ready_text(notice: Dictionary) -> String:
	var lines: Array = notice.lines
	var shown := lines.slice(0, TOOLTIP_LINES)
	if lines.size() > shown.size():
		shown.append("…and %d more" % (lines.size() - shown.size()))
	return "Ready:\n" + "\n".join(shown)


## Places a square `node` at a fixed offset from the button's top center.
static func _pin_top(node: Control, x: float, y: float, side: float) -> void:
	node.anchor_left = 0.5
	node.anchor_right = 0.5
	node.offset_left = x
	node.offset_right = x + side
	node.offset_top = y
	node.offset_bottom = y + side
