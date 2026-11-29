extends GdUnitTestSuite


func test_seeded_strategies_and_midrun_reload() -> void:
	var catalog := Catalog.load_default()
	for strategy: String in PlaytestBot.STRATEGIES:
		var bot := PlaytestBot.new(catalog, strategy, 0)
		var report := bot.run()
		assert_dict(report).is_equal(PlaytestBot.new(catalog, strategy, 0).run(false))
		assert_array(report.cleared).is_not_empty()
		assert_str(report.status).is_not_equal("error")
		for currency: String in ["gold", "crystals", "xp_potions"]:
			var fresh := PlayerSave.fresh(catalog)
			(
				assert_int(fresh.get(currency) + report.income[currency] - report.spent[currency])
				. is_equal(bot.save.get(currency))
			)


func test_impossible_account_reports_stuck() -> void:
	var report := PlaytestBot.new(Catalog.load_default(), "spread", 1, PlayerSave.new()).run()
	assert_str(report.status).is_equal("stuck")
	assert_str(report.reason).is_equal("no troops")
	assert_int(report.stages[0].attempts).is_zero()


func test_invalid_team_is_reported_before_preparation() -> void:
	var catalog := Catalog.load_default()
	var account := PlayerSave.fresh(catalog)
	account.team[1] = account.team[0]
	var report := PlaytestBot.new(catalog, "greedy", 0, account).run()
	assert_str(report.reason).is_equal("invalid team")


func test_unwinnable_frontier_exhausts_only_its_attempt_budget() -> void:
	var catalog := Catalog.load_default()
	catalog.balance = catalog.balance.duplicate()
	catalog.balance.round_cap = 0
	var report := PlaytestBot.new(catalog, "spread", 1).run()
	assert_str(report.status).is_equal("stuck")
	assert_str(report.reason).is_equal("attempt limit")
	assert_int(report.stages[0].attempts).is_equal(PlaytestBot.ATTEMPT_LIMIT)
	assert_int(report.stages[0].farm_battles).is_zero()
	assert_int(report.income.gold).is_zero()


func test_unreachable_clear_reports_an_error() -> void:
	var catalog := Catalog.load_default()
	var account := PlayerSave.fresh(catalog)
	account.cleared[catalog.stages[1].id] = true
	var report := PlaytestBot.new(catalog, "minimal", 1, account).run()
	assert_str(report.status).is_equal("error")
	assert_str(report.reason).is_equal("stage locked")
