extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")
const ID := &"cinder_ghoul"

var catalog: Catalog
var balance: BalanceData
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	balance = catalog.balance
	save = H.new_save(catalog)


func test_enhancing_gear_spends_gold_by_tier_and_level_up_to_a_cap() -> void:
	var uid := save.add_gear(&"weapon_t2")
	var tier: int = catalog.gear[&"weapon_t2"].tier
	save.gold = 100000
	assert_int(Upgrades.gear_cost(save, uid, catalog)).is_equal(balance.gear_enhance_gold * tier)
	assert_bool(Upgrades.enhance_gear(save, uid, catalog)).is_true()
	assert_int(save.gold).is_equal(100000 - balance.gear_enhance_gold * tier)
	assert_int(Upgrades.gear_cost(save, uid, catalog)).is_equal(
		balance.gear_enhance_gold * tier * 2
	)
	for _i in balance.gear_max_level:
		Upgrades.enhance_gear(save, uid, catalog)
	assert_int(Upgrades.gear_level(save, uid)).is_equal(balance.gear_max_level)
	assert_int(Upgrades.gear_cost(save, uid, catalog)).is_equal(-1)
	assert_bool(Upgrades.enhance_gear(save, uid, catalog)).is_false()


func test_enhancing_needs_the_gold() -> void:
	var uid := save.add_gear(&"weapon_t1")
	save.gold = 0
	assert_bool(Upgrades.enhance_gear(save, uid, catalog)).is_false()
	assert_int(Upgrades.gear_level(save, uid)).is_equal(0)


func test_enhanced_gear_raises_the_wearers_battle_stats_and_follows_the_piece() -> void:
	var uid := save.add_gear(&"weapon_t1")
	Upgrades.equip(save, ID, uid, catalog)
	var plain := StageFlow.owned_troop(save, ID, catalog).base_stats.atk
	save.gold = 100000
	Upgrades.enhance_gear(save, uid, catalog)
	var piece_atk: int = catalog.gear[&"weapon_t1"].stats.atk
	var boosted := StageFlow.owned_troop(save, ID, catalog).base_stats.atk
	assert_int(boosted - plain).is_equal(roundi(piece_atk * balance.gear_bonus_per_level))
	# The catalog piece itself is never changed.
	assert_int(catalog.gear[&"weapon_t1"].stats.atk).is_equal(piece_atk)
	Upgrades.equip(save, &"mist_initiate", uid, catalog)
	assert_int(Upgrades.gear_level(save, uid)).is_equal(1)


func test_gear_levels_round_trip_through_the_save() -> void:
	var uid := save.add_gear(&"armor_t1")
	save.gold = 100000
	Upgrades.enhance_gear(save, uid, catalog)
	var loaded := PlayerSave.from_dict(save.to_dict())
	assert_int(Upgrades.gear_level(loaded, uid)).is_equal(1)
	var bad := save.to_dict()
	bad["gear_levels"] = {"999": 2}
	assert_object(PlayerSave.from_dict(bad)).is_null()
	var old := save.to_dict()
	old.erase("gear_levels")
	assert_int(Upgrades.gear_level(PlayerSave.from_dict(old), uid)).is_equal(0)
