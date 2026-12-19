extends GdUnitTestSuite
## Hub screen tests. GameState is pointed at a test save, never the real one.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_hub.json"
const HUB_SCRIPT := preload("res://scenes/hub/hub.gd")


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)


func _tile(node: Node, text: String) -> Button:
	for candidate: Button in node.find_children("*", "Button", true, false):
		if candidate.text == text:
			return candidate
	return null


func test_hub_badges_show_ready_actions() -> void:
	GameState.save.crystals = GameState.catalog.banner.cost * 2
	GameState.commit()
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	var summon := _tile(runner.scene(), "Summon")
	assert_object(summon.find_child("Badge", true, false)).is_not_null()
	assert_str(summon.tooltip_text).contains("2 pulls affordable")
	assert_object(_tile(runner.scene(), "Index").find_child("Badge", true, false)).is_null()


func test_hub_without_crystals_has_no_summon_badge() -> void:
	GameState.save.crystals = 0
	GameState.commit()
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	assert_object(_tile(runner.scene(), "Summon").find_child("Badge", true, false)).is_null()


func test_open_formation_slots_invite_adding_a_troop() -> void:
	GameState.save.team[2] = &""
	GameState.commit()
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	var slots := runner.scene().find_children("EmptySlot", "Button", true, false)
	assert_int(slots.size()).is_equal(GameState.save.team.count(&""))
	var slot: Button = slots[0]
	assert_bool(slot.disabled).is_false()
	var texts := slot.find_children("*", "Label", true, false).map(
		func(l: Label) -> String: return l.text
	)
	assert_array(texts).contains(["Add troop", Screen.SLOT_HINTS[2]])
	# Pressing it heads to the Team screen.
	var bound: Array = slot.pressed.get_connections()[0].callable.get_bound_arguments()
	assert_array(bound).is_equal([HUB_SCRIPT.TEAM])
	# On the Team screen the same slot enables roster choices.
	var team := scene_runner("res://scenes/team/team.tscn")
	var team_slot: Button = team.scene().find_child("EmptySlot", true, false)
	team_slot.pressed.emit()
	var pick := team.scene().find_child("Pick_cinder_ghoul", true, false) as Button
	assert_bool(pick.disabled).is_false()


func test_hub_links_to_the_spire() -> void:
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	assert_object(_tile(runner.scene(), "The Spire")).is_not_null()


func test_idle_card_stays_one_compact_row() -> void:
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	await runner.simulate_frames(3)
	var card: Control = runner.scene().find_child("IdleCard", true, false)
	# The Hub's left column has no spare height at 1280x720.
	assert_float(card.size.y).is_less(60.0)


func test_idle_cache_collects_and_refills_from_zero() -> void:
	GameState.save.idle_since = Clock.now() - 3 * 3600
	var gold := GameState.save.gold
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	# Two refreshes in one frame free a tile before its deferred focus call runs.
	await runner.simulate_frames(2)
	var collect: Button = runner.scene().find_child("CollectIdle", true, false)
	assert_bool(collect.disabled).is_false()
	collect.pressed.emit()
	await runner.simulate_frames(2)
	assert_int(GameState.save.gold).is_greater(gold)
	assert_int(Clock.now() - GameState.save.idle_since).is_less(5)
	(
		assert_bool((runner.scene().find_child("CollectIdle", true, false) as Button).disabled)
		. is_true()
	)


func test_every_hub_destination_has_its_own_drawn_icon() -> void:
	var seen := {}
	for link: Array in HUB_SCRIPT.LINKS:
		assert_bool(GameIcon.KINDS.has(link[2])).is_true()
		assert_bool(seen.has(link[2])).override_failure_message("%s repeats" % link[2]).is_false()
		seen[link[2]] = true


func test_vista_shows_spire_record_and_opens_tower() -> void:
	GameState.save.spire_best = 17
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	var vista: BaseButton = runner.scene().find_child("SpireVista", true, false)
	assert_str(H.labels(vista)).contains("Best floor  17")
	assert_array(vista.pressed.get_connections()[0].callable.get_bound_arguments()).is_equal(
		[HUB_SCRIPT.LINKS[1][1]]
	)


func test_route_offers_each_stage_including_locked_boss() -> void:
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	for stage in GameState.catalog.chapters[0].stages:
		var stop: Button = runner.scene().find_child("Scout_" + str(stage.id), true, false)
		assert_bool(stop.disabled).is_false()
		assert_str(stop.tooltip_text).contains(stage.display_name)
		assert_array(stop.pressed.get_connections()[0].callable.get_bound_arguments()).is_equal(
			[stage]
		)


func test_cache_clock_updates_without_reopening_hub() -> void:
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	var card := runner.scene().find_child("IdleCard", true, false) as Control
	assert_str(H.labels(card)).contains("to full")
	GameState.save.idle_since = Clock.now() - GameState.catalog.balance.idle_cap_hours * 3600
	var timer: Timer = card.find_child("CacheClock", true, false)
	timer.timeout.emit()
	assert_str(H.labels(card)).contains("FULL")
	assert_bool(_tile(card, "Collect").disabled).is_false()


func test_opposition_tracks_next_fight_and_retires_after_campaign() -> void:
	var stages := GameState.catalog.stages
	GameState.save.cleared[stages[0].id] = true
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	var foes := runner.scene().find_child("Opposition", true, false) as Control
	var frames := foes.find_children("*", "PanelContainer", true, false)
	for i in stages[1].enemies.size():
		var enemy := stages[1].enemies[i]
		if enemy:
			assert_str(frames[i].tooltip_text).contains(enemy.display_name)
	for stage in stages:
		GameState.save.cleared[stage.id] = true
	runner.scene().refresh()
	assert_object(runner.scene().find_child("Opposition", true, false)).is_null()


func test_route_uses_distinct_symbols_without_color() -> void:
	GameState.save.cleared[GameState.catalog.stages[0].id] = true
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	var marks := runner.scene().find_children("RouteMark", "Control", true, false)
	assert_int(marks.size()).is_equal(GameState.catalog.chapters[0].stages.size())
	assert_array([marks[0].kind, marks[1].kind, marks[2].kind]).is_equal(
		[&"check", &"banner", &"lock"]
	)
