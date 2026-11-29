extends GdUnitTestSuite
## The Stages screen's win-chance chip. GameState is pointed at a test save, never the real one.

const TEST_PATH := "user://test_stages_odds.json"


func before_test() -> void:
	GameState.save_path = TEST_PATH
	GameState.new_game()


func after_test() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()


func _odds_chips(screen: Node) -> Array[String]:
	var result: Array[String] = []
	for found: Label in screen.find_children("*", "Label", true, false):
		if found.text.begins_with("Win ~"):
			result.append(found.text)
	return result


func test_only_the_next_stage_shows_a_win_chance() -> void:
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var chips := _odds_chips(runner.scene())
	assert_int(chips.size()).is_equal(1)
	assert_bool(chips[0].ends_with("%")).is_true()
	var first: StageData = GameState.catalog.stages[0]
	StageFlow.resolve(GameState.save, first, true, GameState.catalog, GameState.rng)
	GameState.commit()
	# Stage 1 is cleared, so the chip moves to stage 2 and there is still just one.
	assert_int(_odds_chips(runner.scene()).size()).is_equal(1)


func test_no_win_chance_without_a_team() -> void:
	for slot in PlayerSave.TEAM_SIZE:
		GameState.save.team[slot] = &""
	GameState.commit()
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	assert_int(_odds_chips(runner.scene()).size()).is_equal(0)
