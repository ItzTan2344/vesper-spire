extends Node
## Plays short sound effects on the SFX bus from a small pool of players, gives every Button in
## the game a click sound, and crossfades the looping background music on the Music bus.

const PATH := "res://assets/sfx/%s.ogg"
const MUSIC_PATH := "res://assets/music/%s.ogg"
const POOL_SIZE := 24
## Sounds with several takes: play(&"hit") picks one of hit_1, hit_2...
const TAKES := {&"hit": 3, &"slash": 3}
## The same sound can't restart sooner than this, so fast battles don't stack copies of it.
const MIN_GAP_MSEC := 50
const MUSIC_FADE := 1.2
const SILENCE_DB := -60.0

## Movie Maker also reports the Dummy driver, but records what is played.
var silent := (
	(DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy")
	and not OS.has_feature("movie")
)
## The track playing now, or empty before the first one.
var track: StringName
var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _next := 0
var _rng := RandomNumberGenerator.new()
var _last_played := {}
var _music: AudioStreamPlayer


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_players.append(player)
	get_tree().node_added.connect(_on_node_added)


## Plays res://assets/sfx/<sound>.ogg. `pitch_jitter` varies repeated sounds a little, and
## `from` skips that many seconds of its start.
func play(sound: StringName, pitch_jitter := 0.0, from := 0.0) -> void:
	var file := sound
	if TAKES.has(sound):
		file = StringName("%s_%d" % [sound, _rng.randi_range(1, TAKES[sound])])
	if not _streams.has(file):
		_streams[file] = load(PATH % file)
	# The silent smoke runner still loads each asset to catch broken paths.
	if silent:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sound, -MIN_GAP_MSEC)) < MIN_GAP_MSEC:
		return
	_last_played[sound] = now
	for offset in POOL_SIZE:
		var index := (_next + offset) % POOL_SIZE
		if not _players[index].playing:
			_next = index
			break
	var player := _players[_next]
	_next = (_next + 1) % POOL_SIZE
	player.stream = _streams[file]
	player.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	player.play(from)


## Fades to res://assets/music/<new_track>.ogg. Does nothing if it is already playing, so menu
## music carries on from screen to screen.
func play_music(new_track: StringName) -> void:
	if new_track == track:
		return
	track = new_track
	var stream: AudioStream = load(MUSIC_PATH % new_track)
	if silent:
		return
	var fade := create_tween().set_ignore_time_scale().set_parallel()
	if _music:
		fade.tween_property(_music, "volume_db", SILENCE_DB, MUSIC_FADE).set_ease(Tween.EASE_IN)
		fade.tween_callback(_music.queue_free).set_delay(MUSIC_FADE)
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	_music.stream = stream
	_music.volume_db = SILENCE_DB
	add_child(_music)
	_music.play()
	fade.tween_property(_music, "volume_db", 0.0, MUSIC_FADE).set_trans(Tween.TRANS_EXPO).set_ease(
		Tween.EASE_OUT
	)


func _exit_tree() -> void:
	for player in _players:
		player.stop()
		player.stream = null
	if _music:
		_music.stop()
		_music.stream = null
	_streams.clear()


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(play.bind(&"click"))
