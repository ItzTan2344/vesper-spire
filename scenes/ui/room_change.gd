class_name RoomChange
extends CanvasLayer
## Plays the move between two screens. The old screen is covered, swapped out while hidden, and the
## new one is revealed, so loading never shows. Clicks and keys wait until the cover is off.

enum Kind { DEAL, RETURN, WALL, DOORS }

const BATTLE := "res://scenes/battle/battle.tscn"
const FLIP := preload("res://assets/shaders/card_flip.gdshader")
const WALL := preload("res://assets/shaders/card_wall.gdshader")
const CARD := Vector2(400, 664)
## The flying card's size and tilt while it is on its deck.
const DECK_SCALE := 0.225
const DECK_TILT := 0.24
const FLY_TIME := 0.24
const TURN_TIME := 0.27
const WALL_CARD_TIME := 0.19
const WALL_GAP := 0.03
const DOOR_SHUT_TIME := 0.24
const DOOR_OPEN_TIME := 0.36
const SEAL_TIME := 0.14
const SEAL_HOLD := 0.12
const SEAL_SIZE := 190.0

var _path := ""
var _is_covering := false
var _is_revealing := false
var _tween: Tween
## Swallows clicks and draws the two shader moves.
var _pane: ColorRect
var _back: CardBack
var _back_view: SubViewport
var _doors: Array[Control] = []
var _seal: WaxSeal
var _seal_icon: GameIcon


func _init() -> void:
	name = "RoomChange"
	layer = 100


func _ready() -> void:
	_back_view = SubViewport.new()
	_back_view.size = Vector2i(CARD)
	_back_view.disable_3d = true
	_back_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_back_view)
	_back = CardBack.make(&"Home", CARD)
	_back_view.add_child(_back)
	_pane = ColorRect.new()
	_pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pane.color = Color.TRANSPARENT
	_pane.hide()
	add_child(_pane)
	for side in 2:
		var door := Control.new()
		door.mouse_filter = Control.MOUSE_FILTER_IGNORE
		door.draw.connect(_draw_door.bind(door, side == 1))
		door.hide()
		add_child(door)
		_doors.append(door)
	_seal = WaxSeal.new()
	_seal.size = Vector2.ONE * SEAL_SIZE
	_seal.pivot_offset = _seal.size / 2
	_seal.hide()
	add_child(_seal)
	_seal_icon = GameIcon.make(&"swords", SEAL_SIZE * 0.42, Palette.GOLD_LIT)
	_seal_icon.position = _seal.size * 0.29
	_seal.add_child(_seal_icon)


## Keys are held back while the old screen is on its way out.
func _input(_event: InputEvent) -> void:
	if _is_covering:
		get_viewport().set_input_as_handled()


func is_busy() -> bool:
	return _is_covering or _is_revealing


## The move from screen `from` to screen `to`, both scene paths.
static func kind_for(from: String, to: String) -> Kind:
	if BATTLE in [from, to]:
		return Kind.DOORS
	if from == SideMenu.HUB:
		return Kind.DEAL
	return Kind.RETURN if to == SideMenu.HUB else Kind.WALL


## A scene path's name in `Palette.ROOMS`.
static func room_of(path: String) -> StringName:
	if path == BATTLE:
		return &"Battle"
	for link: Array in SideMenu.LINKS:
		if link[1] == path:
			return StringName(link[0])
	return &"Home"


## Opens the screen at `path`. Asked again while the old screen is being covered, the last one wins.
func go(path: String) -> void:
	_path = path
	if _is_covering:
		return
	_end()
	_is_covering = true
	var old := get_tree().current_scene
	var from := old.scene_file_path if old else ""
	var kind := kind_for(from, path)
	await _cover(kind, from, old)
	if get_tree().change_scene_to_file(_path) == OK:
		await get_tree().scene_changed
		# The frame that built the screen can be long. Start after it, or the reveal skips ahead.
		await get_tree().process_frame
		await get_tree().process_frame
	_is_covering = false
	_is_revealing = true
	_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	await _reveal(kind, from)
	_end()


func _end() -> void:
	if _tween:
		_tween.kill()
	_is_revealing = false
	_pane.hide()
	_pane.material = null
	_seal.hide()
	for door in _doors:
		door.hide()


func _cover(kind: Kind, from: String, old: Node) -> void:
	_pane.mouse_filter = Control.MOUSE_FILTER_STOP
	_pane.show()
	var middle := _pane.size / 2
	match kind:
		Kind.DEAL:
			await _paint_back(room_of(_path))
			_use(FLIP)
			var deck := _deck_spot(old, room_of(_path))
			await _play(_fly.bind(deck, PI / 2), FLY_TIME, Tween.EASE_IN, Tween.TRANS_SINE)
		Kind.RETURN:
			await _paint_back(room_of(from))
			_use(FLIP)
			await _play(
				_unfold.bind(PI / 2), TURN_TIME * 0.8, Tween.EASE_IN, Tween.TRANS_QUAD, 1.0, 0.0
			)
		Kind.WALL:
			await _paint_back(room_of(_path))
			_start_wall(from)
			await _run_wall(false)
		Kind.DOORS:
			var leaf := Vector2(ceilf(middle.x) + 1, _pane.size.y)
			for door in _doors:
				door.size = leaf
				door.show()
				door.queue_redraw()
			await _play(_move_doors, DOOR_SHUT_TIME, Tween.EASE_IN, Tween.TRANS_QUAD, 1.0, 0.0)
			if _path == BATTLE:
				_seal.position = middle - _seal.size / 2
				_seal.show()
				await _play(_stamp, SEAL_TIME, Tween.EASE_IN, Tween.TRANS_QUAD)


func _reveal(kind: Kind, from: String) -> void:
	match kind:
		Kind.DEAL:
			await _play(_unfold.bind(-PI / 2), TURN_TIME, Tween.EASE_OUT, Tween.TRANS_CUBIC)
		Kind.RETURN:
			var hub := get_tree().current_scene
			var deck := _deck_spot(hub, room_of(from))
			await _play(
				_fly.bind(deck, -PI / 2), FLY_TIME, Tween.EASE_IN, Tween.TRANS_CUBIC, 1.0, 0.0
			)
			Sparks.burst(self, deck, Sparks.GILT, 15, 160.0)
		Kind.WALL:
			await _run_wall(true)
		Kind.DOORS:
			if _seal.visible:
				await _play(_throb, SEAL_HOLD, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
				_seal.hide()
				Sparks.burst(self, _pane.size / 2, Sparks.WAX + Sparks.GILT, 60, 520.0)
			await _play(_move_doors, DOOR_OPEN_TIME, Tween.EASE_IN_OUT, Tween.TRANS_CUBIC)


## Runs `step` over `from`..`to` and waits for it.
func _play(
	step: Callable,
	time: float,
	ease_type: Tween.EaseType,
	trans: Tween.TransitionType,
	from := 0.0,
	to := 1.0
) -> void:
	step.call(from)
	_tween = create_tween()
	_tween.tween_method(step, from, to, time).set_ease(ease_type).set_trans(trans)
	await _tween.finished


func _paint_back(room: StringName) -> void:
	_back.room = room
	_back_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw


func _use(shader: Shader) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("card_back", _back_view.get_texture())
	paint.set_shader_parameter("area", _pane.size)
	_pane.material = paint


## The card back at `part` of its way from its deck (0) to the middle, edge-on (1).
func _fly(part: float, deck: Vector2, edge: float) -> void:
	var paint := _pane.material as ShaderMaterial
	paint.set_shader_parameter("show_face", false)
	paint.set_shader_parameter("center", deck.lerp(_pane.size / 2, part))
	paint.set_shader_parameter("half_size", CARD / 2 * lerpf(DECK_SCALE, 1.0, part))
	paint.set_shader_parameter("turn", edge * part)
	var lean := DECK_TILT if deck.x > _pane.size.x / 2 else -DECK_TILT
	paint.set_shader_parameter("tilt", lean * (1.0 - part))
	paint.set_shader_parameter("dim", part)


## The live screen as the card's face, from edge-on (0) to filling the window (1).
func _unfold(part: float, edge: float) -> void:
	var paint := _pane.material as ShaderMaterial
	paint.set_shader_parameter("show_face", true)
	paint.set_shader_parameter("center", _pane.size / 2)
	paint.set_shader_parameter("half_size", (CARD / 2).lerp(_pane.size / 2, part))
	paint.set_shader_parameter("turn", edge * (1.0 - part))
	paint.set_shader_parameter("tilt", 0.0)
	paint.set_shader_parameter("dim", 1.0)


func _start_wall(from: String) -> void:
	_use(WALL)
	var paint := _pane.material as ShaderMaterial
	var card_width := _pane.size.y / 2 * CARD.x / CARD.y
	paint.set_shader_parameter("columns", _wall_columns(card_width))
	paint.set_shader_parameter("card_time", WALL_CARD_TIME)
	paint.set_shader_parameter("gap", WALL_GAP)
	var paths := SideMenu.LINKS.map(func(link: Array) -> String: return link[1])
	paint.set_shader_parameter("leftward", paths.find(_path) < paths.find(from))


func _wall_columns(card_width: float) -> float:
	return maxf(1.0, roundf(_pane.size.x / card_width))


func _run_wall(leaving: bool) -> void:
	var paint := _pane.material as ShaderMaterial
	paint.set_shader_parameter("leaving", leaving)
	var columns: float = paint.get_shader_parameter("columns")
	var length := WALL_CARD_TIME + WALL_GAP * (columns - 0.3)
	await _play(
		func(clock: float) -> void: paint.set_shader_parameter("clock", clock),
		length,
		Tween.EASE_IN,
		Tween.TRANS_LINEAR,
		0.0,
		length
	)


## 0 is shut, 1 is open.
func _move_doors(open: float) -> void:
	var leaf := _doors[0].size.x
	_doors[0].position.x = -open * (leaf + 4)
	_doors[1].position.x = _pane.size.x - leaf + open * (leaf + 4)


func _stamp(part: float) -> void:
	_seal.scale = Vector2.ONE * lerpf(2.2, 1.0, part)
	_seal.modulate.a = part


func _throb(part: float) -> void:
	_seal.scale = Vector2.ONE * (1.0 + 0.07 * sin(part * PI))


## Where a room's deck or button is on the Hub, or the pointer when it has none.
func _deck_spot(hub: Node, room: StringName) -> Vector2:
	var link := hub.find_child(room, true, false) as Control if hub else null
	if not link:
		return _pane.get_global_mouse_position()
	var middle: Vector2 = link.get_meta(&"pile", link.size / 2)
	return link.get_global_transform_with_canvas() * middle


func _draw_door(door: Control, is_right: bool) -> void:
	var tone := Palette.room(&"Battle")
	var hinge := door.size.x if is_right else 0.0
	var seam := door.size.x - hinge
	var far := tone.darkened(0.7)
	door.draw_polygon(
		[
			Vector2(hinge, 0),
			Vector2(seam, 0),
			Vector2(seam, door.size.y),
			Vector2(hinge, door.size.y)
		],
		[far, tone, tone, far]
	)
	Engraving.border(door, Rect2(Vector2.ZERO, door.size), 16)
	var middle := Vector2(seam, door.size.y / 2)
	var start := PI / 2 if not is_right else -PI / 2
	for radius in [230.0, 270.0]:
		door.draw_arc(middle, radius, start, start + PI, 64, Palette.GOLD, 2.0, true)
	for i in 37:
		var way := Vector2.from_angle(start + i * PI / 36)
		door.draw_line(
			middle + way * 290, middle + way * (560 if i % 2 else 505), Palette.GOLD, 1.5, true
		)
	door.draw_line(Vector2(seam, 0), Vector2(seam, door.size.y), Palette.GOLD, 4.0)
