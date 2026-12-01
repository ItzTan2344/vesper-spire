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


func _owned() -> PlayerSave.OwnedTroop:
	return save.troops[ID]


func test_level_up_spends_potions_and_gold() -> void:
	save.xp_potions = 10
	save.gold = 1000
	var cost := Upgrades.level_cost(1, balance)
	assert_bool(Upgrades.level_up(save, ID, balance)).is_true()
	assert_int(_owned().level).is_equal(2)
	assert_int(save.xp_potions).is_equal(10 - cost.potions)
	assert_int(save.gold).is_equal(1000 - balance.level_gold)


func test_missing_troop_actions_leave_save_unchanged() -> void:
	var before := save.to_dict()
	assert_bool(Upgrades.can_level_up(save, &"missing", balance)).is_false()
	assert_bool(Upgrades.level_up(save, &"missing", balance)).is_false()
	assert_bool(Upgrades.star_up(save, &"missing", balance)).is_false()
	Upgrades.unequip(save, &"missing", &"weapon")
	assert_dict(save.to_dict()).is_equal(before)


func test_level_cost_rises_with_level() -> void:
	@warning_ignore("integer_division")
	var expected_potions := balance.level_potions_base + 25 / balance.level_potions_step
	assert_dict(Upgrades.level_cost(25, balance)).is_equal(
		{"potions": expected_potions, "gold": 25 * balance.level_gold}
	)


func test_level_up_stops_at_the_star_cap() -> void:
	save.xp_potions = 1000
	save.gold = 1000000
	while Upgrades.level_up(save, ID, balance):
		pass
	assert_int(_owned().level).is_equal(10)
	_owned().stars = 1
	assert_bool(Upgrades.level_up(save, ID, balance)).is_true()


func test_level_up_fails_without_resources() -> void:
	save.xp_potions = 0
	assert_bool(Upgrades.level_up(save, ID, balance)).is_false()
	assert_int(_owned().level).is_equal(1)


func test_duplicates_then_crystals_once_every_star_is_covered() -> void:
	assert_str(Upgrades.add_troop(save, ID, balance)).is_equal("dupe")
	var every_star := 0
	for cost in balance.star_costs:
		every_star += cost
	_owned().dupes = every_star  # Covers every star-up.
	var crystals := save.crystals
	assert_str(Upgrades.add_troop(save, ID, balance)).is_equal("crystals")
	assert_int(save.crystals).is_equal(crystals + balance.spare_dupe_crystals)
	assert_int(_owned().dupes).is_equal(every_star)


func test_star_up_spends_dupes_then_universal_shards() -> void:
	_owned().stars = 3  # Next star costs 2.
	_owned().dupes = 1
	save.universal_shards = 0
	assert_bool(Upgrades.star_up(save, ID, balance)).is_false()
	save.universal_shards = 5
	assert_dict(Upgrades.star_cost(_owned(), balance)).is_equal({"dupes": 1, "shards": 1})
	assert_bool(Upgrades.star_up(save, ID, balance)).is_true()
	assert_int(_owned().stars).is_equal(4)
	assert_int(_owned().dupes).is_equal(0)
	assert_int(save.universal_shards).is_equal(4)


func test_no_star_up_past_max() -> void:
	_owned().stars = balance.max_stars
	_owned().dupes = 5
	assert_bool(Upgrades.star_up(save, ID, balance)).is_false()


func test_boss_shards_convert_at_configured_rate() -> void:
	Upgrades.add_boss_shards(save, ID, 2 * balance.boss_shards_per_dupe + 20, balance)
	assert_int(_owned().dupes).is_equal(2)
	assert_int(_owned().boss_shards).is_equal(20)


func test_large_stored_shard_balance_converts_in_one_award() -> void:
	_owned().stars = balance.max_stars - 1
	var room := balance.star_costs[_owned().stars]
	var copies := 1000000000
	_owned().boss_shards = copies * balance.boss_shards_per_dupe - 1
	var crystals := save.crystals
	Upgrades.add_boss_shards(save, ID, 2, balance)
	assert_int(_owned().boss_shards).is_equal(1)
	assert_int(_owned().dupes).is_equal(room)
	assert_int(save.crystals).is_equal(crystals + (copies - room) * balance.spare_dupe_crystals)


func test_skill_up_to_max() -> void:
	save.gold = 100000
	for i in 10:
		Upgrades.skill_up(save, ID, 1, catalog)
	assert_int(_owned().skill_levels[1]).is_equal(5)
	assert_int(_owned().skill_levels[0]).is_equal(1)
	assert_int(save.gold).is_equal(100000 - balance.skill_gold * (1 + 2 + 3 + 4))


func test_status_only_skill_cannot_spend_gold_on_an_upgrade() -> void:
	var id := &"hierophant_vael"
	Upgrades.add_troop(save, id, balance)
	save.gold = 1000
	assert_bool(Upgrades.skill_up(save, id, 1, catalog)).is_false()
	assert_array(save.troops[id].skill_levels).is_equal([1, 1])
	assert_int(save.gold).is_equal(1000)


func test_negative_skill_index_does_not_upgrade_the_last_skill() -> void:
	save.gold = 1000
	assert_bool(Upgrades.skill_up(save, ID, -1, catalog)).is_false()
	assert_array(_owned().skill_levels).is_equal([1, 1])
	assert_int(save.gold).is_equal(1000)


func test_equip_moves_a_copy_between_troops() -> void:
	var uid := save.add_gear(&"armor_t1")
	assert_bool(Upgrades.equip(save, ID, uid, catalog)).is_true()
	assert_bool(Upgrades.equip(save, &"mist_initiate", uid, catalog)).is_true()
	assert_dict(_owned().gear).is_empty()
	assert_int(save.troops[&"mist_initiate"].gear[&"armor"]).is_equal(uid)
	assert_str(save.gear_owner(uid)).is_equal(&"mist_initiate")


func test_equip_replaces_the_same_slot() -> void:
	var first := save.add_gear(&"weapon_t1")
	var second := save.add_gear(&"weapon_t2")
	Upgrades.equip(save, ID, first, catalog)
	Upgrades.equip(save, ID, second, catalog)
	assert_dict(_owned().gear).is_equal({&"weapon": second})
	assert_str(save.gear_owner(first)).is_equal(&"")


func test_level_up_many_stops_at_budget_or_cap() -> void:
	save.gold = 99999
	save.xp_potions = 99999
	assert_int(Upgrades.level_up_many(save, ID, 5, balance)).is_equal(5)
	assert_int(_owned().level).is_equal(6)
	var cap := Upgrades.level_cap(_owned(), balance)
	assert_int(Upgrades.level_up_many(save, ID, -1, balance)).is_equal(cap - 6)
	assert_int(_owned().level).is_equal(cap)
	assert_int(Upgrades.level_up_many(save, ID, 5, balance)).is_equal(0)
