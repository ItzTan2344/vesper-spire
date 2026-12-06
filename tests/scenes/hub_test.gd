extends GdUnitTestSuite
## Hub screen tests. GameState is pointed at a test save, never the real one.

const TEST_PATH := "user://test_hub.json"
const HUB_SCRIPT := preload("res://scenes/hub/hub.gd")


func before_test() -> void:
	GameState.save_path = TEST_PATH
	GameState.new_game()


func after_test() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()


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
	# On the Team screen the same slot opens its own troop picker.
	var team := scene_runner("res://scenes/team/team.tscn")
	var team_slot: Button = team.scene().find_child("EmptySlot", true, false)
	team_slot.pressed.emit()
	var picker: OptionButton = (
		team_slot.get_parent().find_children("*", "OptionButton", false, false)[0]
	)
	assert_bool(picker.get_popup().visible).is_true()
	picker.get_popup().hide()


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
	GameState.save.idle_since = GameState.now() - 3 * 3600
	var gold := GameState.save.gold
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	# Two refreshes in one frame free a tile before its deferred focus call runs.
	await runner.simulate_frames(2)
	var collect: Button = runner.scene().find_child("CollectIdle", true, false)
	assert_bool(collect.disabled).is_false()
	collect.pressed.emit()
	await runner.simulate_frames(2)
	assert_int(GameState.save.gold).is_greater(gold)
	assert_int(GameState.now() - GameState.save.idle_since).is_less(5)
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
