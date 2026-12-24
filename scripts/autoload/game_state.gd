extends Node
## Autoload "GameState": the player's save, the content catalog and screen hand-offs.
## Game rules live in scripts/meta; this node only holds state and does file I/O.

signal changed

const SAVE_PATH := "user://save.json"

var save: PlayerSave
var catalog: Catalog
## Seeded once per run. Battles take their own seeds from it.
var rng := RandomNumberGenerator.new()
## Set by the Stages screen before it opens the battle screen.
var pending_stage: StageData
## Set by the Index before it opens a source in Stages.
var pending_stage_preview: StageData
## Set by the Hub when clicking a deployed troop to inspect it in Troops.
var pending_troop_id: StringName = &""
## Set before opening the Battle screen to play a recorded battle without mutating the save.
var pending_replay: Dictionary = {}
## Screen to return to when leaving a replay (defaults to Index).
var replay_return_screen := ""
## Optional tab index for the Index screen to open on (-1 = default).
var pending_index_tab := -1
## Optional tab index for the Rival Duels screen to open on (-1 = default).
var pending_duel_tab := -1
var save_path := SAVE_PATH
## The moves between screens, drawn over everything.
var room_change: RoomChange
var _blocked_save_path := ""
## Resources loaded by `warm_up`, held so they stay in memory.
var _warm: Array[Resource] = []
var _warm_thread: Thread
var _quitting := false
var _save_warning: CanvasLayer


func _ready() -> void:
	rng.randomize()
	catalog = Catalog.load_default()
	if not load_game():
		new_game()
	elif (
		Missions.sync(save, Clock.today())
		or Idle.sync(save, Clock.now())
		or Duel.sync(save, Clock.today())
	):
		commit()
	apply_volume()
	room_change = RoomChange.new()
	add_child(room_change)


## A fresh save: starter troops and team, starting currencies.
func new_game() -> void:
	save = PlayerSave.fresh(catalog)
	apply_volume()
	commit()


## Saves and tells screens to refresh. Call after every change to `save`.
func commit() -> void:
	Missions.sync(save, Clock.today())
	Idle.sync(save, Clock.now())
	Duel.sync(save, Clock.today())
	_save_with_feedback()
	changed.emit()


func _save_with_feedback() -> void:
	if save_game():
		if _save_warning:
			_save_warning.hide()
		return
	if not _save_warning:
		_build_save_warning()
	_save_warning.show()


func _build_save_warning() -> void:
	_save_warning = CanvasLayer.new()
	_save_warning.name = "SaveWarning"
	_save_warning.layer = 10
	add_child(_save_warning)
	var panel := PanelContainer.new()
	_save_warning.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = -16
	panel.offset_bottom = -16
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var message := Label.new()
	message.text = "Save failed. Progress since the last save will be lost if you quit."
	row.add_child(message)
	var retry := Button.new()
	retry.name = "RetrySave"
	retry.text = "Retry Save"
	retry.pressed.connect(_save_with_feedback)
	row.add_child(retry)


func save_game() -> bool:
	if _blocked_save_path == save_path:
		return false
	var temporary := save_path + ".tmp"
	var previous := save_path + ".previous"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_error("Can't write %s: %s" % [temporary, error_string(FileAccess.get_open_error())])
		return false
	var content := JSON.stringify(save.to_dict(), "\t")
	var written := file.store_string(content)
	file.close()
	if not written or FileAccess.get_file_as_string(temporary) != content:
		push_error("Couldn't finish writing %s." % temporary)
		return false
	# Windows rename can delete an existing destination before moving the source.
	if FileAccess.file_exists(save_path):
		if DirAccess.rename_absolute(save_path, previous) != OK:
			push_error("Couldn't preserve the previous save at %s." % save_path)
			return false
	if DirAccess.rename_absolute(temporary, save_path) != OK:
		push_error("Couldn't replace %s. Any previous save is in %s." % [save_path, previous])
		return false
	if FileAccess.file_exists(previous):
		DirAccess.remove_absolute(previous)
	return true


## Returns false when there's no readable save, leaving `save` unchanged.
func load_game() -> bool:
	_blocked_save_path = ""
	for source: String in [save_path, save_path + ".previous"]:
		if FileAccess.file_exists(source):
			if _load_save_file(source):
				return true
			if _blocked_save_path == save_path:
				break
	return false


func _load_save_file(source: String) -> bool:
	var file := FileAccess.open(source, FileAccess.READ)
	if file == null:
		_blocked_save_path = save_path
		push_error("Can't read %s: %s" % [source, error_string(FileAccess.get_open_error())])
		return false
	var data: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	var loaded := PlayerSave.from_dict(data) if data is Dictionary else null
	if loaded == null or not _has_valid_content(loaded):
		var backup := source + ".bak"
		if DirAccess.rename_absolute(source, backup) == OK:
			push_error("Save file %s is corrupt. Kept as %s." % [source, backup])
		else:
			_blocked_save_path = save_path
			push_error(
				"Save file %s is corrupt and couldn't be backed up. Saving disabled." % source
			)
		return false
	save = loaded
	return true


func _has_valid_content(loaded: PlayerSave) -> bool:
	if loaded.troops.is_empty() or not _has_valid_focus(loaded.focus_family):
		return false
	for gear_id: StringName in loaded.gear.values():
		if not catalog.gear.has(gear_id):
			return false
	for level: int in loaded.gear_levels.values():
		if level > catalog.balance.gear_max_level:
			return false
	return loaded.troops.keys().all(
		func(id: StringName) -> bool: return _is_valid_troop(loaded, id)
	)


func _has_valid_focus(focus: StringName) -> bool:
	return (
		focus == &""
		or catalog.balance.families.any(func(f: FamilyData) -> bool: return f.id == focus)
	)


func _is_valid_troop(loaded: PlayerSave, id: StringName) -> bool:
	var owned: PlayerSave.OwnedTroop = loaded.troops[id]
	if not catalog.troops.has(id) or owned.stars > catalog.balance.max_stars:
		return false
	if owned.level > Upgrades.level_cap(owned, catalog.balance):
		return false
	for level: int in owned.skill_levels:
		if level > catalog.balance.skill_max_level:
			return false
	for slot: StringName in owned.gear:
		var piece: GearData = catalog.gear[loaded.gear[owned.gear[slot]]]
		if piece.slot != slot:
			return false
	return true


func apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(save.volume))
	AudioServer.set_bus_volume_db(
		AudioServer.get_bus_index(&"Music"), linear_to_db(save.music_volume)
	)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"SFX"), linear_to_db(save.sfx_volume))


## Loads `screens` and every troop portrait on a worker thread, so opening a screen for the first
## time doesn't freeze the game. Only the first call does anything.
func warm_up(screens: Array) -> void:
	# The headless dummy renderer's texture table isn't thread-safe.
	if _warm_thread or DisplayServer.get_name() == "headless":
		return
	var paths := screens.duplicate()
	for troop: TroopData in catalog.troops.values():
		if troop.art_path:
			paths.append(troop.art_path)
	_warm_thread = Thread.new()
	_warm_thread.start(_load_all.bind(paths), Thread.PRIORITY_LOW)


func _load_all(paths: Array) -> void:
	for path: String in paths:
		if _quitting:
			return
		_warm.append(load(path))


func _exit_tree() -> void:
	_quitting = true
	if _warm_thread:
		_warm_thread.wait_to_finish()


## Whether decorative motion may play: not with Reduce effects, and not without a display.
func animated() -> bool:
	return not save.reduce_effects and DisplayServer.get_name() != "headless"


func change_screen(path: String) -> void:
	if animated():
		room_change.go.call_deferred(path)
	else:
		get_tree().change_scene_to_file.call_deferred(path)
