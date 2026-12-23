extends Node
## Dev tool: screenshots each troop's active skills mid-cast, a few frames per skill.
## Run: Godot --audio-driver Dummy --path . res://tools/vfx_capture.tscn -- <out dir> [troop_id ...]
## Or `-- <out dir> --statuses` for every status's lasting card visual, or `--passives` for
## each passive trigger's echo, or `--battle [8 ids]` for a frame every 0.4 s
## of a real battle.

const BATTLE := "res://scenes/battle/battle.tscn"
## Seconds after the cast starts at which each frame is taken.
const FRAMES := [0.12, 0.3, 0.42, 0.55, 0.7]


func _ready() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args else OS.get_user_data_dir() + "/vfx"
	DirAccess.make_dir_recursive_absolute(out)
	GameState.save_path = "user://vfx_capture.json"
	GameState.new_game()
	var catalog := GameState.catalog
	var ids: Array = args.slice(1) if args.size() > 1 else catalog.troops.keys()
	var all: Array = catalog.troops.values()
	if args.size() > 1 and args[1] == "--battle":
		var picked := args.slice(2)
		var fighters: Array = (
			Array(picked).map(func(id: String) -> TroopData: return catalog.troops[StringName(id)])
			if picked
			else all.filter(func(t: TroopData) -> bool: return t.rarity == &"legendary")
		)
		await _capture_battle(out, fighters)
		get_tree().quit()
		return
	if args.size() > 1 and args[1] in ["--statuses", "--passives"]:
		await _capture_statuses(out, all, args[1] == "--passives")
		get_tree().quit()
		return
	for id: StringName in ids:
		var troop: TroopData = catalog.troops[StringName(id)]
		var attackers: Array[TroopData] = [troop, all[1], all[2], all[3]]
		var defenders: Array[TroopData] = [all[4], all[5], all[6], all[7]]
		for idx in 2:
			var skill: SkillData = troop.skill_1 if idx == 0 else troop.skill_2
			if skill:
				await _capture(out, "%s_%d" % [id, idx + 1], attackers, defenders, skill)
	DirAccess.remove_absolute(GameState.save_path)
	get_tree().quit()


func _capture(
	out: String,
	shot: String,
	attackers: Array[TroopData],
	defenders: Array[TroopData],
	skill: SkillData
) -> void:
	var screen: BattleScreen = load(BATTLE).instantiate()
	screen.attackers = attackers
	screen.defenders = defenders
	screen.battle_seed = 7
	get_tree().root.add_child(screen)
	screen.set("_playback_id", screen.get("_playback_id") + 1)
	await _wait(0.5)
	var fresh := BattleSim.new(attackers, defenders, 7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var event := BattleEvent.new(BattleEvent.Type.SKILL_USED, 1)
	event.actor = 0
	event.skill_id = skill.id
	for unit in Targeting.pick(skill, fresh.units[0], fresh.units, rng):
		event.targets.append(unit.id)
	screen.call("_show", event)
	var elapsed := 0.0
	for i in FRAMES.size():
		await _wait(FRAMES[i] - elapsed)
		elapsed = FRAMES[i]
		var path := out.path_join("%s_f%d.png" % [shot, i])
		get_viewport().get_texture().get_image().save_png(path)
	screen.queue_free()
	await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _capture_statuses(out: String, all: Array, passives: bool) -> void:
	var screen: BattleScreen = load(BATTLE).instantiate()
	screen.attackers.assign(all.slice(0, 4))
	screen.defenders.assign(all.slice(4, 8))
	screen.battle_seed = 7
	get_tree().root.add_child(screen)
	screen.set("_playback_id", screen.get("_playback_id") + 1)
	await _wait(0.5)
	if passives:
		var tr := SkillData.Trigger
		# [owner, source, trigger]
		for echo: Array in [
			[4, 0, tr.ON_HIT],
			[1, 5, tr.ON_KILL],
			[2, 1, tr.ALLY_DEATH],
			[6, 7, tr.FAMILY_ALLY_SKILL],
			[3, -1, tr.BATTLE_START],
		]:
			var event := BattleEvent.new(BattleEvent.Type.PASSIVE_TRIGGERED, 1)
			event.actor = echo[0]
			event.target = echo[1]
			screen.get("_fx").show_passive_echo(event, echo[2])
		for i in 3:
			await _wait(0.12)
			get_viewport().get_texture().get_image().save_png(out.path_join("passives_%d.png" % i))
		screen.queue_free()
		return
	var st := EffectData.Status
	var plan := {
		0: [st.BURN],
		1: [st.STUN],
		2: [st.ATK_UP, st.DEF_UP],
		3: [st.SPD_UP],
		4: [st.DEF_DOWN],
		5: [st.ATK_DOWN, st.BURN],
		6: [st.SPD_DOWN, st.STUN],
		7: [st.ATK_DOWN],
	}
	for id: int in plan:
		for status: int in plan[id]:
			(screen.get("_cards")[id] as TroopCard).add_status(status)
	for i in 3:
		await _wait(0.35)
		get_viewport().get_texture().get_image().save_png(out.path_join("statuses_%d.png" % i))
	screen.queue_free()


func _capture_battle(out: String, fighters: Array) -> void:
	var screen: BattleScreen = load(BATTLE).instantiate()
	screen.attackers.assign(fighters.slice(0, 4))
	screen.defenders.assign(fighters.slice(4, 8))
	screen.battle_seed = 11
	get_tree().root.add_child(screen)
	for i in 40:
		await _wait(0.4)
		get_viewport().get_texture().get_image().save_png(out.path_join("battle_%02d.png" % i))
	screen.queue_free()
