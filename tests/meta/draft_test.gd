extends GdUnitTestSuite

var catalog: Catalog
var balance: BalanceData
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	balance = catalog.balance
	save = PlayerSave.new()
	Draft.start(save, catalog, 42)


func _draft_all() -> void:
	while Draft.phase(save, balance) == Draft.Phase.PICKING:
		Draft.pick(save, StringName(save.draft_offer[0]), catalog)


func test_offers_are_distinct_same_rarity_and_hint_at_the_squads_family() -> void:
	var rng := RandomNumberGenerator.new()
	for i in 200:
		rng.seed = i
		var taken := Draft.roll_offer([], catalog, rng).slice(0, 1)
		var offer := Draft.roll_offer(taken, catalog, rng)
		assert_int(offer.size()).is_equal(balance.draft_choices)
		assert_bool(offer.has(taken[0])).is_false()
		var troops := Draft.troops(offer, catalog)
		for troop in troops:
			assert_int(offer.count(String(troop.id))).is_equal(1)
			assert_str(troop.rarity).is_equal(troops[0].rarity)
		var family: StringName = Draft.troops(taken, catalog)[0].family
		var available := catalog.troops.values().any(
			func(troop: TroopData) -> bool:
				return (
					troop.family == family
					and troop.rarity == troops[0].rarity
					and String(troop.id) != taken[0]
				)
		)
		assert_bool(troops[0].family == family).is_equal(available)


func test_a_draft_survives_saving_and_goes_on_the_same() -> void:
	assert_bool(Draft.pick(save, &"nobody", catalog)).is_false()
	Draft.pick(save, StringName(save.draft_offer[1]), catalog)
	var copy := PlayerSave.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	assert_array(copy.draft_team).is_equal(save.draft_team)
	assert_array(copy.draft_offer).is_equal(save.draft_offer)
	Draft.pick(save, StringName(save.draft_offer[0]), catalog)
	Draft.pick(copy, StringName(copy.draft_offer[0]), catalog)
	assert_array(copy.draft_offer).is_equal(save.draft_offer)


func test_a_fight_is_followed_by_one_optional_swap() -> void:
	_draft_all()
	assert_int(Draft.phase(save, balance)).is_equal(Draft.Phase.READY)
	Draft.resolve(save, false, catalog)
	assert_int(save.draft_losses).is_equal(1)
	assert_int(Draft.phase(save, balance)).is_equal(Draft.Phase.REINFORCING)
	var fresh := StringName(save.draft_offer[2])
	assert_bool(Draft.reinforce(save, fresh, 4, balance)).is_false()
	assert_bool(Draft.reinforce(save, fresh, 3, balance)).is_true()
	assert_str(save.draft_team[3]).is_equal(String(fresh))
	assert_int(Draft.phase(save, balance)).is_equal(Draft.Phase.READY)


func test_the_run_ends_at_the_goal_or_the_loss_limit_and_pays_nothing() -> void:
	_draft_all()
	var before := [save.gold, save.crystals, save.xp_potions, save.universal_shards]
	while Draft.phase(save, balance) != Draft.Phase.OVER:
		var stage := Draft.stage(save, catalog)
		assert_bool(stage.can_retry(false)).is_false()
		StageFlow.resolve_fight(save, stage, true, catalog, RandomNumberGenerator.new())
		Draft.skip_offer(save, balance)
	assert_int(save.draft_best).is_equal(Draft.goal(balance))
	assert_array([save.gold, save.crystals, save.xp_potions, save.universal_shards]).is_equal(
		before
	)
	Draft.start(save, catalog, 43)
	_draft_all()
	for i in balance.draft_max_losses:
		Draft.resolve(save, false, catalog)
		Draft.skip_offer(save, balance)
	assert_int(Draft.phase(save, balance)).is_equal(Draft.Phase.OVER)
	assert_int(save.draft_best).is_equal(Draft.goal(balance))


func test_the_battle_history_rebuilds_a_draft_fight() -> void:
	_draft_all()
	var stage := Draft.stage(save, catalog)
	var allies := Draft.team(save, catalog)
	var foes := StageFlow.enemy_team(stage, balance)
	var sim := BattleSim.new(allies, foes, 5, balance)
	sim.run()
	var entry := BattleHistory.record(save, stage, allies, foes, sim, 5, catalog, 0)
	var bundle := BattleHistory.build_replay(entry, catalog)
	assert_str(bundle.mode).is_equal("draft")
	var again := BattleSim.new(bundle.attackers, bundle.defenders, 5, balance)
	again.run()
	assert_int(again.winner).is_equal(sim.winner)
	assert_int(again.events.size()).is_equal(sim.events.size())
