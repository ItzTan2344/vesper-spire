extends GdUnitTestSuite
## The Stages road, its side panel and the stained-glass chapter windows.

const H := preload("res://tests/scenes/scene_helpers.gd")
const TEST_PATH := "user://test_stages_road.json"

var _root_size: Vector2i


func before_test() -> void:
	_root_size = get_tree().root.size
	H.use_test_save(TEST_PATH)
	for i in 2:
		GameState.save.cleared[GameState.catalog.stages[i].id] = true
	GameState.commit()


func after_test() -> void:
	get_tree().root.size = _root_size
	H.restore_save(TEST_PATH)


func test_medals_show_progress_and_pick_a_stage() -> void:
	var screen: Node = scene_runner("res://scenes/stages/stages.tscn").scene()
	var stages := GameState.catalog.stages
	var medals: Array = screen.get("_road").get_children()
	(
		assert_array(medals.map(func(m: StageMedal) -> StringName: return m.state).slice(0, 4))
		. is_equal([&"cleared", &"cleared", &"next", &"locked"])
	)
	assert_object(screen.picked_stage()).is_same(stages[2])
	medals[0].pressed.emit()
	assert_object(screen.picked_stage()).is_same(stages[0])
	assert_bool(medals[0].picked).is_true()
	assert_bool(medals[2].picked).is_false()
	assert_object(H.button_starting(screen, "Repeat ×5")).is_not_null()
	assert_str(H.labels(screen.get("_panel"))).contains("Each clear")


func test_a_click_reaches_the_medal_through_the_screen() -> void:
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var screen: Node = runner.scene()
	await runner.simulate_frames(2)
	var medal: StageMedal = screen.get("_road").get_child(4)
	var at := medal.get_global_rect().get_center()
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		get_tree().root.push_input(click, true)
	await runner.simulate_frames(1)
	assert_object(screen.picked_stage()).is_same(medal.stage)


func test_medals_and_names_never_overlap_on_any_road() -> void:
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var screen: Node = runner.scene()
	for window: Vector2i in [Vector2i(1280, 720), Vector2i(1280, 960), Vector2i(1706, 720)]:
		get_tree().root.size = window
		for chapter in GameState.catalog.chapters.size():
			screen.select_chapter(chapter)
			await runner.simulate_frames(2)
			var medals: Array = screen.get("_road").get_children()
			for medal: StageMedal in medals:
				var caption: Label = medal.get_child(0)
				var font := caption.label_settings.font
				var wide := 0.0
				for part in (
					caption.text.split(" ") if caption.get_line_count() > 1 else [caption.text]
				):
					wide = maxf(
						wide, font.get_string_size(part, 0, -1, caption.label_settings.font_size).x
					)
				var text := caption.get_global_rect()
				text = text.grow_individual(
					(wide - text.size.x) / 2, 0, (wide - text.size.x) / 2, 0
				)
				for other: StageMedal in medals:
					if other == medal:
						continue
					var center := other.get_global_rect().get_center()
					var gap := center.distance_to(center.clamp(text.position, text.end))
					var apart := medal.get_global_rect().get_center().distance_to(center)
					var note := "%s and %s at %s" % [medal.name, other.name, window]
					assert_float(gap).override_failure_message(note).is_greater(other.radius)
					assert_float(apart).override_failure_message(note).is_greater(
						medal.radius + other.radius + StageMedal.LEAD_WIDTH
					)


func test_chapter_windows_switch_chapter_and_lead_back_to_the_road() -> void:
	var screen: Node = scene_runner("res://scenes/stages/stages.tscn").scene()
	H.button(screen, "Chapters").pressed.emit()
	assert_bool(screen.get("_window_view").visible).is_true()
	assert_str(H.labels(screen.get("_window_info"))).contains("2 of 10 panes lit")
	assert_str(H.labels(screen.get("_window_info"))).contains("Beat Dean's Tower to open")
	assert_str(H.labels(screen.get("_window_info"))).contains("Opens after chapter 2")
	assert_object(H.button(screen, "Continue at 3")).is_not_null()
	var link: Button = screen.get("_window_info").find_child("Chapter2", true, false)
	link.pressed.emit()
	assert_int(screen.get("chapter_index")).is_equal(1)
	var petals: Array = screen.get("_window").get_children()
	assert_int(petals.size()).is_equal(10)
	petals[3].pressed.emit()
	assert_bool(screen.get("_road_view").visible).is_true()
	assert_object(screen.picked_stage()).is_same(GameState.catalog.chapters[1].stages[3])


func test_each_petal_takes_only_its_own_clicks() -> void:
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var screen: Node = runner.scene()
	screen.show_chapters()
	await runner.simulate_frames(2)
	var window: RoseWindow = screen.get("_window")
	var petals: Array = window.get_children()
	for i in petals.size():
		var center := Vector2.ZERO
		var shape := window.petal_shape(i)
		for point in shape:
			center += point / shape.size()
		for j in petals.size():
			assert_bool(petals[j]._has_point(center)).is_equal(i == j)
