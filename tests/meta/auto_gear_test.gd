extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")

var catalog: Catalog
var save: PlayerSave
var front: StringName
var back: StringName


func before_test() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)
	front = save.team[0]
	back = save.team[3]


func test_the_strongest_troop_gets_the_best_tier_and_sets_stay_together() -> void:
	save.troops[back].level = 10
	for id: StringName in [&"weapon_t1", &"weapon_t3", &"armor_t3", &"armor_t1", &"charm_t3"]:
		save.add_gear(id)
	assert_int(Upgrades.auto_gear(save, catalog)).is_equal(5)
	var top: Dictionary = save.troops[back].gear
	for slot: StringName in top:
		assert_int(catalog.gear[save.gear[top[slot]]].tier).is_equal(3)
	assert_int(top.size()).is_equal(3)
	var second: Dictionary = save.troops[front].gear
	assert_int(second.size()).is_equal(2)


func test_enhancement_breaks_ties_and_a_second_run_changes_nothing() -> void:
	var plain := save.add_gear(&"weapon_t2")
	var enhanced := save.add_gear(&"weapon_t2")
	save.gear_levels[enhanced] = 3
	save.troops[front].level = 5
	Upgrades.auto_gear(save, catalog)
	assert_int(save.troops[front].gear[&"weapon"]).is_equal(enhanced)
	assert_str(save.gear_owner(plain)).is_not_empty()
	assert_str(save.gear_owner(plain)).is_not_equal(front)
	assert_int(Upgrades.auto_gear(save, catalog)).is_equal(0)


func test_benched_troops_keep_their_gear() -> void:
	var unowned := func(id: StringName) -> bool: return not save.troops.has(id)
	var bench: StringName = catalog.troops.keys().filter(unowned)[0]
	Upgrades.add_troop(save, bench, catalog.balance)
	var uid := save.add_gear(&"weapon_t4")
	Upgrades.equip(save, bench, uid, catalog)
	Upgrades.auto_gear(save, catalog)
	assert_str(save.gear_owner(uid)).is_equal(bench)


func test_a_troop_that_loses_a_piece_counts_as_a_change() -> void:
	var uid := save.add_gear(&"armor_t1")
	Upgrades.equip(save, front, uid, catalog)
	save.troops[back].level = 9
	assert_int(Upgrades.auto_gear(save, catalog)).is_equal(2)
	assert_str(save.gear_owner(uid)).is_equal(back)
	assert_dict(save.troops[front].gear).is_empty()
