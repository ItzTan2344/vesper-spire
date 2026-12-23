extends GdUnitTestSuite
## Spire screen tests. GameState is pointed at a test save, never the real one.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_spire.json"
const SCREEN := "res://scenes/spire/spire.tscn"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)


func _open_spire() -> void:
	GameState.save.cleared[GameState.catalog.spire.unlock_stage.id] = true
	GameState.commit()


func test_sealed_until_the_unlock_stage_is_cleared() -> void:
	var runner := scene_runner(SCREEN)
	assert_object(runner.find_child("Sealed", true, false)).is_not_null()
	assert_object(runner.find_child("Climb", true, false)).is_null()


func test_climb_starts_the_next_floor_and_navigation_stays_in_range() -> void:
	_open_spire()
	GameState.save.spire_best = 2
	var runner := scene_runner(SCREEN)
	var title: Label = runner.find_child("FloorTitle", true, false)
	assert_str(title.text).is_equal("Floor 3")
	assert_bool((runner.find_child("NextFloor", true, false) as Button).disabled).is_true()
	(runner.find_child("PrevFloor", true, false) as Button).pressed.emit()
	assert_str((runner.find_child("FloorTitle", true, false) as Label).text).is_equal("Floor 2")
	assert_object(runner.find_child("WinChance", true, false)).is_not_null()
	(runner.find_child("Climb", true, false) as Button).pressed.emit()
	assert_int(GameState.pending_stage.spire_floor).is_equal(2)
	GameState.pending_stage = null


func test_a_spire_battle_pays_out_through_the_spire_rules() -> void:
	GameState.pending_stage = Spire.stage_for(1, GameState.catalog)
	var runner := scene_runner("res://scenes/battle/battle.tscn")
	var battle := runner.scene()
	battle.skip()
	var won: bool = battle.sim.winner == BattleSim.ATTACKER
	assert_int(GameState.save.spire_best).is_equal(1 if won else 0)
	assert_bool(GameState.save.cleared.is_empty()).is_true()
	var next: Button = battle.find_child("Next Floor", true, false)
	for button: Button in battle.find_children("*", "Button", true, false):
		if button.text == "Next Floor":
			next = button
	assert_bool(next != null and next.visible).is_equal(won)


func test_jump_to_unlocked_tower_floors_and_keep_selection_across_modes() -> void:
	_open_spire()
	GameState.save.spire_best = 24
	Ascent.start(GameState.save, 7)
	var runner := scene_runner(SCREEN)
	var input := runner.find_child("FloorSearch", true, false) as LineEdit
	assert_object(input).is_not_null()
	if not input:
		return
	var go := runner.find_child("GoToFloor", true, false) as Button
	input.text = "99999999999999999999999"
	input.text_changed.emit(input.text)
	assert_bool(go.disabled).is_true()
	input.text = "26"
	input.text_changed.emit(input.text)
	assert_bool(go.disabled).is_true()
	input.text_submitted.emit(input.text)
	assert_str((runner.find_child("FloorTitle", true, false) as Label).text).is_equal("Floor 25")
	input.text = " 5 "
	input.text_changed.emit(input.text)
	assert_bool(go.disabled).is_false()
	go.pressed.emit()
	assert_str((runner.find_child("FloorTitle", true, false) as Label).text).is_equal("Floor 5")
	(runner.find_child("AscentTab", true, false) as Button).pressed.emit()
	assert_object(runner.find_child("FloorSearch", true, false)).is_null()
	assert_str((runner.find_child("FloorTitle", true, false) as Label).text).is_equal("Floor 1")
	(runner.find_child("TowerTab", true, false) as Button).pressed.emit()
	assert_str((runner.find_child("FloorTitle", true, false) as Label).text).is_equal("Floor 5")


func test_suggest_team_offers_and_applies_the_best_team() -> void:
	_open_spire()
	for id: StringName in GameState.catalog.troops:
		if not GameState.save.troops.has(id):
			Upgrades.add_troop(GameState.save, id, GameState.catalog.balance)
	GameState.save.team = [&"", &"", &"", &""]
	GameState.commit()
	var runner := scene_runner(SCREEN)
	(runner.find_child("SuggestTeam", true, false) as Button).pressed.emit()
	var dialog: ConfirmationDialog = runner.find_child("TeamSuggestion", true, false)
	assert_object(dialog).is_not_null()
	assert_str(dialog.dialog_text).contains("Win chance")
	dialog.confirmed.emit()
	assert_int(GameState.save.team.count(&"")).is_equal(0)


func test_ascent_runs_from_intro_through_a_boon_offer() -> void:
	_open_spire()
	var save := GameState.save
	var runner := scene_runner(SCREEN)
	(runner.find_child("AscentTab", true, false) as Button).pressed.emit()
	assert_object(runner.find_child("AscentIntro", true, false)).is_not_null()
	(runner.find_child("BeginAscent", true, false) as Button).pressed.emit()
	assert_bool(Ascent.is_running(save)).is_true()
	assert_str((runner.find_child("FloorTitle", true, false) as Label).text).is_equal("Floor 1")
	save.ascent_floor = 4
	save.ascent_offer = ["duelist", "keen_eye"]
	GameState.commit()
	var choice: Button = runner.find_child("Boon_duelist", true, false)
	assert_bool((runner.scene().get("_side") as Panel).visible).is_false()
	assert_object(choice).is_not_null()
	choice.pressed.emit()
	assert_bool((runner.scene().get("_side") as Panel).visible).is_true()
	assert_array(save.ascent_boons).is_equal(["duelist"])
	assert_bool(Ascent.has_offer(save)).is_false()
	(runner.find_child("Climb", true, false) as Button).pressed.emit()
	assert_bool(GameState.pending_stage.ascent).is_true()
	assert_int(GameState.pending_stage.boons.size()).is_equal(2)
	GameState.pending_stage = null


func test_an_ascent_battle_advances_or_ends_the_run() -> void:
	Ascent.start(GameState.save, 1)
	GameState.pending_stage = Ascent.stage(GameState.save, GameState.catalog)
	var runner := scene_runner("res://scenes/battle/battle.tscn")
	var battle := runner.scene()
	battle.skip()
	var won: bool = battle.sim.winner == BattleSim.ATTACKER
	assert_bool(Ascent.is_running(GameState.save)).is_equal(won)
	assert_int(GameState.save.spire_best).is_equal(0)
	for button: Button in battle.find_children("*", "Button", true, false):
		if button.text == "Retry":
			assert_bool(button.visible).is_false()


func test_tower_shows_the_floor_window_and_picks_open_floors() -> void:
	_open_spire()
	GameState.save.spire_best = 9
	var runner := scene_runner(SCREEN)
	var tower := runner.find_child("Tower", true, false) as SpireTower
	assert_int(tower.selected).is_equal(10)
	assert_array(tower.visible_floors()).contains([8, 10, 15])
	assert_bool(tower.is_open(10)).is_true()
	assert_bool(tower.is_open(11)).is_false()
	# Floor 9's band is two rows above the bottom one, which holds floor 8.
	var row_h := tower._row_height()
	var y9 := tower._bands_bottom() - row_h * 1.5
	assert_int(tower.floor_at(y9)).is_equal(9)
	assert_int(tower.floor_at(tower._bands_bottom() - row_h * 3.5)).is_equal(11)
	tower.floor_picked.emit(tower.floor_at(y9))
	var title := runner.find_child("FloorTitle", true, false) as Label
	assert_str(title.text).is_equal("Floor 9")
	assert_str(tower._get_tooltip(Vector2(0, y9))).is_equal("Floor 9 · Cleared")


func test_sealed_spire_draws_a_locked_tower() -> void:
	var runner := scene_runner(SCREEN)
	var tower := runner.find_child("Tower", true, false) as SpireTower
	assert_bool(tower.sealed).is_true()
	assert_bool(tower.is_open(1)).is_false()


func test_boon_offer_shows_rarity_cards_and_the_ascent_tower() -> void:
	_open_spire()
	var save := GameState.save
	Ascent.start(save, 7)
	save.ascent_floor = 4
	save.ascent_boons = ["ember_heart"]
	save.ascent_offer = ["duelist", "vampiric_pact"]
	GameState.commit()
	var runner := scene_runner(SCREEN)
	(runner.find_child("AscentTab", true, false) as Button).pressed.emit()
	var card := runner.find_child("Boon_duelist", true, false) as BoonCard
	assert_object(card).is_not_null()
	assert_str((card.find_child("Ribbon", true, false) as Label).text).is_equal("RARE")
	assert_str(String((card.find_child("BoonIcon", true, false) as GameIcon).kind)).is_equal(
		"swords"
	)
	var pact := runner.find_child("Boon_vampiric_pact", true, false) as BoonCard
	assert_str(String(BoonCard.icon_for(pact.boon))).is_equal("fang")
	pact.pressed.emit()
	assert_array(save.ascent_boons).is_equal(["ember_heart", "vampiric_pact"])
	var tower := runner.find_child("Tower", true, false) as SpireTower
	assert_int(tower.selected).is_equal(4)
	assert_int(tower.boon_every).is_equal(GameState.catalog.spire.boon_every)
	assert_bool(tower.pickable).is_false()


func test_ascent_boons_have_distinct_drawn_icons() -> void:
	var seen := {}
	var by_id := {}
	for boon: BoonData in GameState.catalog.boons:
		by_id[boon.id] = boon
		var kind := BoonCard.icon_for(boon)
		assert_bool(GameIcon.KINDS.has(kind)).override_failure_message(String(kind)).is_true()
		(
			assert_bool(seen.has(kind))
			. override_failure_message(
				"%s and %s share icon %s" % [boon.id, seen.get(kind, &""), kind]
			)
			. is_false()
		)
		seen[kind] = boon.id
	var duelist := BoonCard.icon_for(by_id[&"duelist"])
	var keen_eye := BoonCard.icon_for(by_id[&"keen_eye"])
	assert_str(String(duelist)).is_not_equal("star")
	assert_str(String(keen_eye)).is_not_equal("star")
	assert_str(String(duelist)).is_not_equal(String(keen_eye))


func test_the_ascent_offers_a_dark_stair_on_its_floors() -> void:
	var save := GameState.save
	save.cleared[GameState.catalog.spire.unlock_stage.id] = true
	Ascent.start(save, 7)
	var screen := scene_runner("res://scenes/spire/spire.tscn").scene()
	screen.set_mode(true)
	screen.take_stair(true)
	(screen.find_child("Climb", true, false) as Button).pressed.emit()
	assert_bool(GameState.pending_stage.dark_stair).is_true()
	save.ascent_floor = 2
	screen.refresh()
	assert_object(screen.find_child("StairChoice", true, false)).is_null()
	GameState.pending_stage = null
