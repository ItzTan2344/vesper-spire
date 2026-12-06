extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)
	save.crystals = 0
	save.gold = 0
	save.xp_potions = 0


func test_nothing_to_do_gives_no_notices() -> void:
	# Every owned troop is on the team, so an empty slot has nobody to take it.
	assert_dict(Notices.for_save(save, catalog)).is_empty()


func test_summon_counts_affordable_pulls() -> void:
	save.crystals = catalog.banner.cost * 3 + 1
	var notice: Dictionary = Notices.for_save(save, catalog)["Summon"]
	assert_int(notice.count).is_equal(3)
	assert_array(notice.lines).is_equal(["3 pulls affordable"])


func test_troops_lists_star_ups_and_team_level_ups() -> void:
	var id: StringName = save.team.filter(func(t: StringName) -> bool: return t != &"")[0]
	save.troops[id].dupes = 1
	save.gold = 100000
	save.xp_potions = 1000
	var notice: Dictionary = Notices.for_save(save, catalog)["Troops"]
	var name: String = catalog.troops[id].display_name
	# Rich enough that every team member can level up; each troop counts once.
	assert_int(notice.count).is_equal(PlayerSave.TEAM_SIZE - save.team.count(&""))
	assert_array(notice.lines).contains(["%s can star up" % name, "%s can level up" % name])


func test_team_flags_empty_slots_only_with_spare_troops() -> void:
	var id: StringName = save.team.filter(func(t: StringName) -> bool: return t != &"")[0]
	save.set_team_slot(save.team.find(id), &"")
	var empty := save.team.count(&"")
	var notices := Notices.for_save(save, catalog)
	assert_int(notices["Team"].count).is_equal(empty)
	assert_array(notices["Team"].lines).is_equal(
		["%d empty slot%s to fill" % [empty, "" if empty == 1 else "s"]]
	)
	for owned: StringName in save.troops.keys():
		if not save.team.has(owned):
			save.troops.erase(owned)
	assert_bool(Notices.for_save(save, catalog).has("Team")).is_false()


func test_rival_duels_badge_counts_open_rivals() -> void:
	for stage in catalog.stages.slice(0, catalog.balance.duel_unlock_cleared):
		save.cleared[stage.id] = true
	Duel.sync(save, 1)
	var notice: Dictionary = Notices.for_save(save, catalog)["Rival Duels"]
	assert_int(notice.count).is_equal(mini(catalog.balance.duel_attempts, Duel.SLOTS))
	save.duel_used = catalog.balance.duel_attempts
	assert_bool(Notices.for_save(save, catalog).has("Rival Duels")).is_false()
