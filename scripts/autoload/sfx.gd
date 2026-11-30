extends Node
## Plays short sound effects on the SFX bus from a small pool of players,
## and gives every Button in the game a click sound.

const PATH := "res://assets/sfx/%s.ogg"
const POOL_SIZE := 8

var silent := DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy"
var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_players.append(player)
	get_tree().node_added.connect(_on_node_added)


## Plays res://assets/sfx/<sound>.ogg. `pitch_jitter` varies repeated sounds a little.
func play(sound: StringName, pitch_jitter := 0.0) -> void:
	if not _streams.has(sound):
		_streams[sound] = load(PATH % sound)
	# The silent smoke runner still loads each asset to catch broken paths.
	if silent:
		return
	for offset in POOL_SIZE:
		var index := (_next + offset) % POOL_SIZE
		if not _players[index].playing:
			_next = index
			break
	var player := _players[_next]
	_next = (_next + 1) % POOL_SIZE
	player.stream = _streams[sound]
	player.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func _exit_tree() -> void:
	for player in _players:
		player.stop()
		player.stream = null
	_streams.clear()


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(play.bind(&"click"))
