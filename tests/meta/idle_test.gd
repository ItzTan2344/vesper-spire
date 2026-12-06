extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")
const START := 1_000_000

var catalog: Catalog
var save: PlayerSave
var balance: BalanceData


func before_test() -> void:
	catalog = Catalog.load_default()
	balance = catalog.balance
	save = H.new_save(catalog)
	Idle.sync(save, START)


func test_sync_starts_once_and_survives_a_backwards_clock() -> void:
	assert_int(save.idle_since).is_equal(START)
	assert_bool(Idle.sync(save, START + 500)).is_false()
	assert_bool(Idle.sync(save, START - 500)).is_true()
	assert_int(save.idle_since).is_equal(START - 500)


func test_a_few_seconds_pay_nothing() -> void:
	assert_bool(Idle.can_claim(save, balance, START + Idle.MIN_SECONDS - 1)).is_false()
	assert_dict(Idle.claim(save, balance, START + 10)).is_empty()
	assert_int(save.idle_since).is_equal(START)


func test_cache_pays_by_the_hour_and_restarts() -> void:
	var gold := save.gold
	var reward := Idle.claim(save, balance, START + 3600)
	assert_int(reward.gold).is_equal(Idle.gold_per_hour(save, balance))
	assert_int(save.gold).is_equal(gold + reward.gold)
	assert_int(save.idle_since).is_equal(START + 3600)
	assert_dict(Idle.claim(save, balance, START + 3600)).is_empty()


func test_cache_stops_at_the_cap_and_grows_with_progress() -> void:
	var cap := balance.idle_cap_hours * 3600
	assert_bool(Idle.is_full(save, balance, START + cap)).is_true()
	assert_int(Idle.pending(save, balance, START + cap * 5).seconds).is_equal(cap)
	var before := Idle.gold_per_hour(save, balance)
	save.cleared[&"stage_01"] = true
	assert_int(Idle.gold_per_hour(save, balance)).is_equal(before + balance.idle_gold_per_stage)


func test_idle_since_round_trips_through_the_save() -> void:
	var loaded := PlayerSave.from_dict(save.to_dict())
	assert_int(loaded.idle_since).is_equal(START)
	var old := save.to_dict()
	old.erase("idle_since")
	assert_int(PlayerSave.from_dict(old).idle_since).is_equal(0)
