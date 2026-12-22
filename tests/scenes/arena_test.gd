extends GdUnitTestSuite
## Stage battles paint the arena with their chapter's sky and skyline.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_arena.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)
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
	assert_object(mat.get_shader_parameter("city")).is_same(chapter.arena_scenery)
	assert_float(mat.get_shader_parameter("floor_amount")).is_equal(1.0)
	assert_object(mat.get_shader_parameter("glow_color")).is_equal(chapter.arena_glow)
	assert_object(mat.get_shader_parameter("ridge_color")).is_equal(chapter.arena_ridge)
	assert_float(mat.get_shader_parameter("ridge_height")).is_equal(chapter.arena_ridge_height)
	assert_float(chapter.arena_ridge_height).is_greater(0.0)
	# Each chapter has its own sky.
	assert_object(chapter.arena_top).is_not_equal(catalog.chapters[0].arena_top)
	assert_object(catalog.chapters[2].arena_top).is_not_equal(chapter.arena_top)


func test_every_chapter_has_its_own_scenery_and_floor() -> void:
	var sky: ColorRect = auto_free(ArenaLayout.make_backdrop())
	var mat: ShaderMaterial = sky.material
	var seen: Array[Texture2D] = []
	var floors: Array[int] = []
	for chapter in GameState.catalog.chapters:
		ArenaLayout.apply_arena(sky, chapter)
		var scenery: Texture2D = mat.get_shader_parameter("city")
		assert_array(seen).not_contains([scenery])
		seen.append(scenery)
		var floor_style: int = mat.get_shader_parameter("floor_style")
		assert_array(floors).not_contains([floor_style])
		floors.append(floor_style)
	# A chapter without its own drawing falls back to the moon gate.
	ArenaLayout.apply_arena(sky, ChapterData.new())
	assert_object(mat.get_shader_parameter("city")).is_same(ArenaLayout.MOON_GATE)
