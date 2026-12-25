extends GdUnitTestSuite
## The Settings screen's dials and clockwork.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_settings_screen.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)


func test_a_dial_points_at_the_mouse() -> void:
	var dial: VolumeDial = auto_free(VolumeDial.new(1.0))
	dial.size = dial.custom_minimum_size
	var middle := dial.size / 2
	assert_float(dial.value_at(middle + Vector2(0, -50))).is_equal_approx(0.5, 0.001)
	assert_float(dial.value_at(middle + Vector2(-50, 49))).is_equal_approx(0.0, 0.01)
	assert_float(dial.value_at(middle + Vector2(50, 49))).is_equal_approx(1.0, 0.01)
	# The gap at the foot goes to the nearer end.
	assert_float(dial.value_at(middle + Vector2(-10, 50))).is_equal(0.0)
	assert_float(dial.value_at(middle + Vector2(10, 50))).is_equal(1.0)


func test_pressing_a_dial_saves_the_volume() -> void:
	var screen: Node = scene_runner("res://scenes/settings/settings.tscn").scene()
	var dial: VolumeDial = screen.find_children("*", "HSlider", true, false)[1]
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(dial.size.x / 2, 0)
	dial._gui_input(press)
	assert_float(GameState.save.get(PlayerSave.VOLUME_FIELDS[1])).is_equal_approx(0.5, 0.001)
	dial.value = 1.0


func test_cogs_stay_meshed_as_they_turn() -> void:
	var works: Clockwork = auto_free(Clockwork.new())
	for step in 3:
		works.turn(0.37)
		for train in works.trains:
			for i in range(1, train.get_child_count()):
				var a: Clockwork.Cog = train.get_child(i - 1)
				var b: Clockwork.Cog = train.get_child(i)
				var way := (b.position - a.position).angle()
				# A tooth of one cog meets the middle of a gap in the other.
				var phase := (way - a.rotation) * a.teeth + (way + PI - b.rotation) * b.teeth
				assert_float(cos(phase)).is_equal_approx(-1.0, 0.001)


func test_cogs_stand_still_with_reduce_effects() -> void:
	GameState.save.reduce_effects = true
	var works: Clockwork = auto_free(Clockwork.new())
	var cog: Clockwork.Cog = works.trains[0].get_child(0)
	works._process(1.0)
	assert_float(cog.rotation).is_equal(0.0)
