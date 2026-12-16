extends GdUnitTestSuite

const Batch := preload("res://tools/stages/batch.gd")
const SEEDS := 200


func test_reference_win_rates_match_stage_difficulty() -> void:
	var catalog := Catalog.load_default()
	var results := Batch.map_indices(catalog.stages.size(), _wins.bind(catalog))
	for index in catalog.stages.size():
		var stage := catalog.stages[index]
		for troop in stage.reference_team:
			if troop:
				(
					assert_str(troop.rarity)
					. override_failure_message(
						"%s: reference teams can't use Legendaries" % stage.id
					)
					. is_not_equal(&"legendary")
				)
		var wins: int = results[index]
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


static func _wins(index: int, catalog: Catalog) -> int:
	var stage := catalog.stages[index]
	var balance := catalog.balance
	var team := Leveling.team_at(stage.reference_team, stage.level, balance)
	var foes := StageFlow.enemy_team(stage, balance)
	var wins := 0
	for battle_seed in SEEDS:
		var sim := BattleSim.new(team, foes, battle_seed, balance, stage.omen, stage.affixes)
		sim.run(false)
		if sim.winner == BattleSim.ATTACKER:
			wins += 1
	return wins


func test_search_keeps_candidates_that_can_still_reach_either_boundary() -> void:
	var band := Vector2(70, 85)
	assert_bool(Batch.outside_band(13, 19, 20, band)).is_false()
	assert_bool(Batch.outside_band(17, 19, 20, band)).is_false()
	assert_bool(Batch.outside_band(12, 19, 20, band)).is_true()
	assert_bool(Batch.outside_band(18, 19, 20, band)).is_true()
