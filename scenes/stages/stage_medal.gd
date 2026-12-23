class_name StageMedal
extends Button
## One stage on the road: a round glass pane with its number, or the boss's portrait.

const RADIUS := 28.0
const NEXT_RADIUS := 36.0
const BOSS_RADIUS := 39.0
const LEAD_WIDTH := 7.0
const NAME_WIDTH := 150.0
## Stages that do not match the gear filter.
const FADED := Color(0.38, 0.33, 0.52)

var stage: StageData
var state: StringName
var index := 0
## The stage shown in the side panel.
var picked := false:
	set(value):
		picked = value
		queue_redraw()
var radius := RADIUS


func setup(p_stage: StageData, p_index: int, faded: bool) -> void:
	stage = p_stage
	index = p_index
	state = StageGlass.state(stage)
	name = String(stage.id)
	modulate = FADED if faded else Color.WHITE
	var is_boss := stage.is_boss and stage.boss_troop
	radius = BOSS_RADIUS if is_boss else (NEXT_RADIUS if state == &"next" else RADIUS)
	custom_minimum_size = Vector2.ONE * radius * 2.0
	size = custom_minimum_size
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var note: String = {&"cleared": "Cleared", &"next": "Next stage", &"locked": "Locked"}[state]
	tooltip_text = "%s\n%s" % [stage.display_name, note]
	if is_boss:
		tooltip_text += "\nBoss: %s" % stage.boss_troop.display_name
	for style in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	Screen.clear(self)
	var tint := Palette.GOLD if state == &"next" else Palette.TEXT
	if state == &"locked":
		tint = Palette.MUTED
	var caption := Label.new()
	caption.text = stage.display_name.split(" ", false, 1)[-1]
	var settings := Palette.text_settings(18 if state == &"next" else 16, tint).duplicate()
	settings.outline_size = 8
	settings.outline_color = Palette.INK
	settings.line_spacing = -4.0
	caption.label_settings = settings
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.mouse_filter = MOUSE_FILTER_IGNORE
	caption.size.x = NAME_WIDTH
	caption.position = Vector2(radius - NAME_WIDTH / 2.0, radius * 2.0 + 7.0)
	add_child(caption)
	queue_redraw()


func _has_point(point: Vector2) -> bool:
	return point.distance_to(size / 2.0) <= radius + LEAD_WIDTH


func _draw() -> void:
	var center := size / 2.0
	if state == &"next":
		for step in 20:
			draw_circle(center, radius + 10.0 + step * 2.5, Color(Palette.GOLD, 0.018))
	var shape := StageGlass.circle(center, radius)
	if stage.is_boss and stage.boss_troop and stage.boss_troop.art:
		var tint := StageGlass.ART_DIM if state == &"locked" else Color.WHITE
		StageGlass.art(self, shape, stage.boss_troop.art, tint)
	else:
		StageGlass.pane(self, shape, StageGlass.color(index, state), center, 8)
		var tint := Palette.MUTED if state == &"locked" else Palette.TEXT
		var font_size := 36 if state == &"next" else 27
		StageGlass.number(self, center, str(index + 1), font_size, tint)
	StageGlass.lead(self, shape, LEAD_WIDTH)
	if picked or is_hovered() or has_focus():
		var ring := StageGlass.circle(center, radius + 6.0)
		var line := Palette.PAPER if picked else Color(Palette.PAPER, 0.55)
		StageGlass.outline(self, ring, line, 3.0)
