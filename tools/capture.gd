extends Node
## Dev tool: screenshots every screen into a folder, using a throwaway save.
## Run: Godot --path . res://tools/capture.tscn -- <output dir>

const SAVE := "user://capture.json"
## Filter names for single Index tabs.
const INDEX_TABS := {
	"gear": 1, "families": 2, "effects": 3, "records": 4, "achievements": 5, "history": 6
}
const SCREENS := [
	["hub", "res://scenes/hub/hub.tscn"],
	["stages", "res://scenes/stages/stages.tscn"],
	["summon", "res://scenes/summon/summon.tscn"],
	["troops", "res://scenes/troops/troops.tscn"],
	["team", "res://scenes/team/team.tscn"],
	["index", "res://scenes/index/index.tscn"],
	["missions", "res://scenes/missions/missions.tscn"],
	["duel", "res://scenes/duel/duel.tscn"],
	["settings", "res://scenes/settings/settings.tscn"],
	["battle", "res://scenes/battle/battle.tscn"],
]


func _ready() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args else OS.get_user_data_dir() + "/captures"
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		push_error("Cannot create capture directory " + out)
		get_tree().quit(100)
		return
	GameState.save_path = SAVE
	if args.size() >= 3 and args[1] == "--bot":
		await _capture_bot(out, int(args[2]))
		return
	var only := _parse_flag_list(args, "--only")
	var sizes := _parse_sizes(_parse_flag_list(args, "--sizes"))
	GameState.new_game()
	var save := GameState.save
	for id: StringName in GameState.catalog.troops:
		Upgrades.add_troop(save, id, GameState.catalog.balance)
	save.crystals = 5000
	for gear_id: StringName in GameState.catalog.gear:
		save.add_gear(gear_id)
	var owned_list: Array = save.troops.values()
	for i in owned_list.size():
		(owned_list[i] as PlayerSave.OwnedTroop).dupes = i % 4
	var stages := GameState.catalog.stages
	for i in 4:
		save.cleared[stages[i].id] = true
	GameState.commit()
	if not only.is_empty():
		await _capture_filtered(out, only, sizes)
		DirAccess.remove_absolute(SAVE)
		get_tree().quit()
		return
	for entry: Array in SCREENS:
		var screen: Node = load(entry[1]).instantiate()
		get_tree().root.add_child(screen)
		if entry[0] == "summon":
			await _wait(0.4)
			_shot(out, "summon_spotlight")
			screen.call("pull", 10)
		await _wait(2.5 if entry[0] == "battle" else 1.5)
		_shot(out, entry[0])
		if entry[0] == "team":
			screen.call("auto_gear")
			await _wait(0.4)
			_shot(out, "team_auto_gear")
		if entry[0] == "index":
			for tab in [1, 2, 3, 4]:
				screen.call("show_tab", tab)
				await _wait(0.4)
				_shot(out, "index_tab_%d" % tab)
		if entry[0] == "stages":
			screen.call("preview", stages[4])
			await _wait(0.4)
			_shot(out, "stages_preview")
			screen.get("_preview").hide()
		if entry[0] == "summon":
			screen.call("show_history")
			await _wait(0.4)
			_shot(out, "summon_history")
		if entry[0] == "battle":
			Engine.time_scale = 8.0
			await screen.playback_finished
			Engine.time_scale = 1.0
			await _wait(0.8)
			_shot(out, "battle_end")
			screen.call("toggle_log")
			await _wait(0.4)
			_shot(out, "battle_log")
			screen.call("toggle_log")
			screen.call("start")
			await _wait(1.0)
			screen.call("skip")
			await _wait(0.8)
			_shot(out, "battle_skipped")
		screen.queue_free()
		await get_tree().process_frame
	# The Spire: sealed, then open with a boss floor and a battle on it.
	var spire_screen: Node = load("res://scenes/spire/spire.tscn").instantiate()
	get_tree().root.add_child(spire_screen)
	await _wait(0.5)
	_shot(out, "spire_sealed")
	save.cleared[GameState.catalog.spire.unlock_stage.id] = true
	save.spire_best = 9
	GameState.commit()
	spire_screen.call("select_floor", 10)
	await _wait(0.8)
	_shot(out, "spire_boss_floor")
	var suggestion := TeamSuggestion.offer(spire_screen, Spire.stage_for(10, GameState.catalog))
	await _wait(0.8)
	_shot(out, "spire_suggest")
	suggestion.hide()
	spire_screen.call("set_mode", true)
	await _wait(0.4)
	_shot(out, "spire_ascent_intro")
	spire_screen.call("begin_ascent")
	save.ascent_floor = 4
	save.ascent_boons = ["ember_heart"]
	save.ascent_offer = ["duelist", "keen_eye", "vampiric_pact"]
	GameState.commit()
	await _wait(0.6)
	_shot(out, "spire_ascent_offer")
	save.ascent_offer = []
	GameState.commit()
	await _wait(0.6)
	_shot(out, "spire_ascent_run")
	save.trial_record = 48250
	spire_screen.call("show_trial")
	await _wait(0.6)
	_shot(out, "spire_trial")
	spire_screen.queue_free()
	await get_tree().process_frame
	GameState.pending_stage = Trial.stage_for(GameState.catalog)
	var trial_battle: Node = load(SCREENS[-1][1]).instantiate()
	get_tree().root.add_child(trial_battle)
	await _wait(1.0)
	_shot(out, "trial_battle")
	trial_battle.call("skip")
	await _wait(0.8)
	_shot(out, "trial_result")
	trial_battle.queue_free()
	await get_tree().process_frame
	GameState.pending_stage = Spire.stage_for(10, GameState.catalog)
	var spire_battle: Node = load(SCREENS[-1][1]).instantiate()
	get_tree().root.add_child(spire_battle)
	await _wait(1.0)
	_shot(out, "spire_battle")
	spire_battle.queue_free()
	await get_tree().process_frame
	# One stage battle per chapter, to show each chapter's arena.
	for chapter in GameState.catalog.chapters:
		GameState.pending_stage = chapter.stages[1]
		var arena: Node = load(SCREENS[-1][1]).instantiate()
		get_tree().root.add_child(arena)
		await _wait(1.0)
		_shot(out, "arena_%s" % chapter.id)
		arena.queue_free()
		await get_tree().process_frame
	DirAccess.remove_absolute(SAVE)
	get_tree().quit()


func _wait(seconds: float) -> void:
	# The first frame after a load is long and would use up most of the timer.
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(out: String, shot_name: String) -> void:
	var path := out.path_join(shot_name + ".png")
	if get_viewport().get_texture().get_image().save_png(path) != OK:
		push_error("Could not save " + path)


func _capture_bot(out: String, run_seed: int) -> void:
	var frames: Array[Dictionary] = []
	var bot := PlaytestBot.new(GameState.catalog, "spread", run_seed)
	var reward_rng := bot.rng
	bot.milestone.connect(
		func(kind: String, account: PlayerSave, stage: StageData, value: int) -> void:
			frames.append(
				{
					"kind": kind,
					"save": account.to_dict().duplicate(true),
					"stage": stage,
					"value": value,
					"rng_state": reward_rng.state
				}
			)
	)
	var report := bot.run()
	for frame in frames:
		GameState.save = PlayerSave.from_dict(frame.save)
		GameState.rng.state = frame.rng_state
		var stage: StageData = frame.stage
		match frame.kind:
			"summon":
				var summon := _open("summon")
				summon.call("pull", 1)
				await _wait(0.6)
				_shot(out, "first_summon")
				await _close(summon)
			"repeat":
				var stages := _open("stages")
				await stages.call("repeat", stage, 5)
				await _wait(0.4)
				_shot(out, "repeat_results")
				await _close(stages)
			"battle":
				GameState.pending_stage = stage
				var battle: BattleScreen = load("res://scenes/battle/battle.tscn").instantiate()
				battle.battle_seed = frame.value
				add_child(battle)
				await _wait(0.2)
				_shot(out, "%s_start" % stage.id)
				battle.set_speed(50)
				await battle.playback_finished
				battle.set_speed(1)
				await _wait(0.4)
				_shot(out, "%s_result" % stage.id)
				await _close(battle)
	GameState.save = bot.save
	var troops := _open("troops")
	await _wait(0.5)
	_shot(out, "troops_details")
	await _close(troops)
	get_tree().quit(0 if report.status == "complete" else 100)


func _open(screen_name: String) -> Node:
	var screen: Node = load("res://scenes/%s/%s.tscn" % [screen_name, screen_name]).instantiate()
	add_child(screen)
	return screen


func _close(screen: Node) -> void:
	screen.queue_free()
	await get_tree().process_frame


func _parse_flag_list(args: PackedStringArray, flag: String) -> PackedStringArray:
	for i in args.size() - 1:
		if args[i] == flag:
			return args[i + 1].split(",", false)
	return PackedStringArray()


func _parse_sizes(raw: PackedStringArray) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for token in raw:
		var parts := token.strip_edges().to_lower().split("x")
		if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
			out.append(Vector2i(int(parts[0]), int(parts[1])))
	if out.is_empty():
		out.append(Vector2i(1280, 720))
	return out


## Leaves `screen` on the squad-versus-rival view, after shots of the steps before it.
func _capture_draft(out: String, screen: Node) -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	screen.call("show_tab", DraftPanel.TAB)
	await _wait(0.4)
	_shot(out, "draft_cover")
	Draft.start(save, catalog, 7)
	while Draft.phase(save, catalog.balance) == Draft.Phase.PICKING:
		if save.draft_team.size() == 2:
			screen.call("refresh")
			await _wait(0.4)
			_shot(out, "draft_pick")
		Draft.pick(save, StringName(save.draft_offer[0]), catalog)
	Draft.resolve(save, true, catalog)
	screen.call("refresh")
	await _wait(0.4)
	_shot(out, "draft_reinforce")
	Draft.skip_offer(save, catalog.balance)
	screen.call("refresh")
	await _wait(0.4)


## Every chapter's road with its first six stages cleared, then leaves the chapter windows open.
func _capture_roads(out: String, screen: Node) -> void:
	var save := GameState.save
	for i in GameState.catalog.chapters.size():
		for stage in GameState.catalog.chapters[i].stages.slice(0, 6):
			save.cleared[stage.id] = true
		if i:
			for stage in GameState.catalog.chapters[i - 1].stages:
				save.cleared[stage.id] = true
		GameState.commit()
		screen.call("select_chapter", i)
		await _wait(0.4)
		_shot(out, "road_%d" % (i + 1))
	screen.call("show_chapters")
	await _wait(0.4)


func _capture_filtered(out: String, only: PackedStringArray, sizes: Array[Vector2i]) -> void:
	var multi_size := sizes.size() > 1
	var lookup := {}
	for entry: Array in SCREENS:
		lookup[entry[0]] = entry[1]
	lookup["spire"] = "res://scenes/spire/spire.tscn"
	lookup["battle_orders"] = lookup["battle"]
	lookup["draft"] = lookup["duel"]
	lookup["stairs"] = lookup["spire"]
	lookup["story"] = lookup["index"]
	lookup["chapters"] = lookup["stages"]
	lookup["sealed"] = lookup["spire"]
	lookup["trial"] = lookup["spire"]
	lookup["rivals"] = lookup["duel"]
	lookup["practice"] = lookup["duel"]
	for index_tab: String in INDEX_TABS:
		lookup[index_tab] = lookup["index"]
	for name_token in only:
		var key := name_token.strip_edges()
		var path: String = lookup.get(key, key if key.begins_with("res://") else "")
		if path.is_empty():
			push_error("Unknown capture screen: " + key)
			continue
		if key in ["spire", "trial"]:
			GameState.save.cleared[GameState.catalog.spire.unlock_stage.id] = true
			GameState.save.spire_best = 9
			GameState.commit()
		if key == "rivals":
			for stage in GameState.catalog.stages.slice(
				0, GameState.catalog.balance.duel_unlock_cleared
			):
				GameState.save.cleared[stage.id] = true
			GameState.commit()
		if key == "history":
			_fill_history()
		var screen: Node = load(path).instantiate()
		get_tree().root.add_child(screen)
		await _wait(1.5)
		if key == "rivals":
			_shot(out, "rivals_new")
			var rival := Duel.rival(GameState.save, GameState.catalog, GameState.save.duel_day, 1)
			GameState.save.duel_used = 2
			Duel.resolve(GameState.save, rival, true, GameState.catalog)
			GameState.commit()
			await _wait(1.8)  # the smoke clears
		if key == "trial":
			screen.call("show_trial")
		if key == "practice":
			screen.call("show_tab", 1)
		if key in INDEX_TABS:
			screen.call("show_tab", INDEX_TABS[key])
			await _wait(0.6)  # the page turns
		if key == "stairs":
			GameState.save.cleared[GameState.catalog.spire.unlock_stage.id] = true
			Ascent.start(GameState.save, 7)
			# The fullest left column: a late floor with many boons.
			GameState.save.ascent_floor = 13
			for boon in GameState.catalog.boons.slice(0, 7):
				GameState.save.ascent_boons.append(String(boon.id))
			screen.call("set_mode", true)
			screen.call("take_stair", true)
			await _wait(0.4)
		if key == "story":
			var catalog := GameState.catalog
			for stage in catalog.chapters[0].stages:
				GameState.save.cleared[stage.id] = true
			screen.call("show_tab", 7)
			await _wait(0.4)
			_shot(out, "chronicle")
			var player := StoryPlayer.open(screen, catalog.story[2])
			for i in 3:
				player.advance()
			await _wait(4.0)
		if key == "draft":
			await _capture_draft(out, screen)
		if key == "team":
			(screen.find_child("Slot3", true, false) as TroopCard).pressed.emit()
			await _wait(0.2)
			_shot(out, "team_slot_chosen")
			for id: StringName in GameState.catalog.troops:
				Upgrades.add_troop(GameState.save, id, GameState.catalog.balance)
			GameState.save.team[GameState.save.team.find(&"")] = &"oathkeeper_brann"
			GameState.commit()
			await _wait(0.4)
			_shot(out, "team_full")
			var family := screen.find_child("Family_hollowborn", true, false) as Button
			family.button_pressed = true
			family.pressed.emit()
			await _wait(0.3)
			_shot(out, "team_family")
			var hover := InputEventMouseMotion.new()
			var target := screen.find_child("Pick_cinder_ghoul", true, false) as Control
			hover.position = target.get_global_rect().get_center()
			hover.global_position = hover.position
			for i in 3:
				hover.position.x += 1
				get_tree().root.push_input(hover.duplicate(), true)
				await _wait(0.1)
			await _wait(1.0)
			_shot(out, "team_hover")
			screen.call("refresh")
		if key == "troops":
			_shot(out, "troops_new")
			# The fullest side panel: a team member with a piece in every slot.
			var id := GameState.save.team[0]
			for piece: StringName in GameState.catalog.gear:
				var uid := GameState.save.add_gear(piece)
				Upgrades.equip(GameState.save, id, uid, GameState.catalog)
			GameState.commit()
			screen.call("select", id)
			await _wait(0.6)
		if key == "summon":
			for i in range(1, GameState.catalog.banners.size()):
				screen.call("select_banner", i)
				await _wait(0.3)
				_shot(out, "summon_banner_%d" % i)
			screen.call("pull", 10)
			await _wait(2.5)
			_shot(out, "summon_results")
			screen.call("select_banner", 0)
			await _wait(0.2)
		if key == "chapters":
			await _capture_roads(out, screen)
		if key == "battle_orders":
			screen.get("_orders").pick(GameState.catalog.order(&"focus_fire"))
			await _wait(0.4)
			_shot(out, "battle_order_target")
			screen.get("_orders").take_target(screen.get("sim").units[-1])
			await _wait(1.6)
		for sz in sizes:
			get_tree().root.size = sz
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var label := key if not key.begins_with("res://") else key.get_file().get_basename()
			var shot_name := "%s_%dx%d" % [label, sz.x, sz.y] if multi_size else label
			_shot(out, shot_name)
		screen.queue_free()
		await get_tree().process_frame


## Three finished battles for the Index History page.
func _fill_history() -> void:
	var catalog := GameState.catalog
	for i in 3:
		var stage: StageData = catalog.chapters[0].stages[i * 4]
		var allies := StageFlow.player_team(GameState.save, catalog)
		var foes := StageFlow.enemy_team(stage, catalog.balance)
		var sim := BattleSim.new(allies, foes, i, catalog.balance)
		sim.run()
		BattleHistory.record(GameState.save, stage, allies, foes, sim, i, catalog, 1000)
