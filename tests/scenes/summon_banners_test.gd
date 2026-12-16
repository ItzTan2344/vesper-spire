extends GdUnitTestSuite
## Summon screen banner switching (Update 039). GameState is pointed at a test save.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_summon_banners.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)


func test_summon_banner_tabs_switch_to_the_featured_banner() -> void:
	var runner := scene_runner("res://scenes/summon/summon.tscn")
	var featured: BannerData = GameState.catalog.banners[1]
	assert_object(runner.scene().find_child("FocusPicker", true, false)).is_not_null()
	H.button_starting(runner.scene(), featured.display_name).pressed.emit()
	assert_object(runner.scene().find_child("FocusPicker", true, false)).is_null()
	assert_str(H.labels(runner.scene())).contains("Astral Conclave ×8 rate-up")
	GameState.save.crystals = featured.cost
	runner.scene().call("refresh")
	H.button_starting(runner.scene(), "Summon ×1").pressed.emit()
	assert_int(GameState.save.history.get(String(featured.id), []).size()).is_equal(1)
