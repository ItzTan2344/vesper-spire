extends GdUnitTestSuite

const SEEDS := 200


func test_reference_win_rates_match_stage_difficulty() -> void:
	var balance: BalanceData = load("res://data/balance.tres")
	for stage in Catalog.load_default().stages:
		for troop in stage.reference_team:
			if troop:
				(
					assert_str(troop.rarity)
					. override_failure_message(
						"%s: reference teams can't use Legendaries" % stage.id
					)
					. is_not_equal(&"legendary")
				)
		var team := Leveling.team_at(stage.reference_team, stage.level, balance)
		var foes := StageFlow.enemy_team(stage, balance)
		var wins := 0
		for battle_seed in SEEDS:
			var sim := BattleSim.new(team, foes, battle_seed, balance, stage.omen, stage.affixes)
			sim.run()
			if sim.winner == BattleSim.ATTACKER:
				wins += 1
		var floor_percent := 50 if stage.is_boss else 70
		var ceiling_percent := 65 if stage.is_boss else 85
		var percent := 100.0 * wins / SEEDS
		var message := (
			"%s: %.1f%% (%d/%d wins), expected %d–%d%%"
			% [stage.id, percent, wins, SEEDS, floor_percent, ceiling_percent]
		)
		assert_float(percent).override_failure_message(message).is_between(
			floor_percent, ceiling_percent
		)
