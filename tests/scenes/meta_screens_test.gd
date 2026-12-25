extends GdUnitTestSuite
## Smoke tests for the M6 screens. GameState is pointed at a test save, never the real one.

const H := preload("res://tests/scenes/scene_helpers.gd")

const TEST_PATH := "user://test_screens.json"


func before_test() -> void:
	H.use_test_save(TEST_PATH)


func after_test() -> void:
	H.restore_save(TEST_PATH)
	Engine.time_scale = 1.0


func test_hub_links_every_screen() -> void:
	var runner := scene_runner("res://scenes/hub/hub.tscn")
	for text in ["All stages", "Summon", "Troops", "Edit team", "Index", "Quit"]:
		assert_object(H.button_starting(runner.scene(), text)).is_not_null()
	await runner.simulate_frames(1)
	assert_bool(H.button_starting(runner.scene(), "Fight").has_focus()).is_true()


func test_summon_x10_shows_10_results() -> void:
	Missions.sync(GameState.save, Clock.today() - 1)
	var runner := scene_runner("res://scenes/summon/summon.tscn")
	H.button_starting(runner.scene(), "Summon ×10").pressed.emit()
	assert_int(GameState.save.crystals).is_equal(0)
	assert_int(GameState.save.daily_base.SUMMON).is_equal(0)
	assert_str(runner.scene().get("_currency_labels")[&"crystals"].text).is_equal("0")
	var grid: GridContainer = runner.scene().find_children("*", "GridContainer", true, false)[0]
	assert_int(grid.get_child_count()).is_equal(10)
	assert_bool(H.button_starting(runner.scene(), "Summon ×1").disabled).is_true()


func test_summon_history_lists_pulls_newest_first() -> void:
	GameState.save.crystals += GameState.catalog.banner.cost
	var banner := GameState.catalog.banner
	GameState.save.pity.standard = banner.pity - 1
	var runner := scene_runner("res://scenes/summon/summon.tscn")
	var rarity := String(banner.pity_rarity).capitalize()
	assert_str(H.labels(runner.scene())).contains("Next summon: guaranteed %s" % rarity)
	H.button_starting(runner.scene(), "Summon ×1").pressed.emit()
	assert_str(H.labels(runner.scene())).contains(
		"%s guaranteed within %d summons" % [rarity, banner.pity]
	)
	H.button_starting(runner.scene(), "History").pressed.emit()
	var history: AcceptDialog = runner.scene().get("_history")
	assert_str(H.labels(history)).contains("%s 1" % rarity)
	assert_str(H.labels(history)).contains("Common 0")
	history.hide()
	H.button_starting(runner.scene(), "Summon ×10").pressed.emit()
	H.button_starting(runner.scene(), "History").pressed.emit()
	var rows: VBoxContainer = runner.scene().find_child("HistoryRows", true, false)
	assert_int(rows.get_child_count()).is_equal(11)
	var first: Label = rows.get_child(0).find_children("*", "Label", true, false)[0]
	assert_str(first.text).is_equal("#11")
	# Each pull shows its troop's portrait, one gem per rarity step and its element.
	var entries: Array = GameState.save.history[String(banner.id)]
	for i in rows.get_child_count():
		var entry: Dictionary = entries[entries.size() - 1 - i]
		var troop: TroopData = GameState.catalog.troops[StringName(entry.troop)]
		var row: Control = rows.get_child(i)
		var gems: HBoxContainer = row.find_child("Gems", true, false)
		assert_int(gems.get_child_count()).is_equal(Palette.RARITY_GEMS[troop.rarity])
		var art := row.find_children("*", "TextureRect", true, false)
		assert_bool(art.any(func(t: TextureRect) -> bool: return t.texture == troop.art)).is_true()
		var icons := row.find_children("*", "GameIcon", true, false)
		assert_bool(icons.any(func(g: GameIcon) -> bool: return g.kind == troop.element)).is_true()


func test_team_moves_a_troop_between_slots() -> void:
	var runner := scene_runner("res://scenes/team/team.tscn")
	var screen: Node = runner.scene()
	(screen.find_child("Slot0", true, false) as TroopCard).pressed.emit()
	H.button_starting(screen, "Remove").pressed.emit()
	assert_str(GameState.save.team[0]).is_empty()
	(screen.find_child("EmptySlot", true, false) as Button).pressed.emit()
	var pick := screen.find_child("Pick_cinder_ghoul", true, false) as Button
	assert_bool(pick.disabled).is_false()
	pick.pressed.emit()
	assert_array(GameState.save.team).is_equal(
		[&"", &"mist_initiate", &"cinder_ghoul", &"greenbook_freshman"]
	)
	(screen.find_child("Slot1", true, false) as TroopCard).pressed.emit()
	H.button_starting(screen, "Remove").pressed.emit()
	(screen.find_child("Slot2", true, false) as TroopCard).pressed.emit()
	(screen.find_child("Pick_mist_initiate", true, false) as Button).pressed.emit()
	assert_str(GameState.save.team[2]).is_equal("mist_initiate")


func test_troops_level_up_button() -> void:
	var runner := scene_runner("res://scenes/troops/troops.tscn")
	var screen: Node = runner.scene()
	screen.select(&"cinder_ghoul")
	Missions.sync(GameState.save, Clock.today() - 1)
	H.button_starting(screen, "Level up").pressed.emit()
	assert_int(GameState.save.daily_base.LEVEL_UP).is_equal(0)
	assert_int(GameState.save.troops[&"cinder_ghoul"].level).is_equal(2)
	assert_bool(H.button_starting(screen, "Star up").disabled).is_true()
	var owned: PlayerSave.OwnedTroop = GameState.save.troops[&"cinder_ghoul"]
	var balance := GameState.catalog.balance
	owned.level = Upgrades.level_cap(owned, balance)
	screen.select(&"cinder_ghoul")
	assert_str(H.labels(screen)).contains("Star up to raise")
	assert_bool(H.button_starting(screen, "Level up").disabled).is_true()

	owned.stars = balance.max_stars
	owned.level = Upgrades.level_cap(owned, balance)
	screen.select(&"cinder_ghoul")
	assert_str(H.labels(screen.find_child("LevelRow", true, false))).contains("Max level")
	assert_bool(H.button_starting(screen, "Level up").disabled).is_true()


func test_troops_preview_and_confirm_gear_changes() -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var id := &"mist_initiate"
	var donor := &"cinder_ghoul"
	var uid := save.add_gear(&"weapon_t1")
	var spare_uid := save.add_gear(&"weapon_t1")
	var armor := save.add_gear(&"armor_t1")
	Upgrades.equip(save, donor, uid, catalog)
	Upgrades.equip(save, id, armor, catalog)
	var before := StageFlow.owned_troop(save, id, catalog).base_stats.hp
	var piece: GearData = catalog.gear[&"weapon_t1"]
	var after := before + piece.gear_set.bonus_2.hp
	var runner := scene_runner("res://scenes/troops/troops.tscn")
	runner.scene().select(id)
	var preview := runner.find_child("GearPreview", true, false) as ConfirmationDialog
	assert_object(preview).is_not_null()
	if not preview:
		return
	var picker: AcceptDialog = runner.find_child("GearPicker", true, false)
	(runner.find_child("WeaponGear", true, false) as Button).pressed.emit()
	var search: LineEdit = picker.find_child("GearSearch", true, false)
	var worn: Button = picker.find_child("GearCopy%d" % uid, true, false)
	var spare: Button = picker.find_child("GearCopy%d" % spare_uid, true, false)
	assert_bool(worn.visible).is_true()
	assert_bool(spare.visible).is_true()
	search.text = catalog.troops[donor].display_name.to_lower()
	search.text_changed.emit(search.text)
	assert_bool(worn.visible).is_true()
	assert_bool(spare.visible).is_false()
	var unequipped := H.button(picker, "Unequipped only") as CheckBox
	unequipped.button_pressed = true
	assert_bool(worn.visible).is_false()
	assert_bool(spare.visible).is_false()
	search.text = ""
	search.text_changed.emit(search.text)
	assert_bool(spare.visible).is_true()
	unequipped.button_pressed = false
	worn.pressed.emit()
	assert_bool(picker.visible).is_false()
	assert_bool(preview.visible).is_true()
	assert_str(preview.dialog_text).contains("HP   %d → %d" % [before, after])
	assert_str(preview.dialog_text).contains(catalog.troops[donor].display_name)
	assert_str(save.gear_owner(uid)).is_equal(donor)
	preview.get_cancel_button().pressed.emit()
	await runner.simulate_frames(1)
	assert_str(save.gear_owner(uid)).is_equal(donor)
	(runner.find_child("WeaponGear", true, false) as Button).pressed.emit()
	(picker.find_child("GearCopy%d" % uid, true, false) as Button).pressed.emit()
	preview.get_ok_button().pressed.emit()
	assert_str(save.gear_owner(uid)).is_equal(id)
	assert_int(StageFlow.owned_troop(save, id, catalog).base_stats.hp).is_equal(after)
	(runner.find_child("WeaponGear", true, false) as Button).pressed.emit()
	H.button(picker, "Unequip current weapon").pressed.emit()
	assert_str(preview.dialog_text).contains("HP   %d → %d" % [after, before])
	preview.get_ok_button().pressed.emit()
	assert_str(save.gear_owner(uid)).is_empty()


func test_stages_actions_and_currencies_fit_at_1280() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	var screen: Screen = preload("res://scenes/stages/stages.tscn").instantiate()
	viewport.add_child(screen)
	add_child(auto_free(viewport))
	await get_tree().process_frame
	await get_tree().process_frame

	var actions_right := 0.0
	for action in H.buttons(screen):
		if action.text == "Fight" or action.text.begins_with("Repeat"):
			actions_right = maxf(actions_right, action.get_global_rect().end.x)
	var currencies_right := 0.0
	for amount: Label in screen.get("_currency_labels").values():
		var chip := amount.get_parent().get_parent() as Control
		currencies_right = maxf(currencies_right, chip.get_global_rect().end.x)
	assert_float(actions_right).override_failure_message("Stage actions overflow").is_less_equal(
		1256.0
	)
	assert_float(currencies_right).override_failure_message("Currency bar overflows").is_less_equal(
		1256.0
	)


func test_stages_lock_and_repeat() -> void:
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var screen: Node = runner.scene()
	assert_bool(H.button(screen, "Fight").disabled).is_false()
	assert_object(H.button_starting(screen, "Repeat")).is_null()
	screen.pick_stage(GameState.catalog.stages[1])
	assert_bool(H.button(screen, "Fight").disabled).is_true()

	var stage: StageData = GameState.catalog.stages[0]
	screen.pick_stage(stage)
	StageFlow.resolve(GameState.save, stage, true, GameState.catalog, GameState.rng)
	# Stage 1 is tuned to ~77% for fresh starters and Repeat stops at a loss, so overlevel them.
	for owned: PlayerSave.OwnedTroop in GameState.save.troops.values():
		owned.level = 10
	GameState.commit()
	var gold := GameState.save.gold
	await screen.repeat(stage, 3)
	assert_int(GameState.save.gold).is_greater(gold)
	var results: AcceptDialog = screen.get("_results")
	assert_bool(results.visible).is_true()
	assert_str(results.title).is_equal("Repeat results")
	(
		assert_bool(H.chip_texts(results).any(func(t: String) -> bool: return t.contains("Gold")))
		. is_true()
	)
	(
		assert_bool(H.buttons(screen).any(func(b: Button) -> bool: return b.text == "Repeat ∞"))
		. is_false()
	)
	GameState.save.team.fill(&"")
	GameState.commit()
	assert_bool(H.button_starting(screen, "Fight").disabled).is_true()
	assert_object(H.button_starting(screen, "Repeat")).is_null()


func test_stages_stop_cancels_a_repeat_waiting_for_the_next_frame() -> void:
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var screen: Node = runner.scene()
	var stage := GameState.catalog.stages[0]
	GameState.save.cleared[stage.id] = true
	GameState.commit()
	var rng_state := GameState.rng.state
	screen.pick_stage(stage)
	H.button_starting(screen, "Repeat ×10").pressed.emit()
	H.button_starting(screen, "Stop").pressed.emit()
	await runner.simulate_frames(3)
	assert_int(GameState.rng.state).is_equal(rng_state)
	assert_str(screen.get("_panel").repeat_label.text).contains("0 wins")
	assert_bool(H.button_starting(screen, "Stop").is_visible_in_tree()).is_false()


func test_stages_rejects_a_second_repeat_while_one_is_running() -> void:
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var screen: Node = runner.scene()
	var stage := GameState.catalog.stages[0]
	GameState.save.cleared[stage.id] = true
	for owned: PlayerSave.OwnedTroop in GameState.save.troops.values():
		owned.level = 10
	GameState.commit()
	var gold := GameState.save.gold
	screen.pick_stage(stage)
	var repeat_button := H.button_starting(screen, "Repeat ×5")
	repeat_button.pressed.emit()
	repeat_button.pressed.emit()
	await runner.simulate_frames(12)
	assert_int(GameState.save.gold - gold).is_equal(5 * stage.gold)
	assert_str(screen.get("_panel").repeat_label.text).contains("5 wins")


func test_stages_repeat_x10_stops_on_the_first_loss() -> void:
	for stage: StageData in GameState.catalog.stages:
		GameState.save.cleared[stage.id] = true
	var runner := scene_runner("res://scenes/stages/stages.tscn")
	var screen: Node = runner.scene()
	var repeat_buttons := H.buttons(screen).filter(
		func(candidate: Button) -> bool: return candidate.text == "Repeat ×10"
	)
	var last_stage_repeat: Button = repeat_buttons.back()
	var gold := GameState.save.gold
	Missions.sync(GameState.save, Clock.today() - 1)
	last_stage_repeat.pressed.emit()
	await runner.simulate_frames(3)
	assert_int(GameState.save.daily_base.FIGHT_BATTLES).is_equal(0)
	assert_str(screen.get("_panel").repeat_label.text).contains("0 wins")
	assert_bool(screen.get("_results").visible).is_true()
	assert_bool(H.chip_texts(screen.get("_results")).is_empty()).is_true()
	assert_int(GameState.save.gold).is_equal(gold)
	assert_bool(H.button_starting(screen, "Stop").is_visible_in_tree()).is_false()
	assert_int(GameState.save.battles_lost).is_equal(1)
	assert_bool(GameState.load_game()).is_true()
	assert_int(GameState.save.battles_lost).is_equal(1)


func test_settings_speed_buttons_are_mutually_exclusive() -> void:
	var runner := scene_runner("res://scenes/settings/settings.tscn")
	var screen: Node = runner.scene()
	var speed_1 := H.button_starting(screen, "1x")
	var speed_2 := H.button_starting(screen, "2x")
	var speed_3 := H.button_starting(screen, "3x")
	assert_bool(speed_1.button_pressed).is_true()
	speed_2.button_pressed = true
	assert_bool(speed_1.button_pressed).is_false()
	speed_3.button_pressed = true
	assert_bool(speed_2.button_pressed).is_false()
	assert_bool(speed_3.button_pressed).is_true()


func test_settings_keyboard_volume_applies_and_saves_without_losing_focus() -> void:
	var runner := scene_runner("res://scenes/settings/settings.tscn")
	var screen: Node = runner.scene()
	var slider: HSlider = screen.find_children("*", "HSlider", true, false)[0]
	var volume_db := AudioServer.get_bus_volume_db(0)
	slider.grab_focus()
	await runner.simulate_key_pressed(KEY_LEFT)
	assert_bool(slider.has_focus()).is_true()
	await runner.simulate_key_pressed(KEY_LEFT)
	assert_float(slider.value).is_equal_approx(0.9, 0.001)
	assert_float(GameState.save.volume).is_equal_approx(0.9, 0.001)
	assert_float(AudioServer.get_bus_volume_db(0)).is_equal_approx(linear_to_db(0.9), 0.001)
	assert_bool(GameState.load_game()).is_true()
	assert_float(GameState.save.volume).is_equal_approx(0.9, 0.001)
	AudioServer.set_bus_volume_db(0, volume_db)


func test_troops_opens_with_an_empty_collection() -> void:
	GameState.save.troops.clear()
	GameState.save.team.fill(&"")
	var runner := scene_runner("res://scenes/troops/troops.tscn")
	var labels: Array[Node] = runner.scene().find_children("*", "Label", true, false)
	var texts := labels.map(func(node: Label) -> String: return node.text)
	assert_array(texts).contains(["No troops owned."])


func test_settings_cheats_and_speed() -> void:
	var runner := scene_runner("res://scenes/settings/settings.tscn")
	var crystals := GameState.save.crystals
	H.button_starting(runner.scene(), "+1000 Crystals").pressed.emit()
	assert_int(GameState.save.crystals).is_equal(crystals + 1000)
	H.button_starting(runner.scene(), "3x").grab_focus()
	await runner.simulate_key_pressed(KEY_ENTER)
	assert_float(GameState.save.battle_speed).is_equal(3.0)
	assert_bool(H.button_starting(runner.scene(), "3x").button_pressed).is_true()
	H.button_starting(runner.scene(), "Reduce effects").toggled.emit(true)
	assert_bool(GameState.save.reduce_effects).is_true()


func test_stage_battle_applies_rewards() -> void:
	GameState.save.battle_speed = 3.0
	GameState.pending_stage = GameState.catalog.stages[0]
	var runner := scene_runner("res://scenes/battle/battle.tscn")
	var battle: BattleScreen = runner.scene()
	assert_object(GameState.pending_stage).is_null()
	assert_str(battle.get_node("%AgainButton").text).is_equal("Continue")
	assert_float(Engine.time_scale).is_equal(3.0)
	battle.set_speed(40.0)
	await assert_signal(battle).wait_until(60000).is_emitted("playback_finished")
	var won := battle.sim.winner == BattleSim.ATTACKER
	assert_bool(GameState.save.cleared.has(&"stage_01")).is_equal(won)


func test_index_shows_every_troop_and_marks_owned() -> void:
	var runner := scene_runner("res://scenes/index/index.tscn")
	var screen: Node = runner.scene()
	var total := GameState.catalog.troops.size()
	var owned := GameState.save.troops.size()
	# Only cards near the visible part are built; scrolling builds the rest.
	await runner.simulate_frames(30)
	var cards: Dictionary = screen._troop_cards
	assert_int(cards.size()).is_between(9, total / 2)
	var list: ScrollContainer = (
		cards.values()[0].get_parent().get_parent().get_parent().get_parent()
	)
	while cards.size() < total and list.scroll_vertical < list.get_v_scroll_bar().max_value:
		var before := list.scroll_vertical
		list.scroll_vertical += 400
		await runner.simulate_frames(15)
		if list.scroll_vertical == before:
			break
	assert_int(cards.size()).is_equal(total)
	var collected: Label = screen.find_child("Collected", true, false)
	assert_str(collected.text).is_equal("%d / %d collected" % [owned, total])
	var is_unowned := func(id: StringName) -> bool: return not GameState.save.troops.has(id)
	var unowned: StringName = GameState.catalog.troops.keys().filter(is_unowned)[0]
	screen.select(unowned)
	var chip: PanelContainer = screen.find_child("OwnedChip", true, false)
	assert_str(chip.get_meta(&"label").text).is_equal("Not owned yet")
	var catalog := GameState.catalog
	screen.call("select", catalog.balance.starter_team[0].id)
	assert_str(H.labels(screen)).contains("Starter troop")
	assert_object(H.button_starting(screen, catalog.banner.display_name)).is_not_null()

	var boss_stage: StageData = catalog.chapters[1].stages[3]
	screen.call("select", boss_stage.boss_troop.id)
	assert_str(H.labels(screen)).contains("First clear")
	assert_object(H.button_starting(screen, boss_stage.display_name)).is_not_null()
	assert_object(H.button_starting(screen, catalog.banner.display_name)).is_null()


## The Families pages show one family at a time, so this turns pages until `member` is there.
func _turn_to_member(screen: Node, member: String) -> Button:
	for i in GameState.catalog.balance.families.size():
		var found := screen.find_child(member, true, false) as Button
		if found:
			return found
		(screen.find_child("NextPage", true, false) as Button).pressed.emit()
	return null


func test_index_tabs_and_family_links() -> void:
	var runner := scene_runner("res://scenes/index/index.tscn")
	var screen: Node = runner.scene()
	var page: Control = screen.get("_troops_page")
	H.button_starting(screen, "Gear").pressed.emit()
	assert_bool(page.visible).is_false()
	assert_str(H.labels(screen)).contains("Drops from: ")
	H.button_starting(screen, "Status effects").pressed.emit()
	assert_str(H.labels(screen)).contains("Skips its turns")
	H.button_starting(screen, "Families").pressed.emit()
	_turn_to_member(screen, "Member_ihara").pressed.emit()
	assert_int(screen.get("tab")).is_equal(0)
	assert_str(screen.get("selected")).is_equal(&"ihara")
	assert_object(screen.find_child("Beasts", true, false)).is_null()
	screen.call("select", &"anima_tamer")
	var beasts := H.labels(screen.find_child("Beasts", true, false))
	assert_str(beasts).contains("Anima Beast Bear")
	assert_str(beasts).contains("Anima Beast Tortoise")
	# Switching tabs keeps the Troops page; a save change rebuilds it.
	assert_object(screen.get("_troops_page")).is_same(page)
	assert_bool(page.visible).is_true()
	GameState.changed.emit()
	assert_object(screen.get("_troops_page")).is_not_same(page)
	GameState.save.battles_won = 3
	H.button_starting(screen, "Records").pressed.emit()
	var records: GridContainer = screen.find_child("RecordsGrid", true, false)
	assert_object(records).is_not_null()
	assert_str(H.labels(records)).contains("Battles won\n3")
