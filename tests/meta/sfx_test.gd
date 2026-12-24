extends GdUnitTestSuite

const SFX := preload("res://scripts/autoload/sfx.gd")


func test_pool_reuses_idle_player_before_interrupting_sound() -> void:
	var sfx := _sfx()
	for i in SFX.POOL_SIZE:
		sfx.play(&"death")
		sfx._last_played.clear()
	var first: AudioStreamPlayer = sfx.get_child(0)
	var idle: AudioStreamPlayer = sfx.get_child(1)
	idle.stop()
	sfx.play(&"crit")
	assert_str(first.stream.resource_path).is_equal(SFX.PATH % &"death")
	assert_str(idle.stream.resource_path).is_equal(SFX.PATH % &"crit")


func test_pitch_jitter_leaves_global_rng_untouched() -> void:
	var sfx := _sfx()
	seed(42)
	var expected := randi()
	seed(42)
	sfx.play(&"hit", 0.1)
	var actual := randi()
	randomize()
	assert_int(actual).is_equal(expected)


func test_same_sound_does_not_stack_at_once() -> void:
	var sfx := _sfx()
	sfx.play(&"crit")
	sfx.play(&"crit")
	sfx.play(&"heal")
	assert_str(sfx.get_child(1).stream.resource_path).is_equal(SFX.PATH % &"heal")


func test_music_keeps_playing_for_the_same_track_and_swaps_for_a_new_one() -> void:
	var sfx := _sfx()
	sfx.play_music(&"menu")
	var menu: AudioStreamPlayer = sfx._music
	sfx.play_music(&"menu")
	assert_object(sfx._music).is_same(menu)
	sfx.play_music(&"boss")
	assert_object(sfx._music).is_not_same(menu)
	assert_str(sfx._music.stream.resource_path).is_equal(SFX.MUSIC_PATH % &"boss")


func _sfx() -> Node:
	var sfx: Node = auto_free(SFX.new())
	sfx.silent = false
	add_child(sfx)
	return sfx
