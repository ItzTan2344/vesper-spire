extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)


func _own_everything() -> void:
	for id: StringName in catalog.troops:
		if not save.troops.has(id):
			Upgrades.add_troop(save, id, catalog.balance)


func test_suggestion_is_never_worse_than_the_current_team() -> void:
	_own_everything()
	var stage := catalog.stages[9]
	var started := Time.get_ticks_msec()
	var result := TeamAdvisor.suggest(save, stage, catalog)
	print("suggest took %d ms" % (Time.get_ticks_msec() - started))
	assert_int(result.team.size()).is_equal(PlayerSave.TEAM_SIZE)
	assert_float(result.chance).is_greater_equal(result.current)
	for id: StringName in result.team:
		assert_bool(save.troops.has(id)).is_true()


func test_a_small_collection_fields_everyone() -> void:
	var result := TeamAdvisor.suggest(save, catalog.stages[0], catalog)
	assert_int(result.team.size()).is_equal(save.troops.size())


func test_suggest_leaves_the_save_alone() -> void:
	_own_everything()
	var before := save.team.duplicate()
	TeamAdvisor.suggest(save, catalog.stages[4], catalog)
	assert_array(save.team).is_equal(before)
