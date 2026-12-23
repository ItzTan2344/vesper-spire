class_name StoryPlayer
extends CanvasLayer
## Plays one story scene over the current screen: two portraits, the speaker's name and typed text.
## Click, Space or Enter goes on; Skip or Esc ends it. Either way the scene counts as seen.

signal finished

const BATTLE := "res://scenes/battle/battle.tscn"
const CHARS_PER_SECOND := 55.0
const PORTRAIT := Vector2(220, 270)

var scene: StorySceneData
var line := -1

var _text: Label
var _name: Label
var _progress: Label
var _sides: HBoxContainer
var _left: Control
var _right: Control
var _left_id: StringName = &""
var _typing: Tween


## Plays the due scene before (or after) `stage` over `host`, then calls `then`. With nothing due
## it calls `then` at once.
static func around(host: Node, stage: StageData, after: bool, then: Callable) -> void:
	var due := Story.due(GameState.save, stage, after, GameState.catalog)
	if not due:
		then.call()
		return
	open(host, due).finished.connect(then)


## Opens the battle against `stage`, after its opening scene if one is due.
static func start_fight(host: Node, stage: StageData) -> void:
	around(
		host,
		stage,
		false,
		func() -> void:
			GameState.pending_stage = stage
			GameState.change_screen(BATTLE)
	)


static func open(host: Node, p_scene: StorySceneData) -> StoryPlayer:
	var player := StoryPlayer.new()
	player.scene = p_scene
	host.add_child(player)
	return player


func _ready() -> void:
	layer = 60
	name = "StoryPlayer"
	_build()
	advance()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		end()
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		advance()


## Completes the line being typed, or shows the next one. Past the last line the scene ends.
func advance() -> void:
	if _typing and _typing.is_running():
		_typing.kill()
		_text.visible_ratio = 1.0
		return
	line += 1
	if line >= scene.lines.size():
		end()
		return
	var data := scene.lines[line]
	_progress.text = "%d / %d" % [line + 1, scene.lines.size()]
	_text.text = data.text
	_show_speaker(data.speaker)
	_text.visible_ratio = 1.0
	if GameState.save.reduce_effects:
		return
	_text.visible_ratio = 0.0
	_typing = create_tween()
	_typing.tween_property(_text, "visible_ratio", 1.0, data.text.length() / CHARS_PER_SECOND)


func end() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	if Story.mark_seen(GameState.save, scene):
		GameState.commit()
	finished.emit()


func _show_speaker(speaker: TroopData) -> void:
	_name.visible = speaker != null
	if speaker:
		_name.text = speaker_name(speaker)
		# The first voice keeps the left side; everyone else answers from the right.
		if _left_id == &"":
			_left_id = speaker.id
		var side := _left if speaker.id == _left_id else _right
		Screen.clear(side)
		side.add_child(_portrait(speaker))
	var spoken_left := speaker != null and speaker.id == _left_id
	_left.modulate = Color.WHITE if spoken_left else Color(0.45, 0.45, 0.55)
	_right.modulate = Color.WHITE if speaker and not spoken_left else Color(0.45, 0.45, 0.55)


## The troop's name without its family tag, as on its card.
static func speaker_name(troop: TroopData) -> String:
	var family := GameState.catalog.balance.family(troop.family)
	return troop.display_name.trim_prefix(family.name_tag + " ") if family else troop.display_name


func _portrait(troop: TroopData) -> Control:
	var frame := PanelContainer.new()
	var style := Palette.panel_style(Palette.INK, Palette.rarity(troop.rarity), 12)
	style.set_border_width_all(3)
	style.set_content_margin_all(4)
	frame.add_theme_stylebox_override("panel", style)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(Screen.portrait(troop))
	return frame


func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = preload("res://scenes/ui/theme.tres")
	root.gui_input.connect(
		func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				advance()
	)
	add_child(root)
	var shade := Screen.backdrop(Palette.OMEN)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	root.add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	var title := Screen.heading(scene.display_name, 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var skip := Screen.button("Skip", end)
	skip.name = "SkipStory"
	skip.focus_mode = Control.FOCUS_NONE
	skip.tooltip_text = "You can read it again in Index, Chronicle."
	top.add_child(skip)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	_sides = HBoxContainer.new()
	_sides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sides.alignment = BoxContainer.ALIGNMENT_CENTER
	_sides.add_theme_constant_override("separation", 420)
	column.add_child(_sides)
	_left = _side()
	_right = _side()
	column.add_child(_speech())


func _side() -> Control:
	var side := Control.new()
	side.custom_minimum_size = PORTRAIT
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sides.add_child(side)
	return side


func _speech() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.custom_minimum_size.y = 32
	box.add_child(head)
	_name = Screen.heading("", 24)
	head.add_child(_name)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	_progress = Screen.label("", 15, Palette.MUTED)
	head.add_child(_progress)
	_text = Screen.label("", 22)
	_text.name = "StoryText"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(840, 96)
	box.add_child(_text)
	var hint := Screen.label("Click or press Space to go on", 14, Palette.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(hint)
	var panel := Screen.panel(box, Palette.GOLD)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for node: Control in [panel, box, head, spacer]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel
