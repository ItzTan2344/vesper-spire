extends GdUnitTestSuite

const F := preload("res://tests/battle/troop_factory.gd")


func test_level_1_keeps_base_stats() -> void:
	var base := F.troop(&"a", 100, 200, 1000).base_stats
	base.def = 50
	var result := Leveling.stats_at(base, 1, 0.05)
	assert_int(result.hp).is_equal(1000)
	assert_int(result.atk).is_equal(200)
	assert_int(result.def).is_equal(50)


func test_hp_atk_def_scale_and_the_rest_dont() -> void:
	var base := F.troop(&"a", 100, 200, 1000).base_stats
	base.def = 50
	base.crit_rate = 0.15
	var result := Leveling.stats_at(base, 30, 0.05)
	# 1 + 0.05 × 29 = 2.45
	assert_int(result.hp).is_equal(2450)
	assert_int(result.atk).is_equal(490)
	assert_int(result.def).is_equal(123)
	assert_int(result.spd).is_equal(100)
	assert_float(result.crit_rate).is_equal(0.15)
	assert_float(result.crit_dmg).is_equal(1.5)


func test_troop_at_copies_and_leaves_the_original_alone() -> void:
	var balance := BalanceData.new()
	balance.growth = 0.1
	var troop := F.troop(&"a", 100, 100, 1000)
	var leveled := Leveling.troop_at(troop, 11, balance)
	assert_int(leveled.base_stats.hp).is_equal(2000)
	assert_int(troop.base_stats.hp).is_equal(1000)
	assert_object(leveled.basic).is_same(troop.basic)
	assert_str(leveled.id).is_equal(&"a")


func test_team_at_keeps_empty_slots() -> void:
	var balance := BalanceData.new()
	balance.growth = 0.1
	var team := F.team([F.troop(&"a"), null, null, F.troop(&"b")])
	var result := Leveling.team_at(team, 2, balance)
	assert_int(result.size()).is_equal(4)
	assert_object(result[1]).is_null()
	assert_int(result[3].base_stats.hp).is_equal(1100)
