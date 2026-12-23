extends GdUnitTestSuite

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = PlayerSave.new()


func test_every_chapter_has_a_beginning_and_an_end() -> void:
	var ids := {}
	for scene in catalog.story:
		assert_bool(ids.has(scene.id)).is_false()
		ids[scene.id] = true
		assert_str(scene.display_name).is_not_empty()
		assert_int(scene.lines.size()).is_greater(1)
		for line in scene.lines:
			assert_str(line.text).is_not_empty()
		var stage_found := catalog.stages.any(
			func(stage: StageData) -> bool: return stage.id == scene.stage_id
		)
		assert_bool(stage_found).is_true()
	for chapter in catalog.chapters:
		for edge: Array in [[chapter.stages[0], false], [chapter.stages[-1], true]]:
			for stage in catalog.stages:
				save.cleared[stage.id] = true
			assert_object(Story.due(save, edge[0], edge[1], catalog)).is_not_null()


func test_a_scene_plays_once_and_opens_with_its_stage() -> void:
	var first := catalog.stages[0]
	var boss := catalog.chapters[0].stages[-1]
	assert_object(Story.due(save, boss, false, catalog)).is_null()
	assert_object(Story.due(save, boss, true, catalog)).is_null()
	var scene := Story.due(save, first, false, catalog)
	assert_bool(Story.mark_seen(save, scene)).is_true()
	assert_bool(Story.mark_seen(save, scene)).is_false()
	var copy := PlayerSave.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	assert_object(Story.due(copy, first, false, catalog)).is_null()
	save.cleared[boss.id] = true
	assert_object(Story.due(save, boss, true, catalog)).is_not_null()
