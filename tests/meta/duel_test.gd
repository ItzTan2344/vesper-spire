extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")
const DAY := 20000

var catalog: Catalog
var save: PlayerSave
var balance: BalanceData


func before_test() -> void:
	catalog = Catalog.load_default()
	balance = catalog.balance
	save = H.new_save(catalog)
	for stage in catalog.stages.slice(0, balance.duel_unlock_cleared):
		save.cleared[stage.id] = true
	for owned: PlayerSave.OwnedTroop in save.troops.values():
		owned.level = 10
	Duel.sync(save, DAY)


func test_the_duels_wait_for_a_few_cleared_stages() -> void:
	var fresh := H.new_save(catalog)
	assert_bool(Duel.is_unlocked(fresh, balance)).is_false()
	assert_bool(Duel.can_fight(fresh, 1, balance)).is_false()
	assert_bool(Duel.is_unlocked(save, balance)).is_true()


func test_a_day_gives_the_same_five_rivals_each_stronger() -> void:
	var a := Duel.rivals(save, catalog, DAY)
	var b := Duel.rivals(save, catalog, DAY)
	assert_int(a.size()).is_equal(Duel.SLOTS)
	for slot in Duel.SLOTS:
		assert_str(a[slot].display_name).is_equal(b[slot].display_name)
		(
			assert_array(a[slot].enemies.map(func(t: TroopData) -> StringName: return t.id))
			. is_equal(b[slot].enemies.map(func(t: TroopData) -> StringName: return t.id))
		)
		assert_int(a[slot].enemies.size()).is_equal(PlayerSave.TEAM_SIZE)
		assert_bool(a[slot].enemies.has(null)).is_false()
		if slot > 0:
			assert_int(a[slot].level).is_greater(a[slot - 1].level)
	(
		assert_bool(a[-1].enemies.any(func(t: TroopData) -> bool: return t.rarity == &"legendary"))
		. is_true()
	)
	var other := Duel.rivals(save, catalog, DAY + 1)
	(
		assert_bool(
			(
				a.map(func(s: StageData) -> String: return s.display_name)
				== other.map(func(s: StageData) -> String: return s.display_name)
			)
		)
		. is_false()
	)


func test_starting_a_fight_spends_an_attempt_and_stops_at_zero() -> void:
	for _i in balance.duel_attempts:
		assert_bool(Duel.begin(save, 1, balance)).is_true()
	assert_int(Duel.attempts_left(save, balance)).is_equal(0)
	assert_bool(Duel.begin(save, 1, balance)).is_false()
	assert_int(save.duel_used).is_equal(balance.duel_attempts)


func test_a_win_pays_once_and_raises_rating() -> void:
	var stage := Duel.rival(save, catalog, DAY, 2)
	var crystals := save.crystals
	var first := Duel.resolve(save, stage, true, catalog)
	assert_int(first.crystals).is_equal(balance.duel_crystals[1])
	assert_int(save.crystals).is_equal(crystals + balance.duel_crystals[1])
	assert_int(save.duel_rating).is_equal(balance.duel_rating_win[1])
	assert_bool(Duel.can_fight(save, 2, balance)).is_false()
	var again := Duel.resolve(save, stage, true, catalog)
	assert_int(again.crystals).is_equal(0)
	assert_int(save.duel_rating).is_equal(balance.duel_rating_win[1])


func test_a_defeat_lowers_rating_but_never_below_zero() -> void:
	var stage := Duel.rival(save, catalog, DAY, 1)
	Duel.resolve(save, stage, false, catalog)
	assert_int(save.duel_rating).is_equal(0)
	save.duel_rating = balance.duel_rating_loss + 3
	Duel.resolve(save, stage, false, catalog)
	assert_int(save.duel_rating).is_equal(3)
	assert_int(save.battles_lost).is_equal(2)


func test_a_new_day_resets_attempts_and_wins_but_keeps_rating() -> void:
	Duel.begin(save, 1, balance)
	Duel.resolve(save, Duel.rival(save, catalog, DAY, 1), true, catalog)
	assert_bool(Duel.sync(save, DAY + 1)).is_true()
	assert_int(save.duel_used).is_equal(0)
	assert_array(save.duel_beaten).is_empty()
	assert_int(save.duel_rating).is_equal(balance.duel_rating_win[0])


func test_rank_follows_rating_and_caps() -> void:
	assert_str(Duel.rank_name(0, balance)).is_equal(Duel.RANKS[0])
	assert_str(Duel.rank_name(balance.duel_rating_per_rank, balance)).is_equal(Duel.RANKS[1])
	assert_str(Duel.rank_name(999999, balance)).is_equal(Duel.RANKS[-1])


func test_duel_state_round_trips_and_old_saves_load() -> void:
	save.duel_used = 2
	save.duel_beaten = [1, 3]
	save.duel_rating = 55
	var loaded := PlayerSave.from_dict(save.to_dict())
	assert_int(loaded.duel_used).is_equal(2)
	assert_array(loaded.duel_beaten).is_equal([1, 3])
	assert_int(loaded.duel_rating).is_equal(55)
	var old := save.to_dict()
	for key in ["duel_day", "duel_used", "duel_beaten", "duel_rating"]:
		old.erase(key)
	assert_int(PlayerSave.from_dict(old).duel_rating).is_equal(0)
	old["duel_beaten"] = "bad"
	assert_object(PlayerSave.from_dict(old)).is_null()


func test_stage_flow_pays_duels_and_offers_no_next_stage() -> void:
	var stage := Duel.rival(save, catalog, DAY, 1)
	var rng := RandomNumberGenerator.new()
	var reward := StageFlow.resolve_fight(save, stage, true, catalog, rng)
	assert_int(reward.gold).is_equal(balance.duel_gold[0])
	assert_object(StageFlow.next_stage(save, stage, catalog)).is_null()
