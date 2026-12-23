extends GdUnitTestSuite

const H := preload("res://tests/scenes/scene_helpers.gd")
const REMATCH_SAVE := "user://test_rematch.json"
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"


func after_test() -> void:
	H.restore_save(REMATCH_SAVE)


func test_misty_ford_defeat_can_rematch_with_a_reviewed_team() -> void:
	H.use_test_save(REMATCH_SAVE)
	var save := GameState.save
	var catalog := GameState.catalog
	for id: StringName in [&"ash_canticle", &"ash_chanter", &"tide_broker"]:
		Upgrades.add_troop(save, id, catalog.balance)
	save.team = [&"ash_canticle", &"ash_chanter", &"tide_broker", &"mist_initiate"]
	var original := save.team.duplicate()
	var stage := catalog.stages[1]
	GameState.pending_stage = stage
	var battle: BattleScreen = auto_free(load(BATTLE_SCENE).instantiate())
	battle.battle_seed = 7
	add_child(battle)
	battle.skip()
	var first_fight := battle.sim
	assert_str(battle.get_node("%ResultTitle").text).is_equal("Defeat")
	assert_str(battle.get_node("%ResultDetail").text).contains("fell first in round")
	var suggest := H.button(battle, "Suggest Team")
	assert_bool(suggest.is_visible_in_tree()).is_true()
	suggest.pressed.emit()
	var dialog := battle.get_node("TeamSuggestion") as ConfirmationDialog
	assert_str(dialog.title).contains(stage.display_name)
	assert_str(dialog.dialog_text).contains("Estimated win chance")
	assert_str(dialog.dialog_text).contains("takes Front")
	assert_array(save.team).is_equal(original)
	dialog.get_cancel_button().pressed.emit()
	await get_tree().process_frame
	assert_array(save.team).is_equal(original)
	assert_bool(battle.sim == first_fight).is_true()

	suggest.pressed.emit()
	dialog = battle.get_node("TeamSuggestion") as ConfirmationDialog
	assert_bool(dialog.get_ok_button().disabled).is_false()
	dialog.get_ok_button().pressed.emit()
	await get_tree().process_frame
	assert_bool(battle.sim != first_fight).is_true()
	assert_bool(battle.stage == stage).is_true()
	assert_bool(battle.get_node("%Results").visible).is_false()
	assert_bool(save.team != original).is_true()
	assert_str(battle.sim.units[0].troop.id).is_equal(save.team[0])
	battle.retreat()
	assert_bool(suggest.visible).is_false()
	battle._results.show_report_side(BattleSim.DEFENDER)
	assert_int(battle.get_node("%ReportRows").get_child_count()).is_equal(0)
	assert_bool(battle.find_child("ReportEnemiesTab", true, false).is_visible_in_tree()).is_false()


func test_retreat_does_not_record_a_simulated_win() -> void:
	H.use_test_save(REMATCH_SAVE)
	GameState.pending_stage = GameState.catalog.stages[0]
	var battle: BattleScreen = auto_free(load(BATTLE_SCENE).instantiate())
	battle.battle_seed = 7
	add_child(battle)
	assert_int(battle.sim.winner).is_equal(BattleSim.ATTACKER)
	Missions.sync(GameState.save, Clock.today() - 1)
	battle.retreat()
	assert_int(GameState.save.battles_lost).is_equal(1)
	assert_int(GameState.save.daily_base.FIGHT_BATTLES).is_equal(0)
	assert_array(GameState.save.battle_history).is_empty()
	assert_bool(battle._results._replay_button.visible).is_false()


func test_territory_stats_follow_playback() -> void:
	H.use_test_save(REMATCH_SAVE)
	var battle: BattleScreen = auto_free(load(BATTLE_SCENE).instantiate())
	var binder: TroopData = GameState.catalog.troops[&"prism_binder"]
	battle.attackers = [binder]
	battle.defenders = [GameState.catalog.troops[&"mist_initiate"]]
	battle.battle_seed = 8
	add_child(battle)
	var card: TroopCard = battle._cards[0]
	var atk: Label = card._stat_labels[&"atk"]
	battle._inspector.inspect(0)
	var inspected: BattleUnit = battle._inspector._units[0]
	assert_int(roundi(inspected.get_atk(false))).is_equal(binder.base_stats.atk)
	assert_str(atk.text).is_equal(str(binder.base_stats.atk))
	for event in battle.sim.events:
		if event.type == BattleEvent.Type.DOMAIN_DEPLOYED:
			battle._show(event)
			break
	assert_int(roundi(inspected.get_atk(false))).is_greater(binder.base_stats.atk)
	assert_str(atk.text).is_equal(str(roundi(inspected.get_atk(false))))
	var expired := BattleEvent.new(BattleEvent.Type.DOMAIN_EXPIRED, 2)
	battle._show(expired)
	assert_str(atk.text).is_equal(str(binder.base_stats.atk))
	battle.retreat()


func _beast_battle() -> BattleScreen:
	H.use_test_save(REMATCH_SAVE)
	var battle: BattleScreen = auto_free(load(BATTLE_SCENE).instantiate())
	battle.attackers = [GameState.catalog.troops[&"anima_tamer"]]
	battle.defenders = [GameState.catalog.troops[&"mist_initiate"]]
	battle.battle_seed = 8
	add_child(battle)
	return battle


func test_a_beast_gets_a_small_card_when_it_is_summoned() -> void:
	var battle := _beast_battle()
	assert_int(battle._cards.size()).is_equal(2)
	for event in battle.sim.events:
		if event.type == BattleEvent.Type.BEAST_SUMMONED:
			battle._show(event)
			assert_float(battle._cards[event.target].base_scale).is_equal(TroopCard.BEAST_SCALE)
			break
	assert_int(battle._cards.size()).is_equal(3)
	# The beast's bigger name must not leak into other cards or the shared text style.
	assert_int(battle._cards[0]._name_label.label_settings.font_size).is_less_equal(16)
	assert_int(Palette.text_settings(16).font_size).is_equal(16)
	battle.retreat()


func test_beasts_mirror_and_never_cover_their_masters_badges() -> void:
	var mirrored := ArenaLayout.BASE_SIZE.x
	for slot in 4:
		var left := ArenaLayout.slot_center(Vector2.ZERO, BattleSim.ATTACKER, slot, true)
		var right := ArenaLayout.slot_center(Vector2.ZERO, BattleSim.DEFENDER, slot, true)
		assert_vector(right).is_equal(Vector2(mirrored - left.x, left.y))
	var tamer: TroopData = GameState.catalog.troops[&"anima_tamer"]
	for side: int in [BattleSim.ATTACKER, BattleSim.DEFENDER]:
		var card: TroopCard = auto_free(TroopCard.new())
		add_child(card)
		card.setup(BattleUnit.new(0, side, 0, tamer))
		var on_right := card._statuses.alignment == BoxContainer.ALIGNMENT_END
		assert_bool(on_right).is_equal(side == BattleSim.ATTACKER)


func test_skipping_adds_beasts_that_were_never_shown() -> void:
	var battle := _beast_battle()
	battle.skip()
	assert_int(battle._cards.size()).is_equal(battle.sim.units.size())
	assert_int(battle.sim.units.size()).is_greater(2)
