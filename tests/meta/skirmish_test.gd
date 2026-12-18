extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)


func test_simulate_returns_deterministic_win_rate_and_rounds() -> void:
	var enemies := Skirmish.mirror_ids(save)
	var first := Skirmish.simulate(save, enemies, 1, &"", catalog, 10, 5)
	var second := Skirmish.simulate(save, enemies, 1, &"", catalog, 10, 5)
	assert_int(first.fights).is_equal(10)
	assert_int(first.wins).is_equal(second.wins)
	assert_float(first.avg_rounds).is_greater(0.0)


func test_build_entry_produces_valid_skirmish_replay_bundle() -> void:
	var enemies := Skirmish.random_ids(catalog, H.rng())
	var omen_id: StringName = catalog.omens.keys()[0]
	var entry := Skirmish.build_entry(save, enemies, 12, omen_id, 99, catalog)
	assert_bool(BattleHistory.is_valid_entry(entry)).is_true()
	assert_str(String(entry.mode)).is_equal("skirmish")
	var bundle := BattleHistory.build_replay(entry, catalog)
	assert_bool(bundle.is_empty()).is_false()
	assert_object(bundle.stage.omen).is_not_null()
	assert_int(bundle.seed).is_equal(99)
