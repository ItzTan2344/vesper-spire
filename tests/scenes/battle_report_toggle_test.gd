extends GdUnitTestSuite
## Two-sided Battle Report toggle (Your Team / Enemies) and clickable turn-order chips.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_battle_report_toggle.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)
	Engine.time_scale = 1.0


func test_report_toggles_between_allies_and_enemies_and_shows_totals() -> void:
	GameState.pending_stage = GameState.catalog.stages[0]
	var runner := scene_runner("res://scenes/battle/battle.tscn")
	var battle: BattleScreen = runner.scene()
	battle.battle_seed = 9
	battle.start()
	await runner.simulate_frames(2)
	battle.skip()

	var rows: VBoxContainer = battle.get_node("%ReportRows")
	var ally_count := (
		battle
		. sim
		. units
		. filter(func(u: BattleUnit) -> bool: return u.side == BattleSim.ATTACKER)
		. size()
	)
	var enemy_count := (
		battle
		. sim
		. units
		. filter(func(u: BattleUnit) -> bool: return u.side == BattleSim.DEFENDER)
		. size()
	)
	# 1 summary row + 1 row per unit.
	assert_int(rows.get_child_count()).is_equal(ally_count + 1)
	assert_str((rows.get_node("ReportSideSummary") as Label).text).contains("Total:")

	var enemies_tab: Button = battle.find_child("ReportEnemiesTab", true, false)
	assert_object(enemies_tab).is_not_null()
	enemies_tab.pressed.emit()
	assert_int(rows.get_child_count()).is_equal(enemy_count + 1)
	assert_str((rows.get_node("ReportSideSummary") as Label).text).contains("Total:")

	var allies_tab: Button = battle.find_child("ReportAlliesTab", true, false)
	allies_tab.pressed.emit()
	assert_int(rows.get_child_count()).is_equal(ally_count + 1)
	await runner.simulate_frames(2)
