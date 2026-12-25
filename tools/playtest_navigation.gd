extends SceneTree
## Exercises real scene changes in a separate process so Quit and Reset are testable.

var failed := false


func _initialize() -> void:
	_walk.call_deferred()


func _walk() -> void:
	root.get_node("GameState").rng.seed = 0
	change_scene_to_file("res://scenes/hub/hub.tscn")
	await scene_changed
	for entry: Array in [
		["Settings", "settings"],
		["Summon", "summon"],
		["Team", "team"],
		["Troops", "troops"],
		["Missions", "missions"],
		["The Spire", "spire"],
		["Rival Duels", "duel"],
		["Index", "index"],
		["Stages", "stages"],
	]:
		var page: String = entry[0]
		var dest: String = entry[1]
		await _navigate(page, dest)
		if failed:
			return
		match page:
			"Settings":
				for action in [
					"1x",
					"2x",
					"3x",
					"+1000 Crystals",
					"+10000 Gold",
					"+50",
					"+10 shards",
					"Unlock all",
					"Reset save"
				]:
					_press(action)
				var dialog: ConfirmationDialog = current_scene.get("_confirm")
				dialog.get_ok_button().pressed.emit()
				_press("+10 shards")
				_press("+10000 Gold")
				_press("+1000 Crystals")
			"Summon":
				_press("Rates")
				var rates: AcceptDialog = current_scene.find_child("SummonRates", true, false)
				if (
					failed
					or not rates
					or not rates.visible
					or not rates.find_child("cinder_ghoul", true, false)
				):
					if not failed:
						_fail("Summon odds did not show banner troops")
					return
				rates.hide()
				_press("Summon ×1")
				_press("Summon ×10")
				_press("History")
				var dialog: AcceptDialog = (
					current_scene.find_children("*", "AcceptDialog", true, false)[0]
				)
				dialog.get_ok_button().pressed.emit()
			"Team":
				var slot := current_scene.find_child("Slot0", true, false) as Control
				if not slot:
					_fail("Missing Front card")
					return
				slot.emit_signal("pressed")
				var pick := current_scene.find_child("Pick_mist_initiate", true, false) as Button
				if not pick or pick.disabled:
					_fail("Cannot swap Mist Initiate into Front")
					return
				pick.pressed.emit()
			"Troops":
				_press("Level up")
				_press("Star up")
				var confirm: ConfirmationDialog = current_scene.get("_confirm")
				confirm.get_ok_button().pressed.emit()
				_press("Upgrade")
			"Index":
				await _walk_index()
			"Stages":
				await _navigate("Fight", "battle")
				for action in ["1x", "2x", "3x", "Menu", "Retreat"]:
					_press(action)
				await _navigate("Continue", "stages")
		if failed:
			return
		await _navigate("Home", "hub")
		if failed:
			return
	print("Playtest reached Hub Quit")
	_press("Quit")
	await process_frame
	await process_frame
	push_error("Quit did not exit")
	quit(100)


func _walk_index() -> void:
	_press("Gear")
	_press("Families")
	# One family shows at a time, so turn pages to Ihara's.
	for page in root.get_node("GameState").catalog.balance.families.size():
		if current_scene.find_child("Member_ihara", true, false):
			break
		_press("NextPage")
	_press("Member_ihara")
	await _navigate("Standard Banner", "summon")
	if failed:
		return
	await _navigate("Home", "hub")
	await _navigate("Index", "index")
	var catalog: Catalog = root.get_node("GameState").catalog
	var boss_stage: StageData = catalog.chapters[1].stages[3]
	current_scene.call("show_troop", boss_stage.boss_troop.id)
	await _navigate(boss_stage.display_name, "stages")
	if failed:
		return
	var boss_preview: AcceptDialog = current_scene.get("_preview")
	if not boss_preview.visible or not boss_preview.title.ends_with(boss_stage.display_name):
		_fail("Recruitment source did not open its stage preview")
		return
	boss_preview.hide()
	await _navigate("Home", "hub")
	await _navigate("Index", "index")
	_press("Status effects")
	_press("Gear")
	await _navigate("1-1", "stages")
	if failed:
		return
	var preview: AcceptDialog = current_scene.get("_preview")
	if not preview.visible or not preview.title.ends_with("1-1 Ashen Gate"):
		_fail("Gear source did not open its stage preview")
		return
	preview.hide()


func _navigate(label: String, destination: String) -> void:
	_press(label)
	# By name: this script compiles before the autoloads that StoryPlayer needs exist.
	var story := current_scene.find_child("StoryPlayer", true, false)
	if story:
		story.call("end")
	for frame in 12:
		await process_frame
		if (
			current_scene
			and (
				current_scene.scene_file_path
				== "res://scenes/%s/%s.tscn" % [destination, destination]
			)
		):
			return
	_fail("No transition to " + destination)


func _press(label: String) -> void:
	for button: Button in current_scene.find_children("*", "Button", true, false):
		var matches := button.text.begins_with(label) or button.name == label
		if matches and button.is_visible_in_tree() and not button.disabled:
			button.pressed.emit()
			return
	_fail("Missing enabled button '%s' in %s" % [label, current_scene.scene_file_path])


func _fail(message: String) -> void:
	failed = true
	push_error(message)
	quit(100)
