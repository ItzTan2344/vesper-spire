extends GdUnitTestSuite
## Missions screen tests. GameState is pointed at a test save, never the real one.

const TEST_PATH := "user://test_missions.json"
const SCREEN := "res://scenes/missions/missions.tscn"


func before_test() -> void:
	GameState.save_path = TEST_PATH
	GameState.new_game()


func after_test() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()


func test_finishing_missions_lets_you_claim_and_unlocks_the_bonus() -> void:
	var save := GameState.save
	var missions := Missions.for_day(save, GameState.catalog, save.daily_day)
	assert_int(missions.size()).is_equal(GameState.catalog.balance.daily_count)
	# Do everything the missions ask for, whatever they are.
	save.battles_won += 20
	save.total_pulls += 10
	for owned: PlayerSave.OwnedTroop in save.troops.values():
		owned.level += 5
	GameState.commit()
	var runner := scene_runner(SCREEN)
	for mission in missions:
		var row := runner.find_child("Mission_%s" % mission.id, true, false)
		var claim: Button = row.find_child("Claim", true, false)
		assert_bool(claim.disabled).is_false()
		var crystals := save.crystals
		claim.pressed.emit()
		assert_int(save.crystals).is_equal(crystals + mission.crystals)
	var bonus: Button = runner.find_child("ClaimBonus", true, false)
	assert_bool(bonus.disabled).is_false()
	bonus.pressed.emit()
	assert_bool(save.daily_bonus).is_true()


func test_hub_badge_counts_rewards_to_collect() -> void:
	var save := GameState.save
	assert_bool(Notices.for_save(save, GameState.catalog).has("Missions")).is_false()
	save.battles_won += 20
	save.total_pulls += 10
	for owned: PlayerSave.OwnedTroop in save.troops.values():
		owned.level += 5
	var notices := Notices.for_save(save, GameState.catalog)
	assert_int(notices["Missions"].count).is_equal(GameState.catalog.balance.daily_count)


func test_stale_bonus_button_refreshes_the_day_without_paying() -> void:
	var save := GameState.save
	Missions.sync(save, Missions.today() - 1)
	for mission in Missions.for_day(save, GameState.catalog, save.daily_day):
		save.daily_claimed.append(String(mission.id))
	var crystals := save.crystals
	var runner := scene_runner(SCREEN)
	var bonus: Button = runner.find_child("ClaimBonus", true, false)
	assert_bool(bonus.disabled).is_false()
	bonus.pressed.emit()
	assert_int(save.daily_day).is_equal(Missions.today())
	assert_int(save.crystals).is_equal(crystals)
	assert_array(save.daily_claimed).is_empty()


func test_track_and_medallions_follow_mission_state() -> void:
	var save := GameState.save
	var missions := Missions.for_day(save, GameState.catalog, save.daily_day)
	save.battles_won += 20
	save.total_pulls += 10
	for owned: PlayerSave.OwnedTroop in save.troops.values():
		owned.level += 5
	GameState.commit()
	var runner := scene_runner(SCREEN)
	var track: MissionTrack = runner.scene().find_children("*", "MissionTrack", true, false)[0]
	assert_int(track.states.size()).is_equal(missions.size())
	assert_int(track.states.count(MissionTrack.READY)).is_equal(missions.size())
	var first := runner.find_child("Mission_%s" % missions[0].id, true, false)
	var icon := first.find_child("MissionIcon", true, false) as GameIcon
	var icons: Dictionary = runner.scene().KIND_ICONS
	assert_str(String(icon.kind)).is_equal(String(icons[missions[0].kind]))
	(first.find_child("Claim", true, false) as Button).pressed.emit()
	track = runner.scene().find_children("*", "MissionTrack", true, false)[0]
	assert_int(track.claimed_count()).is_equal(1)
	assert_int(track.states[0]).is_equal(MissionTrack.CLAIMED)
