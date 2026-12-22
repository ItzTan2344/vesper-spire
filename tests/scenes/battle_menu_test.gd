extends GdUnitTestSuite
## The in-battle menu: holds playback, applies settings at once and leaves the fight.

const BATTLE_SCENE := "res://scenes/battle/battle.tscn"


func test_menu_holds_playback_and_applies_settings() -> void:
	var save := GameState.save
	var saved := [save.reduce_effects, save.battle_speed]
	save.reduce_effects = false
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	battle.set_speed(40.0)
	await runner.simulate_key_pressed(KEY_ESCAPE)
	assert_bool(battle.menu.visible).is_true()
	var at_event: int = battle.get("_shown_events")
	await runner.simulate_frames(30)
	assert_int(battle.get("_shown_events")).is_equal(at_event)
	var card: TroopCard = battle.get("_cards")[0]
	card.add_status(EffectData.Status.DEF_UP)
	var aura: StatusAura = card.aura
	var toggle: CheckButton = battle.menu.find_children("*", "CheckButton", true, false)[0]
	toggle.button_pressed = true
	assert_bool(save.reduce_effects).is_true()
	assert_array(aura.statuses).is_empty()
	toggle.button_pressed = false
	assert_array(aura.statuses).contains([EffectData.Status.DEF_UP])
	for option: Button in battle.menu.find_children("*", "Button", true, false):
		if option.text == "2x":
			option.pressed.emit()
	assert_float(Engine.time_scale).is_equal(2.0)
	assert_float(save.battle_speed).is_equal(2.0)
	battle.set_speed(40.0)
	await runner.simulate_key_pressed(KEY_ESCAPE)
	assert_bool(battle.menu.visible).is_false()
	await runner.simulate_frames(30)
	assert_int(battle.get("_shown_events")).is_greater(at_event)
	battle.menu.open()
	battle.menu.leave_button.pressed.emit()
	assert_bool(battle.menu.visible).is_false()
	assert_str(battle.get_node("%ResultTitle").text).is_equal("Retreated")
	await runner.simulate_key_pressed(KEY_ESCAPE)
	assert_bool(battle.menu.visible).is_false()
	save.reduce_effects = saved[0]
	save.battle_speed = saved[1]
