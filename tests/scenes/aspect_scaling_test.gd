extends GdUnitTestSuite
## Verifies canvas_items + expand scaling, shader aspect sync, and responsive layouts across
## 16:9, 21:9 ultrawide, 16:10, and 4:3 viewports.

const TEST_PATH := "user://test_aspect_scaling.json"
const MENU_SCENES := [
	"res://scenes/hub/hub.tscn",
	"res://scenes/stages/stages.tscn",
	"res://scenes/summon/summon.tscn",
	"res://scenes/team/team.tscn",
	"res://scenes/troops/troops.tscn",
	"res://scenes/spire/spire.tscn",
	"res://scenes/index/index.tscn",
	"res://scenes/settings/settings.tscn",
]

var _original_viewport_size := Vector2i(1280, 720)


func before_test() -> void:
	_original_viewport_size = get_tree().root.size
	GameState.save_path = TEST_PATH
	GameState.new_game()


func after_test() -> void:
	get_tree().root.size = _original_viewport_size
	DirAccess.remove_absolute(TEST_PATH)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()
	Engine.time_scale = 1.0


func test_project_uses_responsive_canvas_expand_stretch() -> void:
	assert_str(ProjectSettings.get_setting("display/window/stretch/mode")).is_equal("canvas_items")
	assert_str(ProjectSettings.get_setting("display/window/stretch/aspect")).is_equal("expand")


func test_backdrop_shader_aspect_tracks_viewport_resize() -> void:
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	var screen: Screen = runner.scene()
	var backdrop: ColorRect = screen.get("_backdrop")
	var mat := backdrop.material as ShaderMaterial
	assert_object(mat).is_not_null()

	for target_size: Vector2i in [Vector2i(1280, 720), Vector2i(1706, 720), Vector2i(1280, 960)]:
		await _resize_viewport(target_size)
		var aspect: Vector2 = mat.get_shader_parameter("aspect")
		var expected := float(target_size.x) / float(target_size.y)
		assert_float(aspect.x).is_equal_approx(expected, 0.02)
		assert_float(aspect.y).is_equal_approx(1.0, 0.001)


func test_battle_arena_and_hud_adapt_to_ultrawide_and_tall_viewports() -> void:
	var runner := scene_runner("res://scenes/battle/battle.tscn")
	var battle: BattleScreen = runner.scene()
	battle.battle_seed = 7
	battle.start()
	battle.get_node("%PauseButton").button_pressed = true
	await get_tree().process_frame

	var cards: Dictionary = battle.get("_cards")
	var ally_front: TroopCard = cards[0]
	var enemy_front: TroopCard = cards[4]
	var ally_label: Label = battle.get_node("%YourTeamLabel")
	var enemy_label: Label = battle.get_node("%EnemyLabel")
	var ally_synergy: Label = battle.get("_ally_synergy_label")
	var enemy_synergy: Label = battle.get("_enemy_synergy_label")
	var round_banner: Control = battle.get_node("RoundBanner")
	var top_bar: Control = battle.get_node("TopBar")
	var log: CombatLogPanel = battle.find_child("LogPanel", true, false)
	var rounds: OptionButton = log.find_child("LogRound", true, false)
	battle.toggle_log()
	assert_bool(log.z_index > battle.get_node("FxOverlay").z_index).is_true()

	for target_size: Vector2i in [
		Vector2i(1280, 720), Vector2i(1706, 720), Vector2i(1280, 800), Vector2i(1280, 960)
	]:
		await _resize_viewport(target_size)
		var view := Vector2(target_size)
		assert_bool(Rect2(Vector2.ZERO, view).encloses(log.get_global_rect())).is_true()
		assert_bool(log.get_global_rect().encloses(rounds.get_global_rect())).is_true()

		# Formation stays centered horizontally with fixed 240px front-to-front clash distance.
		var ally_center := ally_front.home_position + BattleScreen.CARD_SIZE * 0.5
		var enemy_center := enemy_front.home_position + BattleScreen.CARD_SIZE * 0.5
		assert_float((ally_center.x + enemy_center.x) * 0.5).is_equal_approx(view.x * 0.5, 1.0)
		assert_float(enemy_center.x - ally_center.x).is_equal_approx(240.0, 1.0)

		# Formation shifts vertically with the viewport center and stays clear of top/bottom HUD.
		var expected_y := 404.0 + (view.y - 720.0) * 0.5
		assert_float(ally_center.y).is_equal_approx(expected_y, 1.0)
		assert_float(enemy_center.y).is_equal_approx(expected_y, 1.0)

		# Bottom team and synergy labels stay pinned to bottom-left and bottom-right.
		var ally_rect := ally_label.get_global_rect()
		var enemy_rect := enemy_label.get_global_rect()
		assert_float(ally_rect.position.x).is_equal_approx(28.0, 1.0)
		assert_float(ally_rect.end.y).is_equal_approx(view.y - 18.0, 1.0)
		assert_float(enemy_rect.end.x).is_equal_approx(view.x - 28.0, 1.0)
		assert_float(enemy_rect.end.y).is_equal_approx(view.y - 18.0, 1.0)
		assert_float(ally_synergy.get_global_rect().end.y).is_equal_approx(view.y - 21.0, 1.0)
		assert_float(enemy_synergy.get_global_rect().end.y).is_equal_approx(view.y - 21.0, 1.0)

		# Top bar controls never collide with the centered round banner.
		var banner_rect := round_banner.get_global_rect()
		for child in top_bar.get_children():
			var control := child as Control
			if control and control.visible and control.name != "Spacer":
				assert_bool(control.get_global_rect().intersects(banner_rect)).is_false()


func test_all_menu_screens_fill_viewport_across_aspect_ratios() -> void:
	GameState.save.cleared[GameState.catalog.spire.unlock_stage.id] = true
	GameState.save.spire_best = 14
	for scene_path: String in MENU_SCENES:
		var runner := scene_runner(scene_path)
		var screen: Screen = runner.scene()
		var backdrop: ColorRect = screen.get("_backdrop")
		for target_size: Vector2i in [Vector2i(1706, 720), Vector2i(1280, 960)]:
			await _resize_viewport(target_size)
			var view := Vector2(target_size)
			assert_vector(screen.size).is_equal(view)
			assert_vector(backdrop.size).is_equal(view)
			var content_rect := screen.content.get_global_rect()
			(
				assert_float(content_rect.position.x)
				. override_failure_message(scene_path)
				. is_greater_equal(0.0)
			)
			assert_float(content_rect.end.x).override_failure_message(scene_path).is_less_equal(
				view.x + 1.0
			)
			assert_float(content_rect.end.y).override_failure_message(scene_path).is_less_equal(
				view.y + 1.0
			)


func _resize_viewport(target_size: Vector2i) -> void:
	var root := get_tree().root
	root.size = target_size
	await get_tree().process_frame
	await get_tree().process_frame
