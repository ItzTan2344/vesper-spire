extends GdUnitTestSuite
## Stage battles paint the arena with their chapter's sky and skyline.

const TEST_PATH := "user://test_arena.json"


func before_test() -> void:
	GameState.save_path = TEST_PATH
	GameState.new_game()


func after_test() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()
	Engine.time_scale = 1.0


func test_stage_battle_uses_its_chapters_arena() -> void:
	var catalog := GameState.catalog
	var chapter := catalog.chapters[1]
	var stage: StageData = chapter.stages.filter(func(s: StageData) -> bool: return not s.is_boss)[0]
	assert_object(catalog.chapter_of(stage)).is_same(chapter)
	assert_object(catalog.chapter_of(StageData.new())).is_null()
	GameState.pending_stage = stage
	var runner := scene_runner("res://scenes/battle/battle.tscn")
	var mat: ShaderMaterial = runner.scene().get_child(0).material
	assert_object(mat.get_shader_parameter("city")).is_same(preload("res://assets/moon_gate.svg"))
	assert_float(mat.get_shader_parameter("floor_amount")).is_equal(1.0)
	assert_object(mat.get_shader_parameter("glow_color")).is_equal(chapter.arena_glow)
	assert_object(mat.get_shader_parameter("ridge_color")).is_equal(chapter.arena_ridge)
	assert_float(mat.get_shader_parameter("ridge_height")).is_equal(chapter.arena_ridge_height)
	assert_float(chapter.arena_ridge_height).is_greater(0.0)
	# Each chapter has its own sky.
	assert_object(chapter.arena_top).is_not_equal(catalog.chapters[0].arena_top)
	assert_object(catalog.chapters[2].arena_top).is_not_equal(chapter.arena_top)
