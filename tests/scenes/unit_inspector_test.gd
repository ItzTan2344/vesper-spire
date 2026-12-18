extends GdUnitTestSuite
## Live battle unit inspector: click any troop card to inspect stats, statuses, and skills.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_unit_inspector.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)
	Engine.time_scale = 1.0


func test_clicking_ally_and_enemy_cards_opens_and_docks_inspector() -> void:
	GameState.pending_stage = GameState.catalog.stages[0]
	var runner := scene_runner("res://scenes/battle/battle.tscn")
	var battle: BattleScreen = runner.scene()
	battle.battle_seed = 7
	battle.start()
	await runner.simulate_frames(2)

	var inspector: UnitInspector = battle.find_child("UnitInspector", true, false)
	assert_object(inspector).is_not_null()
	assert_bool(inspector.visible).is_false()

	var ally := battle.sim.units[0]
	var ally_card: TroopCard = battle._cards[ally.id]
	assert_bool(ally_card.clickable).is_true()
	ally_card.pressed.emit()
	assert_bool(inspector.visible).is_true()
	assert_int(inspector.inspected_id).is_equal(ally.id)
	assert_bool(ally_card.selected).is_true()
	assert_str((inspector.find_child("InspectedName", true, false) as Label).text).is_equal(
		ally.troop.display_name
	)
	# Ally is on the left, so inspector docks on the right edge.
	assert_float(inspector.anchor_left).is_equal(1.0)

	# Switch to an enemy unit: inspector docks on the left edge and deselects the ally.
	var is_enemy := func(u: BattleUnit) -> bool: return u.side == BattleSim.DEFENDER
	var enemy: BattleUnit = battle.sim.units.filter(is_enemy)[0]
	var enemy_card: TroopCard = battle._cards[enemy.id]
	enemy_card.pressed.emit()
	assert_int(inspector.inspected_id).is_equal(enemy.id)
	assert_bool(ally_card.selected).is_false()
	assert_bool(enemy_card.selected).is_true()
	assert_float(inspector.anchor_left).is_equal(0.0)

	# Clicking the same card again dismisses it.
	enemy_card.pressed.emit()
	assert_bool(inspector.visible).is_false()
	assert_bool(enemy_card.selected).is_false()

	# Skipping the battle dismisses an open inspector before showing results.
	ally_card.pressed.emit()
	assert_bool(inspector.visible).is_true()
	battle.skip()
	assert_bool(inspector.visible).is_false()
	await runner.simulate_frames(2)
