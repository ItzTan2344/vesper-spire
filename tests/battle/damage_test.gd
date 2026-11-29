extends GdUnitTestSuite

const F := preload("res://tests/battle/troop_factory.gd")

var _balance: BalanceData = load("res://data/balance.tres")


func _hit(
	multiplier := 1.0,
	attacker_element := &"fire",
	defender_element := &"fire",
	def := 0,
	crit_rate := 0.0,
	rng := RandomNumberGenerator.new(),
) -> DamageCalc.Hit:
	var attacker := BattleUnit.new(0, 0, 0, F.troop(&"a", 100, 1000, 1000, attacker_element))
	attacker.crit_rate = crit_rate
	var target := BattleUnit.new(1, 1, 0, F.troop(&"d", 100, 100, 1000, defender_element))
	target.def = def
	return DamageCalc.new(_balance, rng).compute(attacker, target, multiplier)


func test_balance_file_loads() -> void:
	assert_float(_balance.def_k).is_equal(1000.0)
	assert_int(_balance.round_cap).is_equal(20)


func test_damage_is_atk_times_skill_mult() -> void:
	assert_int(_hit().amount).is_equal(1000)
	assert_int(_hit(2.5).amount).is_equal(2500)


func test_def_factor() -> void:
	assert_int(_hit(1.0, &"fire", &"fire", 1000).amount).is_equal(500)
	assert_int(_hit(1.0, &"fire", &"fire", 3000).amount).is_equal(250)


func test_min_damage() -> void:
	assert_int(_hit(0.0).amount).is_equal(_balance.min_damage)


func test_element_multiplier(
	attacker: String,
	defender: String,
	expected: float,
	_test_parameters := [
		["fire", "nature", 1.5],
		["nature", "water", 1.5],
		["water", "fire", 1.5],
		["nature", "fire", 0.8],
		["water", "nature", 0.8],
		["fire", "water", 0.8],
		["light", "dark", 1.5],
		["dark", "light", 1.5],
		["fire", "fire", 1.0],
		["light", "light", 1.0],
		["light", "fire", 1.0],
		["water", "dark", 1.0]
	]
) -> void:
	var hit := _hit(1.0, attacker, defender)
	assert_float(hit.element_mult).is_equal(expected)
	assert_int(hit.amount).is_equal(roundi(1000 * expected))


func test_crit_multiplies_by_crit_damage() -> void:
	var hit := _hit(1.0, &"fire", &"fire", 0, 1.0)
	assert_bool(hit.crit).is_true()
	assert_int(hit.amount).is_equal(1500)


func test_no_crit_at_zero_rate() -> void:
	var rng := RandomNumberGenerator.new()
	for i in 200:
		var hit := _hit(1.0, &"fire", &"fire", 0, 0.0, rng)
		assert_bool(hit.crit).is_false()
		assert_int(hit.amount).is_equal(1000)


func test_crit_rate_is_a_chance() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var crits := 0
	for i in 1000:
		if _hit(1.0, &"fire", &"fire", 0, 0.3, rng).crit:
			crits += 1
	assert_int(crits).is_between(250, 350)


func test_terms_stack() -> void:
	# 1000 ATK × 2.0 skill × 1.5 element × 1.5 crit × 0.5 DEF = 2250.
	assert_int(_hit(2.0, &"water", &"fire", 1000, 1.0).amount).is_equal(2250)
