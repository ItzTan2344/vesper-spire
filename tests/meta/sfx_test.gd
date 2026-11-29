extends GdUnitTestSuite

const SFX := preload("res://scripts/autoload/sfx.gd")


func test_pool_reuses_idle_player_before_interrupting_sound() -> void:
	var sfx: Node = auto_free(SFX.new())
	sfx.silent = false
	add_child(sfx)
	for i in SFX.POOL_SIZE:
		sfx.play(&"hit")
	var first: AudioStreamPlayer = sfx.get_child(0)
	var idle: AudioStreamPlayer = sfx.get_child(1)
	idle.stop()
	sfx.play(&"crit")
	assert_str(first.stream.resource_path).is_equal(SFX.PATH % &"hit")
	assert_str(idle.stream.resource_path).is_equal(SFX.PATH % &"crit")


func test_pitch_jitter_leaves_global_rng_untouched() -> void:
	var sfx: Node = auto_free(SFX.new())
	sfx.silent = false
	add_child(sfx)
	seed(42)
	var expected := randi()
	seed(42)
	sfx.play(&"hit", 0.1)
	var actual := randi()
	randomize()
	assert_int(actual).is_equal(expected)
