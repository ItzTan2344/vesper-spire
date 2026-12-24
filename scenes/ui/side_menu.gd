class_name SideMenu
extends PanelContainer
## The tower on the left of every menu screen: a lit window per screen, one click to any other. The
## current floor's window is gold, and a dot marks screens with something ready to do.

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
const ICON_SIZE := 22.0
const ROOF := 36.0
## Each floor's window: its size, and its top inside the floor's button.
const WINDOW := Vector2(42, 40)
const WINDOW_TOP := 4.0
const BRICK := Vector2(27, 15)
const STONE := Color("4a3326")
const MORTAR := Color("2c1b14")
const TOOLTIP_LINES := 8

## Link name -> its Button.
var _buttons := {}
## Link name -> its "ready" dot.
var _dots := {}


## Builds the menu. `current` is the scene path of the screen it is shown on.
func setup(current: String) -> void:
	name = "SideMenu"
	var bare := StyleBoxEmpty.new()
	bare.content_margin_top = ROOF
	add_theme_stylebox_override("panel", bare)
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
		item.draw.connect(_draw_window.bind(item, StringName(link[0])))
		var icon := GameIcon.make(link[2], ICON_SIZE, Palette.INK if on else Palette.GOLD)
		_pin_top(icon, -ICON_SIZE / 2, WINDOW_TOP + 11, ICON_SIZE)
		item.add_child(icon)
		var dot := Panel.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Palette.WARN
		style.set_corner_radius_all(6)
		dot.add_theme_stylebox_override("panel", style)
		dot.mouse_filter = MOUSE_FILTER_IGNORE
		dot.visible = false
		_pin_top(dot, 14, WINDOW_TOP - 1, 11)
		item.add_child(dot)
		_buttons[link[0]] = item
		_dots[link[0]] = dot


func _draw() -> void:
	if size.y < ROOF or size.x < WIDTH:
		return
	draw_rect(Rect2(Vector2.ZERO, size), MORTAR)
	var wall := Rect2(0, ROOF, size.x - 6, size.y - ROOF)
	var rows := ceili((size.y - ROOF) / BRICK.y)
	for y in rows:
		for x in range(-1, 3):
			var shade := 0.82 + 0.12 * ((x * 5 + y * 7 + 9) % 4) / 3.0
			var at := Vector2((x + 0.5 * (y % 2)) * BRICK.x + 1, ROOF + y * BRICK.y + 1)
			var brick := Rect2(at, BRICK - Vector2(2, 2)).intersection(wall)
			draw_rect(brick, STONE * Color(shade, shade, shade))
	draw_colored_polygon(
		[Vector2(0, ROOF), Vector2(size.x / 2, -6), Vector2(size.x, ROOF)], Color("27435a")
	)
	draw_colored_polygon(
		[Vector2(size.x / 2, ROOF), Vector2(size.x / 2, -6), Vector2(size.x, ROOF)], Color("1b3346")
	)
	draw_rect(Rect2(0, ROOF - 3, size.x, 4), Palette.GOLD.darkened(0.25))
	draw_line(Vector2(size.x - 1, 0), Vector2(size.x - 1, size.y), Palette.GOLD, 2.0)
	draw_line(Vector2(size.x - 5, 0), Vector2(size.x - 5, size.y), Color(Palette.GOLD, 0.5), 1.0)


## One arched window. Gold on the current floor, lit in the room's color under the pointer.
func _draw_window(item: Button, room: StringName) -> void:
	var tone := Palette.room(room).darkened(0.35)
	if item.disabled:
		tone = Palette.GOLD
	elif item.is_hovered() or item.has_focus():
		tone = Palette.room(room).lightened(0.2)
	var left := (item.size.x - WINDOW.x) / 2
	var radius := WINDOW.x / 2
	var middle := Vector2(item.size.x / 2, WINDOW_TOP + radius)
	var arch := PackedVector2Array()
	for i in 17:
		arch.append(middle + Vector2.from_angle(PI + i * PI / 16) * radius)
	arch.append(Vector2(left + WINDOW.x, WINDOW_TOP + WINDOW.y))
	arch.append(Vector2(left, WINDOW_TOP + WINDOW.y))
	if item.disabled:
		for i in 6:
			item.draw_circle(middle + Vector2(0, 3), radius + 4 + i * 3, Color(Palette.WARN, 0.09))
	item.draw_colored_polygon(arch, tone)
	arch.append(arch[0])
	item.draw_polyline(arch, MORTAR, 6.0, true)
	item.draw_polyline(arch, Palette.GOLD_LIT if item.disabled else Palette.GOLD, 2.0, true)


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
