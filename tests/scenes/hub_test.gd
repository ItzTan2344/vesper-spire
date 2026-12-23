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


func _status(hub: Node, deck: String) -> String:
	return (_tile(hub, deck).find_child("Status", true, false) as Label).text


func test_decks_show_ready_actions() -> void:
	GameState.save.crystals = GameState.catalog.banner.cost * 2
	GameState.commit()
	var hub := scene_runner("res://scenes/hub/hub.tscn").scene()
	assert_str(_status(hub, "Summon")).is_equal("2 ready")
	assert_str(_tile(hub, "Summon").tooltip_text).contains("2 pulls affordable")
	assert_str(_status(hub, "Index")).is_equal("Nothing new")


func test_quiet_decks_say_what_comes_next() -> void:
	GameState.save.crystals = 0
	GameState.commit()
	var hub := scene_runner("res://scenes/hub/hub.tscn").scene()
	assert_str(_status(hub, "Summon")).contains("Crystals each")
	assert_str(_status(hub, "The Spire")).is_equal("Clear 1-10")
	assert_str(_status(hub, "Rival Duels")).starts_with("Clear ")
	assert_str(_status(hub, "Missions")).starts_with("0 of ")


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
	assert_array(texts).contains(["Add troop", Screen.SLOT_NAMES[2]])
	# Pressing it heads to the Team screen.
	var bound: Array = slot.pressed.get_connections()[0].callable.get_bound_arguments()
	assert_array(bound).is_equal([HUB_SCRIPT.TEAM])
	# On the Team screen the same slot enables roster choices.
	var team := scene_runner("res://scenes/team/team.tscn")
	var team_slot: Button = team.scene().find_child("EmptySlot", true, false)
	team_slot.pressed.emit()
	var pick := team.scene().find_child("Pick_cinder_ghoul", true, false) as Button
	assert_bool(pick.disabled).is_false()


func test_hub_reaches_every_screen() -> void:
	var hub := scene_runner("res://scenes/hub/hub.tscn").scene()
	for link: Array in SideMenu.LINKS:
		var button := hub.find_child(link[0], true, false) as Button
		assert_object(button).override_failure_message(link[0]).is_not_null()
		assert_array(button.pressed.get_connections()[0].callable.get_bound_arguments()).is_equal(
			[link[1]]
		)


func test_top_bar_fits_with_large_amounts() -> void:
	for currency in StageReward.CURRENCIES:
		GameState.save.set(currency, 9_999_999)
	GameState.save.idle_since = Clock.now() - 9 * 3600
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	await runner.simulate_frames(2)
	var bar: Control = runner.scene().top_bar
	assert_float(bar.get_combined_minimum_size().x).is_less_equal(1232.0)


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
	for link: Array in SideMenu.LINKS:
		assert_bool(GameIcon.KINDS.has(link[2])).is_true()
		assert_bool(seen.has(link[2])).override_failure_message("%s repeats" % link[2]).is_false()
		seen[link[2]] = true


func test_cache_clock_updates_without_reopening_hub() -> void:
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	var card := runner.scene().find_child("IdleCard", true, false) as Control
	assert_str(H.labels(card)).contains("fills in")
	GameState.save.idle_since = Clock.now() - GameState.catalog.balance.idle_cap_hours * 3600
	var timer: Timer = card.find_child("CacheClock", true, false)
	timer.timeout.emit()
	assert_str(H.labels(card)).contains("is full")
	assert_bool(_tile(card, "Collect").disabled).is_false()


func test_foe_cards_track_next_fight_and_retire_after_campaign() -> void:
	var stages := GameState.catalog.stages
	GameState.save.cleared[stages[0].id] = true
	var hub := scene_runner("res://scenes/hub/hub.tscn").scene()
	for i in stages[1].enemies.size():
		var enemy := stages[1].enemies[i]
		var card := hub.find_child("Foe%d" % i, true, false) as TroopCard
		assert_bool(card != null).is_equal(enemy != null)
		if enemy:
			assert_str(card.tooltip_text).contains(enemy.display_name)
			assert_str(H.labels(card)).contains("Lv %d" % stages[1].level)
			assert_array(card.pressed.get_connections()[0].callable.get_bound_arguments()).is_equal(
				[stages[1]]
			)
	for stage in stages:
		GameState.save.cleared[stage.id] = true
	hub.refresh()
	assert_array(hub.find_children("Foe*", "TroopCard", true, false)).is_empty()
	assert_object(hub.find_child("QuickFight", true, false)).is_null()
	assert_bool((hub.find_child("Stages", true, false) as Button).disabled).is_false()


func test_cards_are_dealt_once_per_visit() -> void:
	var hub := scene_runner("res://scenes/hub/hub.tscn").scene()
	hub._clock = 0.0
	hub._process(0.01)
	var card: Control = hub._dealt[-1]
	assert_float(card.offset_transform_position.y).is_greater(200.0)
	assert_float(card.modulate.a).is_less(0.1)
	hub._process(1.0)
	hub.refresh()
	hub._process(0.01)
	for dealt: Control in hub._dealt:
		assert_float(absf(dealt.offset_transform_position.y)).is_less_equal(HUB_SCRIPT.BOB_HEIGHT)
		assert_float(dealt.modulate.a).is_equal(1.0)


func test_only_ready_decks_hop() -> void:
	GameState.save.crystals = GameState.catalog.banner.cost
	GameState.commit()
	var hub := scene_runner("res://scenes/hub/hub.tscn").scene()
	var summon := _tile(hub, "Summon")
	assert_array(hub._ready_decks).contains([summon])
	assert_array(hub._ready_decks).not_contains([_tile(hub, "Index")])
	hub._clock = 1.0 + hub._ready_decks.find(summon) * 0.6
	hub._process(HUB_SCRIPT.HOP_TIME / 2)
	assert_float(summon.offset_transform_position.y).is_equal_approx(-HUB_SCRIPT.HOP_HEIGHT, 0.1)


func test_reduce_effects_keeps_the_hub_still() -> void:
	GameState.save.reduce_effects = true
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	await runner.simulate_frames(3)
	var hub := runner.scene()
	assert_float(hub._clock).is_equal(0.0)
	for card: Control in hub._dealt:
		assert_vector(card.offset_transform_position).is_equal(Vector2.ZERO)
		assert_float(card.modulate.a).is_equal(1.0)
