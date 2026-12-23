extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)
	Ascent.start(save, 7)


func _win(floor_number: int) -> StageReward:
	save.ascent_floor = floor_number
	return Ascent.resolve(save, Ascent.stage(save, catalog), true, catalog)


func test_a_win_climbs_and_pays_crystals_only_for_new_best_floors() -> void:
	var crystals := save.crystals
	var first := _win(1)
	assert_int(save.ascent_floor).is_equal(2)
	assert_int(save.ascent_best).is_equal(1)
	assert_int(save.crystals).is_equal(crystals + catalog.spire.first_clear_crystals)
	assert_bool(first.first_clear).is_true()
	assert_int(save.spire_best).is_equal(0)
	var again := _win(1)
	assert_bool(again.first_clear).is_false()
	assert_int(again.crystals).is_equal(0)


func test_every_third_floor_offers_distinct_unowned_boons() -> void:
	_win(1)
	assert_bool(Ascent.has_offer(save)).is_false()
	_win(catalog.spire.boon_every)
	var offered := Ascent.offer(save, catalog)
	assert_int(offered.size()).is_equal(catalog.spire.boon_choices)
	var picked := offered[0].id
	assert_bool(Ascent.pick(save, picked)).is_true()
	assert_bool(Ascent.has_offer(save)).is_false()
	assert_bool(Ascent.pick(save, picked)).is_false()
	_win(catalog.spire.boon_every * 2)
	for boon in Ascent.offer(save, catalog):
		assert_bool(boon.id == picked).is_false()


func test_a_defeat_ends_the_run_but_keeps_the_record() -> void:
	_win(1)
	save.ascent_floor = 2
	Ascent.resolve(save, Ascent.stage(save, catalog), false, catalog)
	assert_bool(Ascent.is_running(save)).is_false()
	assert_int(save.ascent_best).is_equal(1)
	assert_array(save.ascent_boons).is_empty()


func test_boons_make_the_team_stronger_in_the_sim() -> void:
	var stage := Spire.stage_for(1, catalog)
	var plain := BattleSim.new(
		StageFlow.player_team(save, catalog), StageFlow.enemy_team(stage, catalog.balance), 1
	)
	var ember: BoonData
	for boon in catalog.boons:
		if boon.id == &"ember_heart":
			ember = boon
	var boosted := BattleSim.new(
		StageFlow.player_team(save, catalog),
		StageFlow.enemy_team(stage, catalog.balance),
		1,
		null,
		null,
		[] as Array[AffixData],
		ember.bonuses
	)
	assert_float(boosted.units[0].atk_pct).is_equal(0.25)
	assert_float(plain.units[0].atk_pct).is_equal(0.0)
	assert_float(boosted.units[-1].atk_pct).is_equal(plain.units[-1].atk_pct)


func test_the_ascent_stage_carries_chosen_boons() -> void:
	save.ascent_boons = ["ember_heart", "warlords_banner"]
	var stage := Ascent.stage(save, catalog)
	assert_bool(stage.ascent).is_true()
	assert_int(stage.boons.size()).is_equal(3)


func test_run_state_round_trips_and_old_saves_load() -> void:
	save.ascent_boons = ["ember_heart"]
	save.ascent_offer = ["duelist", "keen_eye"]
	save.ascent_best = 9
	var loaded := PlayerSave.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	assert_int(loaded.ascent_floor).is_equal(1)
	assert_int(loaded.ascent_seed).is_equal(7)
	assert_int(loaded.ascent_best).is_equal(9)
	assert_array(loaded.ascent_boons).is_equal(["ember_heart"])
	assert_array(loaded.ascent_offer).is_equal(["duelist", "keen_eye"])
	var old := save.to_dict()
	for key in ["ascent_floor", "ascent_boons", "ascent_offer", "ascent_seed", "ascent_best"]:
		old.erase(key)
	assert_bool(Ascent.is_running(PlayerSave.from_dict(old))).is_false()


func test_the_weekly_bonus_pays_once_per_week_at_the_weekly_floor() -> void:
	var data := catalog.spire
	save.ascent_floor = data.weekly_floor - 1
	var before := save.crystals
	Ascent.resolve(save, Ascent.stage(save, catalog), true, catalog, 5)
	assert_int(save.crystals - before).is_equal(data.first_clear_crystals)
	var crystals := save.crystals
	var at_floor := _win_in_week(data.weekly_floor, 5)
	assert_int(at_floor.crystals).is_equal(data.first_clear_crystals + data.weekly_crystals)
	assert_bool(Ascent.weekly_paid(save, 5)).is_true()
	assert_int(save.crystals).is_equal(crystals + at_floor.crystals)
	assert_int(_win_in_week(data.weekly_floor + 1, 5).crystals).is_equal(data.first_clear_crystals)
	assert_int(_win_in_week(data.weekly_floor + 2, 6).crystals).is_equal(
		data.first_clear_crystals + data.weekly_crystals
	)


func _win_in_week(floor_number: int, week: int) -> StageReward:
	save.ascent_floor = floor_number
	return Ascent.resolve(save, Ascent.stage(save, catalog), true, catalog, week)


func test_rarer_boons_are_offered_less_often() -> void:
	var counts := {&"common": 0, &"rare": 0, &"epic": 0}
	for run_seed in 300:
		save.ascent_seed = run_seed
		save.ascent_boons = []
		_win(catalog.spire.boon_every)
		for boon in Ascent.offer(save, catalog):
			counts[boon.rarity] += 1
	assert_int(counts[&"common"]).is_greater(counts[&"rare"])
	assert_int(counts[&"rare"]).is_greater(counts[&"epic"])
	assert_int(counts[&"epic"]).is_greater(0)


func test_the_dark_stair_is_harder_and_earns_a_boon_at_once() -> void:
	save.ascent_floor = 1
	var main := Ascent.stage(save, catalog)
	var dark := Ascent.stage(save, catalog, true)
	assert_int(dark.level).is_equal(main.level + catalog.spire.dark_level_bonus)
	assert_int(dark.gold).is_equal(main.gold)
	Ascent.resolve(save, dark, true, catalog)
	assert_int(save.ascent_floor).is_equal(2)
	assert_int(Ascent.offer(save, catalog).size()).is_equal(catalog.spire.boon_choices)
	for floor_number: int in [2, 3, 10]:
		save.ascent_floor = floor_number
		assert_bool(Ascent.stage(save, catalog, true).dark_stair).is_false()
