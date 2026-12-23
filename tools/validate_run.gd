extends SceneTree
## Headless validator for tools/validate.py. Args after --:
##   content            every data/ resource loads and the catalog's references make sense
##   save <path>        a save JSON parses and only names content that exists (read-only)
## Prints one "PROBLEM <where>: <what>" line per finding, then "Validation: N problem(s)".

const DATA_DIR := "res://data/"
const FAMILIES_DIR := "res://data/families/"
const SCENES_DIR := "res://scenes/"

var _problems := 0
## "kind:id" -> the first file that used it.
var _seen_ids := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "content"
	if mode == "content":
		_check_content()
	elif mode == "save" and args.size() > 1:
		_check_save(args[1])
	else:
		_problem("arguments", "expected 'content' or 'save <path>'")
	print("Validation: %d problem(s)" % _problems)
	quit(100 if _problems else 0)


func _problem(where: String, what: String) -> void:
	_problems += 1
	print("PROBLEM %s: %s" % [where, what])


func _check_content() -> void:
	var files := _resource_files(DATA_DIR)
	for path in files:
		if ResourceLoader.load(path) == null:
			_problem(path, "does not load")
	var catalog := Catalog.load_default()
	var families := {}
	for file in ResourceLoader.list_directory(FAMILIES_DIR):
		var family := load(FAMILIES_DIR + file) as FamilyData
		if family:
			families[family.id] = family
	_check_troops(catalog, families)
	_check_stages(catalog)
	_check_banner(catalog, families)
	_check_spire(catalog)
	for id: StringName in catalog.gear:
		var piece: GearData = catalog.gear[id]
		if piece.stats == null:
			_problem(piece.resource_path, "gear has no stats")
	var scenes := _scene_files(SCENES_DIR)
	for scene_path in scenes:
		if not (ResourceLoader.load(scene_path) is PackedScene):
			_problem(scene_path, "scene does not load")
	print(
		(
			(
				"Checked %d data files, %d scenes, %d troops, %d families, %d stages, %d gear, "
				+ "%d banners, %d boons, %d missions"
			)
			% [
				files.size(),
				scenes.size(),
				catalog.troops.size(),
				families.size(),
				catalog.stages.size(),
				catalog.gear.size(),
				catalog.banners.size(),
				catalog.boons.size(),
				catalog.missions.size(),
			]
		)
	)


func _check_troops(catalog: Catalog, families: Dictionary) -> void:
	for id: StringName in catalog.troops:
		var troop: TroopData = catalog.troops[id]
		var where := troop.resource_path
		if where.get_file().get_basename() != String(id):
			_problem(where, "id '%s' does not match the file name" % id)
		if not families.has(troop.family):
			_problem(where, "unknown family '%s'" % troop.family)
		if troop.rarity not in TroopData.RARITIES:
			_problem(where, "unknown rarity '%s'" % troop.rarity)
		if troop.role not in TroopData.ROLES:
			_problem(where, "unknown role '%s'" % troop.role)
		if troop.base_stats == null:
			_problem(where, "no base_stats")
		if troop.art == null:
			_problem(where, "no card art")
		for skill_name in ["basic", "skill_1", "skill_2", "passive"]:
			var skill: SkillData = troop.get(skill_name)
			if skill == null:
				_problem(where, "%s is empty" % skill_name)
			elif skill.effects.has(null):
				_problem(where, "%s has an empty effect entry" % skill_name)


func _check_stages(catalog: Catalog) -> void:
	var seen := {}
	for stage in catalog.stages:
		if stage == null:
			_problem("chapters", "a chapter lists an empty stage")
			continue
		var where := stage.resource_path
		if seen.has(stage.id):
			_problem(where, "duplicate stage id '%s' (also %s)" % [stage.id, seen[stage.id]])
		seen[stage.id] = where
		if stage.enemies.size() > PlayerSave.TEAM_SIZE:
			_problem(where, "more than %d enemy slots" % PlayerSave.TEAM_SIZE)
		if not stage.enemies.any(func(troop: TroopData) -> bool: return troop != null):
			_problem(where, "no enemies")
		if stage.affixes.size() > stage.enemies.size():
			_problem(where, "more affix slots than enemy slots")
		for slot in stage.affixes.size():
			if stage.affixes[slot] and (slot >= stage.enemies.size() or not stage.enemies[slot]):
				_problem(where, "affix on empty slot %d" % slot)
		if not stage.reference_team.any(func(troop: TroopData) -> bool: return troop != null):
			_problem(where, "no reference team")
		if stage.gear_drops.has(null):
			_problem(where, "empty gear drop entry")
		if stage.level < 1:
			_problem(where, "level must be at least 1")


func _check_banner(catalog: Catalog, families: Dictionary) -> void:
	for banner in catalog.banners:
		_check_one_banner(banner, catalog, families)


func _check_one_banner(banner: BannerData, catalog: Catalog, families: Dictionary) -> void:
	var where := banner.resource_path
	if banner.featured_family and not families.has(banner.featured_family):
		_problem(where, "unknown featured family '%s'" % banner.featured_family)
	if banner.featured_family and (banner.featured_share <= 0.0 or banner.featured_share >= 1.0):
		_problem(where, "featured_share must be between 0 and 1")
	for rarity: StringName in banner.rates:
		if StringName(rarity) not in TroopData.RARITIES:
			_problem(where, "rate for unknown rarity '%s'" % rarity)
	if StringName(banner.pity_rarity) not in TroopData.RARITIES:
		_problem(where, "unknown pity rarity '%s'" % banner.pity_rarity)
	for troop in banner.pool:
		if troop == null:
			_problem(where, "empty pool entry")
		elif not catalog.troops.has(troop.id):
			_problem(where, "pool troop '%s' is not in data/troops" % troop.id)
		elif not banner.rates.has(troop.rarity) and not banner.rates.has(String(troop.rarity)):
			_problem(where, "pool troop '%s' has a rarity with no rate" % troop.id)


## Spire tuning, Ascent boons and daily missions (added after the original validator).
func _check_spire(catalog: Catalog) -> void:
	var spire := catalog.spire
	var where := spire.resource_path
	if spire.unlock_stage and not catalog.stages.has(spire.unlock_stage):
		_problem(where, "unlock stage '%s' is not in a chapter" % spire.unlock_stage.id)
	for field in [
		"boss_every", "omen_every", "potions_per_floor_step", "shard_every", "boon_every"
	]:
		if int(spire.get(field)) < 1:
			_problem(where, "%s must be at least 1 (it divides floor numbers)" % field)
	if spire.boon_choices < 1 or spire.boon_choices > catalog.boons.size():
		_problem(where, "boon_choices must be 1 to the number of boons")
	var weights := {}
	for rarity in ["common", "rare", "epic"]:
		weights[rarity] = int(spire.get("boon_weight_" + rarity))
	for boon in catalog.boons:
		_check_unique_id(boon, "boon")
		if not weights.has(String(boon.rarity)):
			_problem(boon.resource_path, "unknown rarity '%s'" % boon.rarity)
		elif weights[String(boon.rarity)] < 1:
			_problem(boon.resource_path, "its rarity has offer weight 0, so it is never offered")
		if boon.bonuses.is_empty() or boon.bonuses.has(null):
			_problem(boon.resource_path, "no bonuses or an empty bonus entry")
	if catalog.balance.orders_per_battle < 1:
		_problem("res://data/balance.tres", "orders_per_battle must be at least 1")
	for order in catalog.orders:
		_check_unique_id(order, "order")
		if not order.skill and order.cooldown_cut <= 0 and not order.needs_target():
			_problem(order.resource_path, "the order does nothing")
	for mission in catalog.missions:
		_check_unique_id(mission, "mission")
		if mission.target < 1:
			_problem(mission.resource_path, "target must be at least 1")
		if mission.crystals + mission.gold + mission.xp_potions <= 0:
			_problem(mission.resource_path, "no reward")
	for achievement in catalog.achievements:
		_check_unique_id(achievement, "achievement")
		if achievement.goal < 0 or Achievements.goal(catalog, achievement) < 1:
			_problem(achievement.resource_path, "goal must be at least 1 (0 only for 'all' stats)")


func _check_unique_id(item: Resource, kind: String) -> void:
	var key := "%s:%s" % [kind, item.get("id")]
	if _seen_ids.has(key):
		_problem(item.resource_path, "duplicate %s id (also %s)" % [kind, _seen_ids[key]])
	_seen_ids[key] = item.resource_path


## Reads the file only; never writes, renames or backs it up.
func _check_save(path: String) -> void:
	if not FileAccess.file_exists(path):
		_problem(path, "file not found")
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		_problem(path, "not a JSON object")
		return
	var loaded := PlayerSave.from_dict(data)
	if loaded == null:
		_problem(path, "rejected by PlayerSave.from_dict (bad version, field or value)")
		return
	var state: Node = root.get_node("GameState")
	if not state.call("_has_valid_content", loaded):
		_problem(
			path, "names content that doesn't exist or breaks a cap (stars, level, skills, gear)"
		)
		return
	print(
		(
			"Save ok: %d troops, %d gear, %d stages cleared, gold %d, crystals %d"
			% [
				loaded.troops.size(),
				loaded.gear.size(),
				loaded.cleared.size(),
				loaded.gold,
				loaded.crystals,
			]
		)
	)


func _resource_files(dir: String) -> PackedStringArray:
	var result := PackedStringArray()
	for entry in ResourceLoader.list_directory(dir):
		if entry.ends_with("/"):
			result.append_array(_resource_files(dir + entry))
		elif entry.ends_with(".tres") or entry.ends_with(".res"):
			result.append(dir + entry)
	return result


func _scene_files(dir: String) -> PackedStringArray:
	var result := PackedStringArray()
	for entry in ResourceLoader.list_directory(dir):
		if entry.ends_with("/"):
			result.append_array(_scene_files(dir + entry))
		elif entry.ends_with(".tscn"):
			result.append(dir + entry)
	return result
