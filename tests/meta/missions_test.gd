extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")
const DAY := 20000

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)
	Missions.sync(save, DAY)


func _mission(kind: MissionData.Kind) -> MissionData:
	for mission in catalog.missions:
		if mission.kind == kind:
			return mission
	return null


func test_a_day_offers_the_same_distinct_missions_every_time() -> void:
	var a := Missions.for_day(save, catalog, DAY)
	var b := Missions.for_day(save, catalog, DAY)
	assert_int(a.size()).is_equal(catalog.balance.daily_count)
	assert_array(a).is_equal(b)
	assert_int(a.filter(func(m: MissionData) -> bool: return a.count(m) > 1).size()).is_equal(0)


func test_spire_missions_wait_for_the_spire() -> void:
	for day in range(DAY, DAY + 60):
		for mission in Missions.for_day(save, catalog, day):
			assert_int(mission.kind).is_not_equal(MissionData.Kind.SPIRE_FLOORS)


func test_progress_counts_only_what_happened_today() -> void:
	var win := _mission(MissionData.Kind.WIN_BATTLES)
	save.battles_won = 50
	Missions.sync(save, DAY + 1)
	assert_int(Missions.progress(save, win)).is_equal(0)
	save.battles_won += win.target
	assert_bool(Missions.is_done(save, win)).is_true()


func test_claiming_pays_once() -> void:
	var summon := _mission(MissionData.Kind.SUMMON)
	for day in range(DAY, DAY + 60):
		if Missions.for_day(save, catalog, day).has(summon):
			Missions.sync(save, day)
			break
	assert_bool(Missions.claim(save, summon, catalog)).is_false()
	save.total_pulls += summon.target
	var crystals := save.crystals
	assert_bool(Missions.claim(save, summon, catalog)).is_true()
	assert_int(save.crystals).is_equal(crystals + summon.crystals)
	assert_bool(Missions.claim(save, summon, catalog)).is_false()


func test_completed_unoffered_mission_cannot_pay() -> void:
	var locked := _mission(MissionData.Kind.SPIRE_FLOORS)
	save.spire_best = locked.target
	var before := save.crystals
	assert_bool(Missions.is_done(save, locked)).is_true()
	assert_bool(Missions.claim(save, locked, catalog)).is_false()
	assert_int(save.crystals).is_equal(before)
	assert_array(save.daily_claimed).is_empty()


func test_new_troops_do_not_count_as_level_ups() -> void:
	var levels := _mission(MissionData.Kind.LEVEL_UP)
	Upgrades.add_troop(save, &"cinder_ghoul", catalog.balance)
	for id: StringName in catalog.troops:
		Upgrades.add_troop(save, id, catalog.balance)
	assert_int(Missions.progress(save, levels)).is_equal(0)


func test_bonus_needs_every_mission_collected() -> void:
	assert_bool(Missions.can_claim_bonus(save, catalog, DAY)).is_false()
	for mission in Missions.for_day(save, catalog, DAY):
		save.crystals += 0
		save.daily_claimed.append(String(mission.id))
	var crystals := save.crystals
	assert_bool(Missions.claim_bonus(save, catalog, DAY)).is_true()
	assert_int(save.crystals).is_equal(crystals + catalog.balance.daily_bonus_crystals)
	assert_bool(Missions.claim_bonus(save, catalog, DAY)).is_false()


func test_a_new_day_resets_claims() -> void:
	save.daily_claimed = ["win_three"]
	save.daily_bonus = true
	assert_bool(Missions.sync(save, DAY)).is_false()
	assert_bool(Missions.sync(save, DAY + 1)).is_true()
	assert_array(save.daily_claimed).is_empty()
	assert_bool(save.daily_bonus).is_false()


func test_daily_state_round_trips_and_old_saves_load() -> void:
	save.daily_claimed = ["win_three"]
	save.daily_bonus = true
	var loaded := PlayerSave.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	assert_int(loaded.daily_day).is_equal(DAY)
	assert_array(loaded.daily_claimed).is_equal(["win_three"])
	assert_bool(loaded.daily_bonus).is_true()
	assert_dict(loaded.daily_base).is_equal(save.daily_base)
	var old := save.to_dict()
	for key in ["daily_day", "daily_base", "daily_claimed", "daily_bonus", "daily_shard_wins"]:
		old.erase(key)
	assert_int(PlayerSave.from_dict(old).daily_day).is_equal(0)


func test_shards_stop_after_the_daily_wins_and_return_the_next_day() -> void:
	var stage := catalog.stages[3]
	var limit := catalog.balance.shard_wins_per_day
	Missions.sync(save, DAY)
	var totals := StageReward.new()
	for i in limit:
		totals.add(StageFlow.resolve(save, stage, true, catalog, H.rng()))
	assert_int(totals.troop_shards).is_equal(stage.troop_shards * limit)
	assert_int(totals.universal_shards).is_equal(stage.universal_shards * limit)
	assert_int(StageFlow.shard_wins_left(save, stage, catalog.balance)).is_equal(0)

	save = PlayerSave.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	var over := StageFlow.resolve(save, stage, true, catalog, H.rng())
	assert_int(over.troop_shards + over.universal_shards).is_equal(0)
	assert_int(over.gold).is_equal(stage.gold)
	assert_int(save.universal_shards).is_equal(stage.universal_shards * limit)

	Missions.sync(save, DAY + 1)
	var fresh := StageFlow.resolve(save, stage, true, catalog, H.rng())
	assert_int(fresh.troop_shards).is_equal(stage.troop_shards)


func test_claim_all_collects_every_ready_mission_and_bonus() -> void:
	var todays := Missions.for_day(save, catalog, DAY)
	# Satisfy every counter so all daily missions are complete.
	save.battles_won += 20
	save.battles_lost += 20
	save.total_pulls += 20
	save.spire_best += 20
	for id: StringName in save.troops:
		save.troops[id].level += 20
	var crystals_before := save.crystals
	var claimed := Missions.claim_all(save, catalog, DAY)
	assert_int(claimed).is_equal(todays.size() + 1)
	assert_bool(save.daily_bonus).is_true()
	assert_int(save.crystals).is_greater(crystals_before)
	assert_int(Missions.claim_all(save, catalog, DAY)).is_equal(0)
