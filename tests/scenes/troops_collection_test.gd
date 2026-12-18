extends GdUnitTestSuite

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_troops_collection.json"
const TROOPS_SCENE := "res://scenes/troops/troops.tscn"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)


func test_favorites_filter_uses_saved_marks() -> void:
	var runner := scene_runner(TROOPS_SCENE)
	var screen: Node = runner.scene()
	screen.select(&"mist_initiate")
	var mark := H.button(screen, "Add to favorites")
	assert_object(mark).is_not_null()
	if not mark:
		return
	mark.pressed.emit()
	assert_bool(GameState.load_game()).is_true()
	H.button(screen, "Favorites only").pressed.emit()
	assert_str(H.labels(screen.get("_list_scroll"))).contains("Mist Initiate")
	assert_str(H.labels(screen.get("_list_scroll"))).not_contains("Cinder Ghoul")
	screen.set_element_filter(&"fire")
	assert_str(H.labels(screen.get("_list_scroll"))).contains("No troops match")
	screen.set_element_filter(&"")
	H.button(screen, "Remove favorite").pressed.emit()
	assert_str(H.labels(screen.get("_list_scroll"))).contains("No troops match")
	H.button(screen, "Reset").pressed.emit()
	assert_str(H.labels(screen.get("_list_scroll"))).contains("Cinder Ghoul")
	assert_bool(GameState.load_game()).is_true()
	screen.refresh()
	assert_object(H.button(screen, "Add to favorites")).is_not_null()


func test_upgrade_filter_tracks_available_star_and_level_upgrades() -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var mist := &"mist_initiate"
	var cinder := &"cinder_ghoul"
	save.universal_shards = 0
	save.troops[mist].dupes = catalog.balance.star_costs[save.troops[mist].stars]
	save.troops[cinder].dupes = 0
	var screen: Node = scene_runner(TROOPS_SCENE).scene()
	var upgrade: MenuButton = screen.find_child("UpgradeFilter", true, false)
	upgrade.get_popup().id_pressed.emit(2)
	assert_str(H.labels(screen.get("_list_scroll"))).contains("Mist Initiate")
	assert_str(H.labels(screen.get("_list_scroll"))).not_contains("Cinder Ghoul")
	screen.confirm_star_up(mist)
	(screen.get("_confirm") as ConfirmationDialog).get_ok_button().pressed.emit()
	assert_str(H.labels(screen.get("_list_scroll"))).contains("No troops match")

	screen.set_upgrade_filter(&"level")
	save.xp_potions = 0
	screen.refresh()
	assert_str(H.labels(screen.get("_list_scroll"))).contains("No troops match")
	H.button(screen, "Reset").pressed.emit()
	assert_str(H.labels(screen.get("_list_scroll"))).contains("Cinder Ghoul")


func test_comparison_shows_both_troops_with_equipped_gear() -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var blade := save.add_gear(&"weapon_t1")
	Upgrades.equip(save, &"mist_initiate", blade, catalog)
	var level_one_atk: int = catalog.troops[&"mist_initiate"].base_stats.atk
	var blade_atk: int = catalog.gear[&"weapon_t1"].stats.atk
	var source_atk: int = catalog.troops[&"cinder_ghoul"].base_stats.atk
	var screen: Node = scene_runner(TROOPS_SCENE).scene()
	screen.select(&"cinder_ghoul")
	var compare := H.button(screen, "Compare stats")
	assert_object(compare).is_not_null()
	if not compare:
		return
	compare.pressed.emit()
	var dialog: AcceptDialog = screen.find_child("TroopComparison", true, false)
	assert_bool(dialog.visible).is_true()
	var picker: OptionButton = dialog.find_child("CompareWith", true, false)
	var mist_index := -1
	for index in picker.item_count:
		if picker.get_item_metadata(index) == &"mist_initiate":
			mist_index = index
	assert_int(mist_index).is_greater_equal(0)
	if mist_index < 0:
		return
	picker.select(mist_index)
	picker.item_selected.emit(mist_index)
	var comparison := H.labels(dialog)
	assert_str(comparison).contains("Hollowborn Cinder Ghoul")
	assert_str(comparison).contains("Veil Mist Initiate")
	assert_str(comparison).contains("ATK\n%d\n%d" % [source_atk, level_one_atk + blade_atk])


func test_hero_showcase_header_on_troops_and_index() -> void:
	var troops_screen: Node = scene_runner(TROOPS_SCENE).scene()
	troops_screen.select(&"cinder_ghoul")
	var showcase: Control = troops_screen.find_child("HeroShowcase", true, false)
	assert_object(showcase).is_not_null()
	var portrait: Control = showcase.find_child("HeroPortrait", true, false)
	assert_object(portrait).is_not_null()
	var tex_rects := portrait.find_children("*", "TextureRect", true, false)
	assert_int(tex_rects.size()).is_greater(0)
	var cinder: TroopData = GameState.catalog.troops[&"cinder_ghoul"]
	assert_object((tex_rects[0] as TextureRect).texture).is_equal(cinder.art)
	var gems: Node = showcase.find_child("HeroGems", true, false)
	assert_int(gems.get_child_count()).is_equal(Palette.RARITY_GEMS[cinder.rarity])
	assert_str(H.labels(showcase)).contains("In team · Front")

	var index_screen: Node = scene_runner("res://scenes/index/index.tscn").scene()
	index_screen.show_troop(&"cinder_ghoul")
	var index_showcase: Control = index_screen.find_child("HeroShowcase", true, false)
	assert_object(index_showcase).is_not_null()
	var index_portrait: Control = index_showcase.find_child("HeroPortrait", true, false)
	assert_int(index_portrait.find_children("*", "TextureRect", true, false).size()).is_greater(0)


func test_worn_gear_offers_an_enhance_button_that_spends_gold() -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var blade := save.add_gear(&"weapon_t1")
	Upgrades.equip(save, &"cinder_ghoul", blade, catalog)
	save.gold = 5000
	var runner := scene_runner(TROOPS_SCENE)
	var screen: Node = runner.scene()
	screen.select(&"cinder_ghoul")
	await runner.simulate_frames(2)
	var enhance: Button = screen.find_child("EnhanceGear", true, false)
	assert_object(enhance).is_not_null()
	assert_bool(enhance.disabled).is_false()
	enhance.pressed.emit()
	await runner.simulate_frames(2)
	assert_int(Upgrades.gear_level(save, blade)).is_equal(1)
	assert_int(save.gold).is_less(5000)
