extends GdUnitTestSuite

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_design_polish.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)


func test_summon_spotlight_shows_featured_and_inspect_dialog() -> void:
	var runner := scene_runner("res://scenes/summon/summon.tscn")
	var screen: Node = runner.scene()
	var spotlight: Control = screen.find_child("SummonSpotlight", true, false)
	assert_object(spotlight).is_not_null()
	assert_str(H.labels(spotlight)).contains("Any of these Legendaries can appear.")
	var fan: CardFan = spotlight.find_child("SpotlightFan", true, false)
	assert_int(fan.get_child_count()).is_greater(0)

	screen.set_focus_family(&"veil_clan")
	spotlight = screen.find_child("SummonSpotlight", true, false)
	assert_str(H.labels(spotlight)).contains(
		"Veil Clan ×%d rate-up" % roundi(GameState.catalog.banner.focus_weight)
	)
	fan = spotlight.find_child("SpotlightFan", true, false)
	var first_card := fan.hero()
	assert_str(String(first_card.troop.family)).is_equal("veil_clan")
	# A card behind comes to the front before it can be inspected.
	var behind: TroopCard = fan.get_child(0)
	behind.pressed.emit()
	assert_object(fan.hero()).is_same(behind)
	first_card.pressed.emit()
	assert_object(fan.hero()).is_same(first_card)
	first_card.pressed.emit()
	var preview: AcceptDialog = screen.find_child("TroopPreview", true, false)
	assert_bool(preview.visible).is_true()
	assert_object(preview.find_child("HeroShowcase", true, false)).is_not_null()
	preview.hide()

	H.button(screen, "Summon ×1").pressed.emit()
	assert_object(screen.find_child("SummonSpotlight", true, false)).is_null()
	H.button(screen, "Back to banner").pressed.emit()
	assert_object(screen.find_child("SummonSpotlight", true, false)).is_not_null()


func test_summon_fan_stays_beside_the_banner_list() -> void:
	for window: Vector2 in [Vector2(1280, 720), Vector2(1280, 960), Vector2(1706, 720)]:
		var fan: CardFan = auto_free(CardFan.new())
		add_child(fan)
		# What the menu, banner list, title and controls leave of the window.
		fan.size = window - Vector2(368, 330)
		for i in 10:
			fan.add_card(TroopCard.new())
		for card: TroopCard in fan.get_children():
			var box := card.get_transform() * Rect2(Vector2.ZERO, TroopCard.SIZE)
			assert_float(box.position.x).is_greater_equal(-12.0)
			assert_float(box.end.x).is_less_equal(fan.size.x + 12.0)


func test_hub_center_names_the_next_fight() -> void:
	var save := GameState.save
	for i in 4:
		save.cleared[GameState.catalog.stages[i].id] = true
	GameState.commit()
	var hub: Node = scene_runner("res://scenes/hub/hub.tscn").scene()
	var text := H.labels(hub.find_child("NextFight", true, false))
	var next := GameState.catalog.stages[4]
	assert_str(text).contains(next.display_name.split(" ", false, 1)[1])
	assert_str(text).contains("enemy level %d" % next.level)
	assert_str(text).contains("Win chance")


func test_stages_chapter_title_and_preview_portraits() -> void:
	var save := GameState.save
	for i in 3:
		save.cleared[GameState.catalog.stages[i].id] = true
	GameState.commit()
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var screen: Node = runner.scene()
	var top_bar: Control = screen.get("top_bar")
	assert_str(H.labels(top_bar)).contains(GameState.catalog.chapters[0].display_name)
	assert_str(H.labels(top_bar)).contains("3 of 10 cleared")

	screen.select_chapter(1)
	var ch2 := GameState.catalog.chapters[1]
	assert_str(H.labels(top_bar)).contains(ch2.display_name)
	var mat: ShaderMaterial = screen.get("_backdrop").material
	(
		assert_bool(
			(mat.get_shader_parameter("glow_color") as Color).is_equal_approx(ch2.arena_glow)
		)
		. is_true()
	)

	var stage := GameState.catalog.stages[4]
	screen.preview(stage)
	var preview: AcceptDialog = screen.get("_preview")
	var portraits := preview.find_children("EnemyPortrait", "PanelContainer", true, false)
	var expected := stage.enemies.filter(func(e: TroopData) -> bool: return e != null).size()
	assert_int(portraits.size()).is_equal(expected)
	preview.hide()


func test_index_status_cards_and_records_dashboard() -> void:
	var runner := scene_runner("res://scenes/index/index.tscn")
	var screen: Node = runner.scene()
	screen.show_tab(3)
	var badges := screen.find_children("StatusBadge", "StatusSeal", true, false)
	assert_int(badges.size()).is_equal(SkillText.STATUS_INFO.size())
	assert_str(H.labels(screen)).contains("Buffs")
	assert_str(H.labels(screen)).contains("Debuffs & Control")

	screen.show_tab(4)
	assert_object(screen.find_child("RecordsProgress", true, false)).is_not_null()
	var grid: GridContainer = screen.find_child("RecordsGrid", true, false)
	assert_object(grid).is_not_null()
	assert_int(grid.columns).is_equal(2)
	assert_int(grid.get_child_count()).is_equal(
		Records.rows(GameState.save, GameState.catalog).size()
	)


func test_index_tabs_stay_inside_the_window() -> void:
	var runner := scene_runner("res://scenes/index/index.tscn")
	var screen: Control = runner.scene()
	for tab in [1, 2]:
		screen.call("show_tab", tab)
		await runner.simulate_frames(3)
		for button: Button in screen.find_children("*", "Button", true, false):
			if button.is_visible_in_tree():
				assert_float(button.get_global_rect().end.x).is_less_equal(screen.size.x)


func test_index_family_pages_wrap_around() -> void:
	var screen: Node = scene_runner("res://scenes/index/index.tscn").scene()
	H.button_starting(screen, "Families").pressed.emit()
	var families: Array = GameState.catalog.balance.families
	assert_str(H.labels(screen)).contains("Family 1 of %d" % families.size())
	(screen.find_child("PrevPage", true, false) as Button).pressed.emit()
	assert_str(H.labels(screen)).contains("Family %d of %d" % [families.size(), families.size()])
	(screen.find_child("NextPage", true, false) as Button).pressed.emit()
	assert_str(H.labels(screen)).contains("Family 1 of %d" % families.size())
