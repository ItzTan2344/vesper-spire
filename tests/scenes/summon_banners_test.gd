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
	var is_astral := func(b: BannerData) -> bool: return b.featured_family == &"astral_conclave"
	var featured: BannerData = GameState.catalog.banners.filter(is_astral)[0]
	assert_object(runner.scene().find_child("FocusPicker", true, false)).is_not_null()
	H.button_starting(runner.scene(), featured.display_name).pressed.emit()
	assert_object(runner.scene().find_child("FocusPicker", true, false)).is_null()
	assert_str(H.labels(runner.scene())).contains("Astral Conclave 50% rate-up")
	var rule: Label = runner.scene().find_child("FeaturedRule", true, false)
	assert_str(rule.text).contains("the one after is")
	GameState.save.featured_due[String(featured.id)] = true
	runner.scene().call("refresh")
	rule = runner.scene().find_child("FeaturedRule", true, false)
	assert_str(rule.text).is_equal("Your next Legendary is guaranteed Astral Conclave.")
	GameState.save.crystals = featured.cost
	runner.scene().call("refresh")
	H.button_starting(runner.scene(), "Summon ×1").pressed.emit()
	assert_int(GameState.save.history.get(String(featured.id), []).size()).is_equal(1)


func test_focus_picker_lists_only_families_in_the_pool() -> void:
	GameState.save.focus_family = &"prism_wardens"
	var runner := scene_runner("res://scenes/summon/summon.tscn")
	var picker: OptionButton = runner.scene().find_child("FocusPicker", true, false)
	assert_int(picker.selected).is_equal(0)
	assert_int(picker.item_count).is_greater(1)
	for index in range(1, picker.item_count):
		var family: StringName = picker.get_item_metadata(index)
		assert_bool(Summon.has_family(GameState.catalog.banner, family)).is_true()
	assert_str(H.labels(runner.scene())).contains("Any of these Legendaries can appear.")


func test_summon_budget_tracks_balance_and_banner_pity() -> void:
	var banner := GameState.catalog.banner
	GameState.save.crystals = banner.cost * 10 - 1
	GameState.save.pity.standard = banner.pity - 10
	var runner := scene_runner("res://scenes/summon/summon.tscn")
	var screen := runner.scene()
	assert_str(H.labels(screen)).contains("(1 short)")
	assert_str(H.labels(screen)).contains("1 crystal short")
	GameState.save.crystals += 1
	screen.refresh()
	assert_str(H.labels(screen)).contains("enough crystals to reach it")
	assert_bool(H.button_starting(screen, "Summon ×10").disabled).is_false()
	screen.select_banner(1)
	assert_str(H.labels(screen)).contains("crystals short")


func test_inspecting_a_pull_keeps_the_batch_and_balance() -> void:
	var runner := scene_runner("res://scenes/summon/summon.tscn")
	var screen := runner.scene()
	var owned_before := GameState.save.troops.size()
	screen.pull(10)
	var gained := GameState.save.troops.size() - owned_before
	if gained > 0:
		assert_str(H.labels(screen)).contains("%d new" % gained)
	var grid: GridContainer = screen.find_children("*", "GridContainer", true, false)[0]
	var card: TroopCard = grid.get_child(0).get_child(0)
	assert_bool(card.clickable).is_true()
	card.pressed.emit()
	await runner.simulate_frames(3)
	var preview: AcceptDialog = screen.get("_preview")
	assert_bool(preview.visible).is_true()
	assert_str(preview.title).is_equal(card.troop.display_name)
	assert_str(H.labels(preview)).contains(card.troop.passive.display_name)
	assert_int(preview.size.y).is_less_equal(int(screen.get_viewport_rect().size.y))
	preview.hide()
	assert_int(grid.get_child_count()).is_equal(10)
	assert_int(GameState.save.crystals).is_equal(0)
	assert_int(GameState.save.total_pulls).is_equal(10)


func test_history_filters_by_name_and_rarity_within_the_active_banner() -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var cinder := &"cinder_ghoul"
	var seraph := &"ash_seraph"
	save.add_history(catalog.banner.id, cinder, "new", 100)
	save.add_history(catalog.banner.id, seraph, "new", 101)
	save.add_history(catalog.banner.id, seraph, "dupe", 102)
	save.add_history(catalog.banners[1].id, cinder, "dupe", 103)
	var screen: Node = scene_runner("res://scenes/summon/summon.tscn").scene()
	H.button(screen, "History").pressed.emit()
	var rows: VBoxContainer = screen.find_child("HistoryRows", true, false)
	var search: LineEdit = screen.find_child("HistorySearch", true, false)
	var rarity: OptionButton = screen.find_child("HistoryRarity", true, false)
	assert_int(rows.get_child_count()).is_equal(3)
	assert_str(H.labels(rows.get_child(0))).contains("#3")
	search.text = "cInDeR"
	search.text_changed.emit(search.text)
	assert_bool(rows.get_child(0).visible).is_false()
	assert_bool(rows.get_child(1).visible).is_false()
	assert_bool(rows.get_child(2).visible).is_true()
	rarity.select(1 + TroopData.RARITIES.find(catalog.troops[seraph].rarity))
	rarity.item_selected.emit(rarity.selected)
	assert_bool(rows.get_child(2).visible).is_false()
	search.text = ""
	search.text_changed.emit(search.text)
	assert_bool(rows.get_child(0).visible).is_true()
	assert_bool(rows.get_child(1).visible).is_true()
	assert_bool(rows.get_child(2).visible).is_false()
	screen.select_banner(1)
	screen.show_history()
	rows = screen.find_child("HistoryRows", true, false)
	assert_int(rows.get_child_count()).is_equal(1)
	assert_str(H.labels(rows)).contains(catalog.troops[cinder].display_name)
