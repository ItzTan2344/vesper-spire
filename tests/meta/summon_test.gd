extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)


func test_x10_costs_1000_and_gives_10() -> void:
	var results := Summon.pull(save, catalog, 10, H.rng())
	assert_int(results.size()).is_equal(10)
	assert_int(save.crystals).is_equal(0)


func test_cant_pull_without_crystals() -> void:
	save.crystals = 99
	assert_array(Summon.pull(save, catalog, 1, H.rng())).is_empty()
	assert_int(save.crystals).is_equal(99)


func test_negative_pull_count_cannot_add_crystals() -> void:
	assert_array(Summon.pull(save, catalog, -1, H.rng())).is_empty()
	assert_int(save.crystals).is_equal(1000)


func test_pity_guarantees_a_legendary_on_the_50th() -> void:
	save.pity.standard = 49
	var results := Summon.pull(save, catalog, 1, H.rng())
	assert_str(results[0].troop.rarity).is_equal(&"legendary")
	assert_int(save.pity.standard).is_equal(0)


func test_x10_guarantees_legendary_and_counts_remaining_pulls() -> void:
	save.pity.standard = 47
	var results := Summon.pull(save, catalog, 10, H.rng(3))
	assert_str(results[2].troop.rarity).is_equal(&"legendary")
	assert_int(save.pity.standard).is_equal(7)


func test_rolled_legendary_resets_pity_during_x10() -> void:
	save.pity.standard = 47
	var results := Summon.pull(save, catalog, 10, H.rng())
	assert_str(results[-1].troop.rarity).is_equal(&"legendary")
	assert_int(save.pity.standard).is_equal(0)


func test_pool_never_gives_a_boss() -> void:
	save.crystals = 100 * 500
	var boss_ids := []
	for stage in catalog.stages:
		if stage.boss_troop:
			boss_ids.append(stage.boss_troop.id)
	for result in Summon.pull(save, catalog, 500, H.rng(3)):
		assert_bool(boss_ids.has(result.troop.id)).is_false()


func test_rates_roughly_match() -> void:
	var counts := {}
	var rng := H.rng(5)
	for i in 10000:
		var rarity := Summon.roll_rarity(catalog.banner, rng)
		counts[rarity] = counts.get(rarity, 0) + 1
	assert_int(counts[&"common"]).is_between(5700, 6300)
	assert_int(counts[&"rare"]).is_between(2700, 3300)
	assert_int(counts[&"epic"]).is_between(750, 1050)
	assert_int(counts.get(&"legendary", 0)).is_between(50, 160)


func test_pulls_are_recorded_in_banner_history() -> void:
	var results := Summon.pull(save, catalog, 10, H.rng())
	var entries: Array = save.history[String(catalog.banner.id)]
	assert_int(entries.size()).is_equal(10)
	assert_int(entries[0].n).is_equal(1)
	assert_int(entries[9].n).is_equal(10)
	assert_str(entries[9].troop).is_equal(String(results[9].troop.id))
	assert_str(entries[9].result).is_equal(results[9].result)


func test_history_keeps_the_last_100_and_keeps_counting() -> void:
	for i in PlayerSave.HISTORY_SIZE + 5:
		save.add_history(&"standard", &"cinder_ghoul", "dupe", 0)
	var entries: Array = save.history["standard"]
	assert_int(entries.size()).is_equal(PlayerSave.HISTORY_SIZE)
	assert_int(entries[0].n).is_equal(6)
	assert_int(entries[-1].n).is_equal(PlayerSave.HISTORY_SIZE + 5)


func test_focus_family_boosts_pull_rate() -> void:
	save.crystals = 100 * 800
	save.focus_family = &"hollowborn"
	var focused := 0
	for result in Summon.pull(save, catalog, 800, H.rng(9)):
		if result.troop.family == &"hollowborn":
			focused += 1
	# Uniform across the 8 Standard families is ~12.5% (100/800); 2x focus weight is ~22% (~177/800).
	assert_int(focused).is_greater(140)


func test_next_pull_rates_apply_focus_and_pity() -> void:
	var a := TroopData.new()
	a.id = &"a"
	a.rarity = &"common"
	a.family = &"focus"
	var b := TroopData.new()
	b.id = &"b"
	b.rarity = &"common"
	var c := TroopData.new()
	c.id = &"c"
	c.rarity = &"legendary"
	var banner := BannerData.new()
	banner.pool = [a, b, c]
	banner.rates = {&"common": 3.0, &"legendary": 1.0}
	banner.pity = 5
	banner.pity_rarity = &"legendary"
	assert_dict(Summon.next_pull_rates(banner, &"", 0)).is_equal(
		{&"a": 0.375, &"b": 0.375, &"c": 0.25}
	)
	assert_dict(Summon.next_pull_rates(banner, &"focus", 0)).is_equal(
		{&"a": 0.5, &"b": 0.25, &"c": 0.25}
	)
	assert_dict(Summon.next_pull_rates(banner, &"focus", 4)).is_equal(
		{&"a": 0.0, &"b": 0.0, &"c": 1.0}
	)
	banner.rates = {&"common": 0.0, &"legendary": 0.0}
	assert_str(Summon.roll_rarity(banner, H.rng())).is_equal(&"legendary")
	assert_dict(Summon.next_pull_rates(banner, &"focus", 0)).is_equal(
		{&"a": 0.0, &"b": 0.0, &"c": 1.0}
	)


func _featured() -> BannerData:
	var featured := catalog.banners.filter(
		func(b: BannerData) -> bool: return b.featured_family != &""
	)
	return featured[0]


func test_featured_banner_rates_up_its_family_and_ignores_focus() -> void:
	var banner := _featured()
	save.crystals = banner.cost * 400
	save.focus_family = &"hollowborn"
	var featured := 0
	for result in Summon.pull(save, catalog, 400, H.rng(4), banner):
		if result.troop.family == banner.featured_family:
			featured += 1
	# featured_share makes the featured family half of every rarity tier.
	assert_int(featured).is_between(160, 260)


func test_featured_share_holds_in_every_tier() -> void:
	for banner in catalog.banners:
		if banner.featured_family == &"":
			continue
		var odds := Summon.next_pull_rates(banner, banner.featured_family, 0)
		var tiers := {}
		for troop in banner.pool:
			if troop.family == banner.featured_family:
				tiers[troop.rarity] = tiers.get(troop.rarity, 0.0) + odds[troop.id]
		for rarity: StringName in banner.rates:
			assert_float(tiers[rarity]).is_equal_approx(
				banner.rates[rarity] * banner.featured_share, 0.0001
			)


func test_a_missed_featured_legendary_guarantees_the_next_one() -> void:
	var banner := _featured()
	var key := String(banner.id)
	var rng := H.rng(11)
	var due := false
	var misses := 0
	for i in 60:
		save.crystals = banner.cost
		save.pity[key] = banner.pity - 1
		var troop: TroopData = Summon.pull(save, catalog, 1, rng, banner)[0].troop
		var is_featured := troop.family == banner.featured_family
		if due:
			assert_bool(is_featured).is_true()
		due = not is_featured
		misses += int(due)
		assert_bool(save.featured_due[key]).is_equal(due)
	assert_int(misses).is_greater(0)


func test_featured_guarantee_shows_in_the_odds_and_survives_other_pulls() -> void:
	var banner := _featured()
	var key := String(banner.id)
	save.featured_due[key] = true
	var odds := Summon.next_pull_rates(banner, banner.featured_family, banner.pity - 1, true)
	var featured := 0.0
	for troop in banner.pool:
		if troop.family == banner.featured_family:
			featured += odds[troop.id]
	assert_float(featured).is_equal_approx(1.0, 0.0001)
	# A Standard Legendary leaves the featured banner's guarantee alone.
	save.pity.standard = catalog.banner.pity - 1
	Summon.pull(save, catalog, 1, H.rng())
	assert_dict(save.featured_due).is_equal({key: true})


func test_focus_on_a_family_outside_the_pool_is_no_rate_up() -> void:
	save.focus_family = _featured().featured_family
	assert_str(String(Summon.focus_of(catalog.banner, save))).is_empty()
	save.focus_family = &"hollowborn"
	assert_str(String(Summon.focus_of(catalog.banner, save))).is_equal("hollowborn")


func test_each_banner_keeps_its_own_pity() -> void:
	var banner := _featured()
	save.pity.standard = 30
	Summon.pull(save, catalog, 3, H.rng(), banner)
	assert_int(save.pity.standard).is_equal(30)
	assert_int(save.pity[String(banner.id)]).is_between(1, 3)


func test_featured_troops_are_not_in_the_standard_pool() -> void:
	for banner in catalog.banners:
		assert_bool(banner.pool.any(func(t: TroopData) -> bool: return t is BeastData)).is_false()
		if banner.featured_family == &"":
			continue
		var is_featured := func(t: TroopData) -> bool: return t.family == banner.featured_family
		var expected := 5 if banner.featured_family in [&"prism_wardens", &"anima"] else 7
		assert_bool(catalog.banner.pool.any(is_featured)).is_false()
		assert_int(banner.pool.filter(is_featured).size()).is_equal(expected)
		assert_int(banner.pool.size()).is_equal(catalog.banner.pool.size() + expected)
