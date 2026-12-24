extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")
const GAME_STATE := preload("res://scripts/autoload/game_state.gd")
const TEST_PATH := "user://m8_meta_test_save.json"


func after_test() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	DirAccess.remove_absolute(TEST_PATH + ".bak")
	DirAccess.remove_absolute(TEST_PATH + ".tmp")
	DirAccess.remove_absolute(TEST_PATH + ".previous")


func test_round_trip_through_json_keeps_everything() -> void:
	var catalog := Catalog.load_default()
	var save := H.new_save(catalog)
	save.pity = {"standard": 7}
	save.featured_due = {"astral_conclave": true}
	save.cleared[&"stage_01"] = true
	save.volume = 0.5
	save.music_volume = 0.25
	save.sfx_volume = 0.75
	save.reduce_effects = true
	save.add_history(&"standard", &"cinder_ghoul", "new", 1_700_000_000)
	var uid := save.add_gear(&"weapon_t1")
	Upgrades.equip(save, &"cinder_ghoul", uid, catalog)
	var owned: PlayerSave.OwnedTroop = save.troops[&"cinder_ghoul"]
	owned.level = 12
	owned.stars = 1
	owned.dupes = 2
	owned.skill_levels[1] = 3

	var loaded := PlayerSave.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))

	assert_dict(loaded.to_dict()).is_equal(save.to_dict())
	var loaded_owned: PlayerSave.OwnedTroop = loaded.troops[&"cinder_ghoul"]
	assert_int(loaded_owned.level).is_equal(12)
	assert_int(loaded_owned.skill_levels[1]).is_equal(3)
	assert_int(loaded_owned.gear[&"weapon"]).is_equal(uid)
	assert_str(loaded.team[0]).is_equal(&"cinder_ghoul")
	assert_bool(loaded.cleared.has(&"stage_01")).is_true()
	assert_float(loaded.music_volume).is_equal(0.25)
	assert_float(loaded.sfx_volume).is_equal(0.75)
	assert_bool(loaded.reduce_effects).is_true()
	assert_int(loaded.history["standard"][0].time).is_equal(1_700_000_000)


func test_legacy_troop_defaults_to_unfavorited() -> void:
	var loaded := PlayerSave.from_dict({"troops": {"cinder_ghoul": {}}})
	assert_bool(loaded.troops[&"cinder_ghoul"].favorite).is_false()
	assert_object(PlayerSave.from_dict({"troops": {"cinder_ghoul": {"favorite": 1}}})).is_null()


func test_new_player_start() -> void:
	var save := H.new_save(Catalog.load_default())
	assert_int(save.troops.size()).is_equal(3)
	assert_int(save.crystals).is_equal(1000)
	assert_array(save.team).is_equal(
		[&"cinder_ghoul", &"mist_initiate", &"", &"greenbook_freshman"]
	)


func _state() -> Node:
	var state: Node = auto_free(GAME_STATE.new())
	state.save_path = TEST_PATH
	state.catalog = Catalog.load_default()
	return state


func test_game_state_saves_and_reloads() -> void:
	var state := _state()
	state.new_game()
	state.save.gold = 4321
	state.commit()
	state.save = null
	assert_bool(state.load_game()).is_true()
	assert_int(state.save.gold).is_equal(4321)


func test_failed_autosave_warns_and_can_retry_pending_progress() -> void:
	var state := _state()
	state.new_game()
	var previous := FileAccess.get_file_as_string(TEST_PATH)
	assert_int(DirAccess.make_dir_absolute(TEST_PATH + ".tmp")).is_equal(OK)
	state.save.gold = 4321
	state.commit()
	var warning := state.get_node_or_null("SaveWarning") as CanvasLayer
	assert_object(warning).is_not_null()
	DirAccess.remove_absolute(TEST_PATH + ".tmp")
	if warning == null:
		return
	assert_bool(warning.visible).is_true()
	assert_int(state.save.gold).is_equal(4321)
	assert_str(FileAccess.get_file_as_string(TEST_PATH)).is_equal(previous)
	var retry := warning.find_child("RetrySave", true, false) as Button
	retry.pressed.emit()
	assert_bool(warning.visible).is_false()
	assert_bool(state.load_game()).is_true()
	assert_int(state.save.gold).is_equal(4321)


func test_corrupt_save_is_kept_as_backup() -> void:
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("not json {")
	file.close()
	var state := _state()
	assert_bool(state.load_game()).is_false()
	assert_bool(FileAccess.file_exists(TEST_PATH + ".bak")).is_true()


func test_json_object_with_invalid_troop_entry_is_kept_as_backup() -> void:
	var state := _state()
	state.new_game()
	var original: PlayerSave = state.save
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string('{"gold": 4321, "troops": {"cinder_ghoul": []}}')
	file.close()
	assert_bool(state.load_game()).is_false()
	assert_bool(FileAccess.file_exists(TEST_PATH + ".bak")).is_true()
	assert_object(state.save).is_same(original)


func test_load_clears_duplicate_and_unowned_team_slots() -> void:
	var loaded := (
		PlayerSave
		. from_dict(
			{
				"troops": {"cinder_ghoul": {}, "mist_initiate": {}},
				"team":
				["cinder_ghoul", "cinder_ghoul", "pale_saint", "mist_initiate", "mist_initiate"],
			}
		)
	)
	assert_array(loaded.team).is_equal([&"cinder_ghoul", &"", &"", &"mist_initiate"])
	assert_bool(loaded.reduce_effects).is_false()
	assert_array(loaded.troops[&"cinder_ghoul"].skill_levels).is_equal([1, 1])


func test_load_derives_next_gear_uid_when_missing() -> void:
	var loaded := PlayerSave.from_dict({"gear": {"1": "weapon_t1"}})
	assert_int(loaded.add_gear(&"armor_t1")).is_equal(2)
	assert_dict(loaded.gear).is_equal({1: &"weapon_t1", 2: &"armor_t1"})


func test_load_rejects_bad_numbers_and_truncated_skill_levels() -> void:
	_check_count_fields()
	assert_object(PlayerSave.from_dict({"gold": -1})).is_null()
	assert_object(PlayerSave.from_dict({"pity": 2.5})).is_null()
	assert_object(PlayerSave.from_dict({"pity": {"standard": -1}})).is_null()
	assert_object(PlayerSave.from_dict({"featured_due": {"astral_conclave": 1}})).is_null()
	assert_dict(PlayerSave.from_dict({}).featured_due).is_empty()
	# Saves before Update 039 kept one pity number; it becomes the Standard Banner's.
	assert_dict(PlayerSave.from_dict({"pity": 12.0}).pity).is_equal({"standard": 12})
	(
		assert_object(PlayerSave.from_dict({"troops": {"cinder_ghoul": {"skill_levels": [1]}}}))
		. is_null()
	)


## Every COUNT_FIELDS entry round-trips, and a negative, fractional or non-number value rejects the
## save.
func _check_count_fields() -> void:
	var save := PlayerSave.new()
	for i in PlayerSave.COUNT_FIELDS.size():
		save.set(PlayerSave.COUNT_FIELDS[i], i + 7)
	var loaded := PlayerSave.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	for i in PlayerSave.COUNT_FIELDS.size():
		var key := PlayerSave.COUNT_FIELDS[i]
		assert_int(loaded.get(key)).override_failure_message(key).is_equal(i + 7)
		for bad: Variant in [-1, 1.5, "3", []]:
			assert_object(PlayerSave.from_dict({key: bad})).override_failure_message(key).is_null()


func test_load_rejects_missing_inventory_copy() -> void:
	var data := {"troops": {"cinder_ghoul": {"gear": {"weapon": 1}}}}
	assert_object(PlayerSave.from_dict(data)).is_null()


func test_load_rejects_troop_missing_from_catalog() -> void:
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string('{"troops": {"missing_troop": {}}, "team": ["missing_troop"]}')
	file.close()
	var state := _state()
	assert_bool(state.load_game()).is_false()
	assert_bool(FileAccess.file_exists(TEST_PATH + ".bak")).is_true()


func test_save_failure_preserves_last_good_file() -> void:
	var state := _state()
	state.new_game()
	var before := FileAccess.get_file_as_string(TEST_PATH)
	assert_int(DirAccess.make_dir_absolute(TEST_PATH + ".tmp")).is_equal(OK)
	state.save.gold = 4321
	assert_bool(state.save_game()).is_false()
	assert_str(FileAccess.get_file_as_string(TEST_PATH)).is_equal(before)


func test_load_recovers_previous_save_after_interrupted_replace(
	primary: String, _test_parameters := [[""], ["corrupt"], ["{}"]]
) -> void:
	var state := _state()
	state.new_game()
	state.save.gold = 4321
	state.commit()
	assert_int(DirAccess.rename_absolute(TEST_PATH, TEST_PATH + ".previous")).is_equal(OK)
	if primary:
		var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
		file.store_string(primary)
		file.close()
	state.save = null
	assert_bool(state.load_game()).is_true()
	assert_object(state.save).is_not_null()
	if state.save == null:
		return
	assert_int(state.save.gold).is_equal(4321)
	if primary:
		assert_str(FileAccess.get_file_as_string(TEST_PATH + ".bak")).is_equal(primary)
	assert_bool(state.save_game()).is_true()
	assert_bool(FileAccess.file_exists(TEST_PATH)).is_true()
	state.save = null
	assert_bool(state.load_game()).is_true()
	assert_int(state.save.gold).is_equal(4321)


func test_failed_backup_does_not_overwrite_corrupt_file() -> void:
	var text := "corrupt save"
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	assert_int(DirAccess.make_dir_absolute(TEST_PATH + ".bak")).is_equal(OK)
	var state := _state()
	assert_bool(state.load_game()).is_false()
	state.new_game()
	assert_str(FileAccess.get_file_as_string(TEST_PATH)).is_equal(text)


func test_new_game_applies_default_volume() -> void:
	AudioServer.set_bus_volume_db(0, -30.0)
	var state := _state()
	state.new_game()
	assert_float(AudioServer.get_bus_volume_db(0)).is_equal_approx(
		linear_to_db(state.save.volume), 0.01
	)
	AudioServer.set_bus_volume_db(0, 0.0)


func test_load_rejects_malformed_history() -> void:
	var data := H.new_save(Catalog.load_default()).to_dict()
	data.history = {"standard": [{"n": 1, "troop": 5, "result": "new", "time": 0}]}
	assert_object(PlayerSave.from_dict(data)).is_null()
	data.history = {"standard": "oops"}
	assert_object(PlayerSave.from_dict(data)).is_null()
	var good := {"n": 1, "troop": "cinder_ghoul", "result": "new", "time": 0, "offset": -18000}
	var entries: Array = ["bad"]
	for i in PlayerSave.HISTORY_SIZE:
		entries.append(good)
	data.history = {"standard": entries}
	assert_object(PlayerSave.from_dict(data)).is_null()
	entries[0] = good.merged({"offset": 999999}, true)
	assert_object(PlayerSave.from_dict(data)).is_null()
	entries[0] = good
	var loaded := PlayerSave.from_dict(JSON.parse_string(JSON.stringify(data)))
	assert_int(loaded.history["standard"].size()).is_equal(PlayerSave.HISTORY_SIZE)
	assert_int(loaded.history["standard"][0].offset).is_equal(-18000)
	data.erase("history")
	assert_dict(PlayerSave.from_dict(data).history).is_empty()


func test_set_team_slot_moves_a_troop_instead_of_duplicating_it() -> void:
	var save := H.new_save(Catalog.load_default())
	var first := save.team[0]
	save.set_team_slot(3, first)
	assert_str(save.team[3]).is_equal(first)
	assert_str(save.team[0]).is_equal(&"")
	save.set_team_slot(3, &"")
	assert_bool(save.team.has(first)).is_false()


func test_team_presets_save_load_and_round_trip() -> void:
	var save := H.new_save(Catalog.load_default())
	assert_bool(save.has_team_preset(0)).is_false()
	assert_bool(save.load_team_preset(0)).is_false()
	var original := save.team.duplicate()
	save.save_team_preset(0)
	assert_bool(save.has_team_preset(0)).is_true()
	save.team.fill(&"")
	assert_bool(save.load_team_preset(0)).is_true()
	assert_array(save.team).is_equal(original)
	var data: Dictionary = JSON.parse_string(JSON.stringify(save.to_dict()))
	var loaded := PlayerSave.from_dict(data)
	assert_bool(loaded.has_team_preset(0)).is_true()
	assert_array(loaded.team_presets[0]).is_equal(original)
	data.erase("team_presets")
	assert_bool(PlayerSave.from_dict(data).has_team_preset(0)).is_false()
