extends GdUnitTestSuite
## Draft Gauntlet tab tests. GameState is pointed at a test save, never the real one.

const H := preload("res://tests/scenes/scene_helpers.gd")
const TEST_PATH := "user://test_draft.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	GameState.pending_stage = null
	GameState.pending_duel_tab = -1
	H.restore_save(TEST_PATH)


func _panel(root: Node) -> DraftPanel:
	for node in root.find_children("*", "DraftPanel", true, false):
		if not node.is_queued_for_deletion():
			return node
	return null


func test_draft_arrange_fight_and_reinforce() -> void:
	var save := GameState.save
	GameState.pending_duel_tab = DraftPanel.TAB
	var screen := scene_runner("res://scenes/duel/duel.tscn").scene()
	_panel(screen).begin()
	for i in PlayerSave.TEAM_SIZE:
		assert_object(_panel(screen).find_child("DraftOffer", true, false)).is_not_null()
		_panel(screen).choose(StringName(save.draft_offer[0]))
	var team := save.draft_team.duplicate()
	_panel(screen).press_slot(0)
	_panel(screen).press_slot(3)
	assert_str(save.draft_team[0]).is_equal(team[3])
	assert_object(_panel(screen).find_child("DraftFight", true, false)).is_not_null()

	GameState.pending_stage = Draft.stage(save, GameState.catalog)
	var battle: BattleScreen = scene_runner("res://scenes/battle/battle.tscn").scene()
	assert_str(battle.attackers[0].id).is_equal(save.draft_team[0])
	battle.skip()
	assert_int(save.draft_wins + save.draft_losses).is_equal(1)
	assert_object(H.button(battle, "Team")).is_not_null()
	assert_bool(H.button(battle, "Team").visible).is_false()

	var fresh := StringName(save.draft_offer[0])
	_panel(screen).choose(fresh)
	_panel(screen).press_slot(1)
	assert_str(save.draft_team[1]).is_equal(String(fresh))
	assert_array(save.draft_offer).is_empty()
