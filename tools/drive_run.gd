extends SceneTree
## Headless interactive UI flow driver for tools/drive.py.
## Loads a starting screen with a save preset and executes a sequence of steps
## (click, expect_scene, expect_text, expect_no_text, resize, wait, dump) without a window.
## Args after --: <start_screen> <preset:fresh|mid|endgame> <step1> [<step2> ...]

const SCREENS := {
	"hub": "res://scenes/hub/hub.tscn",
	"stages": "res://scenes/stages/stages.tscn",
	"summon": "res://scenes/summon/summon.tscn",
	"team": "res://scenes/team/team.tscn",
	"troops": "res://scenes/troops/troops.tscn",
	"index": "res://scenes/index/index.tscn",
	"missions": "res://scenes/missions/missions.tscn",
	"settings": "res://scenes/settings/settings.tscn",
	"spire": "res://scenes/spire/spire.tscn",
	"duel": "res://scenes/duel/duel.tscn",
	"battle": "res://scenes/battle/battle.tscn",
}
const SAVE_PATH := "user://drive.json"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		print("DRIVE ERROR: expected <start_screen> <preset> [steps...]")
		quit(2)
		return
	var start_key: String = args[0]
	var preset: String = args[1]
	var steps := args.slice(2)
	var start_path: String = SCREENS.get(
		start_key, start_key if start_key.begins_with("res://") else ""
	)
	if start_path.is_empty():
		print("DRIVE ERROR: unknown start screen " + start_key)
		quit(2)
		return

	_apply_preset(preset)
	change_scene_to_file(start_path)
	await scene_changed
	await process_frame
	await process_frame

	var log_steps: Array[Dictionary] = []
	var failed := false
	for raw_step: String in steps:
		var res := await _exec_step(raw_step)
		log_steps.append(res)
		if not res["ok"]:
			failed = true
			break

	DirAccess.remove_absolute(SAVE_PATH)
	var current_path := current_scene.scene_file_path if current_scene else ""
	var payload := {
		"ok": not failed,
		"preset": preset,
		"final_scene": current_path,
		"steps": log_steps,
	}
	print("JSON:" + JSON.stringify(payload))
	quit(100 if failed else 0)


func _apply_preset(preset: String) -> void:
	var gs: Node = root.get_node("GameState")
	gs.rng.seed = 0
	gs.save_path = SAVE_PATH
	gs.new_game()
	var save: PlayerSave = gs.save
	var catalog: Catalog = gs.catalog
	if preset == "mid" or preset == "endgame":
		var limit := 12 if preset == "mid" else catalog.troops.size()
		var added := 0
		for id: StringName in catalog.troops:
			Upgrades.add_troop(save, id, catalog.balance)
			added += 1
			if added >= limit:
				break
		save.crystals = 5000
		save.gold = 50000
		save.xp_potions = 100
		for gear_id: StringName in catalog.gear:
			save.add_gear(gear_id)
		var clears := 5 if preset == "mid" else catalog.stages.size()
		for i in mini(clears, catalog.stages.size()):
			save.cleared[catalog.stages[i].id] = true
		if preset == "endgame" and catalog.spire and catalog.spire.unlock_stage:
			save.cleared[catalog.spire.unlock_stage.id] = true
			save.spire_best = 15
	gs.commit()


func _exec_step(raw_step: String) -> Dictionary:
	var sep := raw_step.find(":")
	var op := raw_step if sep == -1 else raw_step.substr(0, sep)
	var arg := "" if sep == -1 else raw_step.substr(sep + 1)
	var res := {"step": raw_step, "ok": false, "detail": "unknown step op: " + op}
	match op:
		"click":
			res = await _step_click(raw_step, arg)
		"expect_scene":
			res = await _step_expect_scene(raw_step, arg)
		"expect_text":
			var found := _has_visible_text(arg)
			res = {
				"step": raw_step,
				"ok": found,
				"detail": "found '%s'" % arg if found else "visible text '%s' not found" % arg,
			}
		"expect_no_text":
			var found := _has_visible_text(arg)
			res = {
				"step": raw_step,
				"ok": not found,
				"detail":
				"absent '%s'" % arg if not found else "unexpected visible text '%s'" % arg,
			}
		"resize":
			res = await _step_resize(raw_step, arg)
		"wait":
			var frames := maxi(1, int(arg) if arg.is_valid_int() else 2)
			for _f in frames:
				await process_frame
			res = {"step": raw_step, "ok": true, "detail": "%d frame(s)" % frames}
		"dump":
			res = {
				"step": raw_step,
				"ok": true,
				"buttons": _visible_buttons(),
				"labels": _visible_labels(),
			}
	return res


func _step_click(raw_step: String, arg: String) -> Dictionary:
	var btn := _find_button(arg)
	if btn == null:
		return {
			"step": raw_step,
			"ok": false,
			"detail": "missing enabled button starting with '%s'" % arg,
		}
	var btn_text := btn.text
	btn.pressed.emit()
	await process_frame
	await process_frame
	return {"step": raw_step, "ok": true, "detail": "clicked '%s'" % btn_text}


func _step_expect_scene(raw_step: String, arg: String) -> Dictionary:
	var expected: String = SCREENS.get(arg, arg)
	for _f in 12:
		if current_scene and current_scene.scene_file_path == expected:
			return {"step": raw_step, "ok": true, "detail": expected}
		await process_frame
	var actual := current_scene.scene_file_path if current_scene else "<none>"
	return {
		"step": raw_step,
		"ok": false,
		"detail": "expected %s, got %s" % [expected, actual],
	}


func _step_resize(raw_step: String, arg: String) -> Dictionary:
	var parts := arg.to_lower().split("x")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return {"step": raw_step, "ok": false, "detail": "invalid size " + arg}
	root.size = Vector2i(int(parts[0]), int(parts[1]))
	await process_frame
	await process_frame
	return {"step": raw_step, "ok": true, "detail": arg}


func _find_button(label: String) -> Button:
	if current_scene == null:
		return null
	for node in current_scene.find_children("*", "Button", true, false):
		var btn := node as Button
		if btn and btn.text.begins_with(label) and btn.is_visible_in_tree() and not btn.disabled:
			return btn
	return null


func _has_visible_text(needle: String) -> bool:
	if current_scene == null:
		return false
	for node in current_scene.find_children("*", "Control", true, false):
		var ctrl := node as Control
		if not ctrl or not ctrl.is_visible_in_tree():
			continue
		if ctrl is Label and needle in (ctrl as Label).text:
			return true
		if ctrl is RichTextLabel and needle in (ctrl as RichTextLabel).text:
			return true
		if ctrl is Button and needle in (ctrl as Button).text:
			return true
	return false


func _visible_buttons() -> Array[String]:
	var out: Array[String] = []
	if current_scene == null:
		return out
	for node in current_scene.find_children("*", "Button", true, false):
		var btn := node as Button
		if btn and btn.is_visible_in_tree() and not btn.disabled and not btn.text.is_empty():
			out.append(btn.text)
	return out


func _visible_labels() -> Array[String]:
	var out: Array[String] = []
	if current_scene == null:
		return out
	for node in current_scene.find_children("*", "Label", true, false):
		var lbl := node as Label
		if lbl and lbl.is_visible_in_tree() and not lbl.text.is_empty():
			out.append(lbl.text)
	return out
