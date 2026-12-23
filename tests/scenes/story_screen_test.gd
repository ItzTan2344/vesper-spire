extends GdUnitTestSuite
## Story scene playback tests. GameState is pointed at a test save, never the real one.

const H := preload("res://tests/scenes/scene_helpers.gd")
const TEST_PATH := "user://test_story.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	GameState.pending_index_tab = -1
	H.restore_save(TEST_PATH)


func test_a_due_scene_holds_the_fight_until_it_ends_and_plays_once() -> void:
	var host: Node = auto_free(Node.new())
	add_child(host)
	var stage := GameState.catalog.stages[0]
	var calls := []
	var go := func() -> void: calls.append(true)
	StoryPlayer.around(host, stage, false, go)
	var player: StoryPlayer = host.get_child(0)
	assert_array(calls).is_empty()
	for i in player.scene.lines.size() * 2:
		player.advance()
	assert_int(calls.size()).is_equal(1)
	assert_bool(Story.is_seen(GameState.save, player.scene)).is_true()
	StoryPlayer.around(host, stage, false, go)
	assert_int(calls.size()).is_equal(2)


func test_the_chronicle_reads_reached_scenes_only() -> void:
	GameState.pending_index_tab = 7
	var index := scene_runner("res://scenes/index/index.tscn").scene()
	var first: Button = index.find_child("Read_story_1_1", true, false)
	var later: Button = index.find_child("Read_story_1_4", true, false)
	assert_bool(first.disabled).is_false()
	assert_bool(later.disabled).is_true()
	first.pressed.emit()
	var player: StoryPlayer = index.find_children("*", "StoryPlayer", true, false)[0]
	player.end()
	assert_bool(GameState.save.story_seen.has("story_1_1")).is_true()
