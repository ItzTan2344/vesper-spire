extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")
const WEEK := 2900

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)


func test_each_week_brings_a_different_legendary_boss() -> void:
	var first := Trial.boss(catalog, WEEK)
	var second := Trial.boss(catalog, WEEK + 1)
	assert_str(first.rarity).is_equal("legendary")
	assert_object(second).is_not_same(first)
	assert_object(Trial.boss(catalog, WEEK)).is_same(first)


func test_the_boss_fights_alone_with_multiplied_hp() -> void:
	var stage := Trial.stage_for(catalog, WEEK)
	assert_int(stage.trial_week).is_equal(WEEK)
	assert_int(stage.enemies.size()).is_equal(4)
	assert_int(stage.enemies.count(null)).is_equal(3)
	var plain := Leveling.troop_at(stage.enemies[0], stage.level, catalog.balance)
	var boss: TroopData = StageFlow.enemy_team(stage, catalog.balance)[0]
	assert_int(boss.base_stats.hp).is_equal(
		roundi(plain.base_stats.hp * catalog.spire.trial_hp_mult)
	)
	assert_object(StageFlow.next_stage(save, stage, catalog)).is_null()


func test_a_trial_pays_nothing_and_counts_no_battle() -> void:
	var stage := Trial.stage_for(catalog, WEEK)
	var gained := StageFlow.resolve_fight(save, stage, false, catalog, H.rng())
	assert_int(gained.gold + gained.crystals + gained.xp_potions).is_equal(0)
	assert_int(save.battles_won + save.battles_lost).is_equal(0)


func test_score_is_the_damage_the_boss_took() -> void:
	var stage := Trial.stage_for(catalog, WEEK)
	var sim := BattleSim.new(
		StageFlow.player_team(save, catalog),
		StageFlow.enemy_team(stage, catalog.balance),
		3,
		catalog.balance
	)
	sim.run()
	var is_boss := func(unit: BattleUnit) -> bool: return unit.side == BattleSim.DEFENDER
	var boss: BattleUnit = sim.units.filter(is_boss)[0]
	var points := Trial.score(sim.units, sim.events)
	assert_int(points).is_greater(0)
	# Self-healing can only make the HP lost smaller than the damage taken.
	assert_int(points).is_greater_equal(boss.max_hp - boss.hp)
	assert_int(points).is_less_equal(boss.max_hp * 2)


func test_weekly_best_resets_but_the_record_stays() -> void:
	assert_bool(Trial.record(save, 500, WEEK)).is_true()
	assert_bool(Trial.record(save, 300, WEEK)).is_false()
	assert_int(Trial.best_this_week(save, WEEK)).is_equal(500)
	assert_int(Trial.best_this_week(save, WEEK + 1)).is_equal(0)
	assert_bool(Trial.record(save, 200, WEEK + 1)).is_true()
	assert_int(save.trial_best).is_equal(200)
	assert_int(save.trial_record).is_equal(500)
	var loaded := PlayerSave.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	assert_int(loaded.trial_record).is_equal(500)
	assert_int(loaded.trial_week).is_equal(WEEK + 1)


func test_weaknesses_follow_the_element_chart() -> void:
	var boss := Trial.boss(catalog, WEEK)
	for element in Trial.weaknesses(boss, catalog.balance):
		assert_float(catalog.balance.element_mult(element, boss.element)).is_greater(1.0)


func test_days_left_counts_down_to_the_next_week() -> void:
	assert_int(Trial.days_left(WEEK * 7)).is_equal(7)
	assert_int(Trial.days_left(WEEK * 7 + 6)).is_equal(1)


func test_the_spire_tile_flags_an_unchallenged_colossus() -> void:
	assert_dict(Notices.for_save(save, catalog)).not_contains_keys(["The Spire"])
	save.cleared[catalog.spire.unlock_stage.id] = true
	assert_dict(Notices.for_save(save, catalog)).contains_keys(["The Spire"])
	Trial.record(save, 10)
	assert_dict(Notices.for_save(save, catalog)).not_contains_keys(["The Spire"])


func test_rotation_follows_text_order() -> void:
	var ids: Array[String] = []
	for troop: TroopData in catalog.troops.values():
		if troop.rarity == &"legendary" and not troop.summons_beasts():
			ids.append(String(troop.id))
	ids.sort()
	for week in ids.size():
		assert_str(Trial.boss(catalog, week).id).is_equal(ids[week])
