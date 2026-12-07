extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)


func _get(id: StringName) -> AchievementData:
	for achievement in catalog.achievements:
		if achievement.id == id:
			return achievement
	return null


func test_catalog_loads_achievements_in_stat_then_goal_order() -> void:
	assert_int(catalog.achievements.size()).is_greater_equal(20)
	for i in range(1, catalog.achievements.size()):
		var a := catalog.achievements[i - 1]
		var b := catalog.achievements[i]
		var goals := [Achievements.goal(catalog, a), Achievements.goal(catalog, b)]
		assert_bool(a.stat < b.stat or (a.stat == b.stat and goals[0] <= goals[1])).is_true()


func test_a_new_player_has_earned_nothing() -> void:
	assert_int(Achievements.earned_count(save, catalog)).is_equal(0)
	assert_array(Achievements.unseen(save, catalog)).is_empty()


func test_a_win_earns_first_blood_until_it_is_seen() -> void:
	StageFlow.resolve(save, catalog.stages[0], true, catalog, H.rng())
	var fresh := Achievements.unseen(save, catalog)
	assert_array(fresh).contains([_get(&"first_victory")])
	assert_dict(Notices.for_save(save, catalog)).contains_keys(["Index"])
	assert_bool(Achievements.mark_seen(save, catalog)).is_true()
	assert_array(Achievements.unseen(save, catalog)).is_empty()
	assert_bool(Achievements.mark_seen(save, catalog)).is_false()
	assert_dict(Notices.for_save(save, catalog)).not_contains_keys(["Index"])


func test_goal_zero_means_all_content() -> void:
	assert_int(Achievements.goal(catalog, _get(&"living_index"))).is_equal(catalog.troops.size())
	assert_int(Achievements.goal(catalog, _get(&"campaign_complete"))).is_equal(
		catalog.stages.size()
	)


func test_families_and_legendaries_follow_the_collection() -> void:
	var family: StringName = catalog.troops.values()[0].family
	for id: StringName in catalog.troops:
		if catalog.troops[id].family == family:
			Upgrades.add_troop(save, id, catalog.balance)
	var stat := AchievementData.Stat
	assert_int(Achievements.value(save, catalog, stat.FAMILIES_COMPLETE)).is_equal(1)
	var legends := save.troops.keys().filter(
		func(id: StringName) -> bool: return catalog.troops[id].rarity == &"legendary"
	)
	assert_int(Achievements.value(save, catalog, stat.LEGENDARIES_OWNED)).is_equal(legends.size())


func test_seen_ids_survive_a_save_round_trip() -> void:
	save.achievements_seen.append("first_victory")
	var loaded := PlayerSave.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	assert_array(loaded.achievements_seen).contains_exactly(["first_victory"])
	# Older saves without the key still load.
	var data := save.to_dict()
	data.erase("achievements_seen")
	assert_array(PlayerSave.from_dict(data).achievements_seen).is_empty()
