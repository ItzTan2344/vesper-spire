extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)


func _row(label: String) -> String:
	for row: Array in Records.rows(save, catalog):
		if row[0] == label:
			return row[1]
	return "<missing>"


func test_stage_battles_count_wins_and_losses() -> void:
	var stage: StageData = catalog.stages[0]
	StageFlow.resolve(save, stage, true, catalog, H.rng())
	StageFlow.resolve(save, stage, true, catalog, H.rng())
	StageFlow.resolve(save, stage, false, catalog, H.rng())
	assert_int(save.battles_won).is_equal(2)
	assert_int(save.battles_lost).is_equal(1)
	assert_str(_row("Win rate")).is_equal("67%")


func test_summons_count_every_pull_but_not_refused_ones() -> void:
	save.crystals = catalog.banner.cost * 11
	Summon.pull(save, catalog, 10, H.rng())
	Summon.pull(save, catalog, 1, H.rng())
	Summon.pull(save, catalog, 1, H.rng())
	assert_int(save.total_pulls).is_equal(11)
	assert_str(_row("Summons")).is_equal("11")


func test_rows_for_a_new_player() -> void:
	assert_str(_row("Win rate")).is_equal("—")
	assert_str(_row("Troops collected")).is_equal("3 / %d" % catalog.troops.size())
	assert_str(_row("Stages cleared")).is_equal("0 / %d" % catalog.stages.size())
	assert_str(_row("Highest level")).ends_with("(Lv 1)")


func test_records_survive_a_save_and_older_saves_start_at_zero() -> void:
	save.battles_won = 4
	save.battles_lost = 2
	save.total_pulls = 30
	var data: Dictionary = JSON.parse_string(JSON.stringify(save.to_dict()))
	var loaded := PlayerSave.from_dict(data)
	assert_int(loaded.battles_won).is_equal(4)
	assert_int(loaded.battles_lost).is_equal(2)
	assert_int(loaded.total_pulls).is_equal(30)
	for key in ["battles_won", "battles_lost", "total_pulls"]:
		data.erase(key)
	var older := PlayerSave.from_dict(data)
	assert_object(older).is_not_null()
	assert_int(older.battles_won + older.battles_lost + older.total_pulls).is_equal(0)
	assert_object(PlayerSave.from_dict({"battles_won": -1})).is_null()
