extends GdUnitTestSuite
## M7 feel: hit-stop, the Reduce effects switch, and sound files.

const BATTLE_SCENE := "res://scenes/battle/battle.tscn"

var _reduce: bool


func before_test() -> void:
	_reduce = GameState.save.reduce_effects


func after_test() -> void:
	GameState.save.reduce_effects = _reduce
	Engine.time_scale = 1.0


func test_hit_stop_freezes_the_arena_unless_effects_are_reduced() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	battle.retreat()  # Stop playback so only our calls touch the arena.
	var arena: Control = battle.get_node("%Arena")

	GameState.save.reduce_effects = false
	assert_float(battle.get("_fx").hit_stop()).is_greater(0.0)
	assert_int(arena.process_mode).is_equal(Node.PROCESS_MODE_DISABLED)
	await runner.simulate_frames(10, 20)
	assert_int(arena.process_mode).is_equal(Node.PROCESS_MODE_INHERIT)

	GameState.save.reduce_effects = true
	assert_float(battle.get("_fx").hit_stop()).is_equal(0.0)
	battle.get("_fx").shake(10.0)
	await runner.simulate_frames(5)
	assert_int(arena.process_mode).is_equal(Node.PROCESS_MODE_INHERIT)
	assert_vector(arena.position).is_equal(Vector2.ZERO)


## Every Sfx.play(&"name") in the game has a matching file, so no sound is silently missing.
func test_every_played_sound_exists() -> void:
	var regex := RegEx.create_from_string(r'&"(\w+)"')
	var names := {}
	for dir: String in ["res://scenes", "res://scripts"]:
		for path in _scripts(dir):
			for line in FileAccess.get_file_as_string(path).split("\n"):
				if line.contains("Sfx.play("):
					for found in regex.search_all(line):
						names[found.get_string(1)] = true
	names[&"click"] = true
	# Names built at runtime, which the search above can't see.
	for element: StringName in [&"fire", &"nature", &"water", &"light", &"dark"]:
		names["cast_%s" % element] = true
		names["impact_%s" % element] = true
	for sound: StringName in BattleFx.TRAVEL_SOUNDS.values():
		names[sound] = true
	for sound: StringName in Sfx.TAKES:
		names.erase(String(sound))
		for take in Sfx.TAKES[sound]:
			names["%s_%d" % [sound, take + 1]] = true
	for track: String in ["menu", "battle", "boss"]:
		var music: AudioStreamOggVorbis = load(Sfx.MUSIC_PATH % track)
		assert_bool(music.loop).override_failure_message(track).is_true()
	assert_int(names.size()).is_greater(10)
	for sound: String in names:
		(
			assert_bool(ResourceLoader.exists(Sfx.PATH % sound))
			. override_failure_message(sound)
			. is_true()
		)


func _scripts(dir: String) -> PackedStringArray:
	var result := PackedStringArray()
	for file in ResourceLoader.list_directory(dir):
		if file.ends_with("/"):
			result.append_array(_scripts(dir.path_join(file.trim_suffix("/"))))
		elif file.ends_with(".gd"):
			result.append(dir.path_join(file))
	return result
