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
## Set by the Index before it opens a drop source in Stages.
var pending_stage_preview: StageData
var save_path := SAVE_PATH
var _blocked_save_path := ""


func _ready() -> void:
	rng.randomize()
	catalog = Catalog.load_default()
	if not load_game():
		new_game()
	apply_volume()


## A fresh save: starter troops and team, starting currencies.
func new_game() -> void:
	save = PlayerSave.fresh(catalog)
	apply_volume()
	commit()


## Saves and tells screens to refresh. Call after every change to `save`.
func commit() -> void:
	save_game()
	changed.emit()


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
	var source := save_path if FileAccess.file_exists(save_path) else save_path + ".previous"
	if not FileAccess.file_exists(source):
		return false
	var file := FileAccess.open(source, FileAccess.READ)
	if file == null:
		_blocked_save_path = save_path
		push_error("Can't read %s: %s" % [source, error_string(FileAccess.get_open_error())])
		return false
	var data: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	var loaded := PlayerSave.from_dict(data) if data is Dictionary else null
	if loaded == null or not _has_valid_content(loaded):
		var backup := save_path + ".bak"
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
	if not _has_valid_focus(loaded.focus_family):
		return false
	for gear_id: StringName in loaded.gear.values():
		if not catalog.gear.has(gear_id):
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


func change_screen(path: String) -> void:
	get_tree().change_scene_to_file.call_deferred(path)
