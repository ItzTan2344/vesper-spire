class_name PlayerSave
extends RefCounted
## Everything the player owns. Pure data with JSON-safe to_dict()/from_dict().

const VERSION := 1
const TEAM_SIZE := 4
const PRESET_COUNT := 3
const BATTLE_SPEEDS := [1.0, 2.0, 3.0]
## Volume settings, each from 0 to 1.
const VOLUME_FIELDS := ["volume", "music_volume", "sfx_volume"]
## Summon history entries kept per banner. Older ones drop off.
const HISTORY_SIZE := 100
## Whole-number fields saved as-is. Each is written by `to_dict`, must be a non-negative whole
## number in the JSON (missing reads as 0), and is loaded back unchanged.
const COUNT_FIELDS: Array[String] = [
	"gold",
	"crystals",
	"xp_potions",
	"universal_shards",
	"battles_won",
	"battles_lost",
	"total_pulls",
	"spire_best",
	"ascent_floor",
	"ascent_seed",
	"ascent_best",
	"ascent_week_paid",
	"trial_week",
	"trial_best",
	"trial_record",
	"daily_day",
	"idle_since",
	"duel_day",
	"duel_used",
	"duel_rating",
	"draft_seed",
	"draft_wins",
	"draft_losses",
	"draft_best",
]


## Progress on one owned troop.
class OwnedTroop:
	extends RefCounted
	var level := 1
	var favorite := false
	var stars := 0
	## Unspent duplicates.
	var dupes := 0
	## Boss troop shards not yet converted.
	var boss_shards := 0
	## Skill 1 and Skill 2 levels.
	var skill_levels: Array[int] = [1, 1]
	## Gear slot id -> gear copy uid.
	var gear := {}


var gold := 0
var crystals := 0
var xp_potions := 0
var universal_shards := 0
## Troop id -> OwnedTroop.
var troops := {}
## Gear copy uid -> gear id. Each copy is worn by at most one troop.
var gear := {}
var next_gear_uid := 1
## Gear copy uid -> enhancement level (copies at level 0 are left out).
var gear_levels := {}
## Troop ids by slot (Front, Middle A, Middle B, Back). &"" = empty slot.
var team: Array[StringName] = empty_team()
## Saved team presets (PRESET_COUNT slots, each an Array[StringName] of TEAM_SIZE).
var team_presets: Array[Array] = []
## Stage id -> true once cleared.
var cleared := {}
## Banner id -> summons since that banner's last pity-rarity pull. Missing = 0.
var pity := {}
## Banner id -> true when that banner's next pity-rarity pull must be featured. Missing = false.
var featured_due := {}
## Lifetime records for the Index's Records tab. Missing in older saves (read as 0).
var battles_won := 0
var battles_lost := 0
var total_pulls := 0
## Highest Spire floor cleared (0 = none). Missing in older saves.
var spire_best := 0
## Spire Ascent run: the floor being climbed (0 = no run), boon ids chosen, boon ids on offer
## (empty = nothing to choose), the run's random seed, and the best floor any run has cleared.
var ascent_floor := 0
var ascent_boons: Array[String] = []
var ascent_offer: Array[String] = []
var ascent_seed := 0
var ascent_best := 0
## The week number (`Ascent.week`) the weekly Ascent bonus was last paid for (0 = never).
var ascent_week_paid := 0
## Colossus Trial: the week `trial_best` belongs to, and the all-time best score.
var trial_week := 0
var trial_best := 0
var trial_record := 0
## Daily missions. `daily_day` is the local day number they were rolled for, `daily_base` the
## counters (by mission kind name) at that moment, `daily_claimed` the mission ids collected,
## `daily_bonus` whether the all-done bonus was collected, `daily_shard_wins` the wins per stage id
## that paid shards that day.
var daily_day := 0
var daily_base := {}
var daily_claimed: Array[String] = []
var daily_bonus := false
var daily_shard_wins := {}
## Unix seconds the idle cache started filling (0 = not started; see `Idle`).
var idle_since := 0
## Rival duels. `duel_day` is the local day the attempts belong to, `duel_used` the attempts
## started that day, `duel_beaten` the rival slots (1-5) won that day, `duel_rating` the lifetime
## rating that sets the rank.
var duel_day := 0
var duel_used := 0
var duel_beaten: Array[int] = []
var duel_rating := 0
## Draft Gauntlet run (see `Draft`). `draft_seed` 0 = no run. The team is in slot order and shorter
## than TEAM_SIZE while drafting.
var draft_seed := 0
var draft_wins := 0
var draft_losses := 0
var draft_best := 0
var draft_team: Array[String] = []
var draft_offer: Array[String] = []
## Optional family id with rate-up on the summon banner (&"" = no focus).
var focus_family: StringName = &""
## Banner id -> Array of {"n": pull number, "troop": troop id, "result", "time": unix seconds,
## "offset": local UTC offset in seconds at pull time (missing in older saves)},
## oldest first, at most HISTORY_SIZE. Stored JSON-ready.
var history := {}
## The battle tactic id (see `Tactics`). &"" is the default Vanguard.
var tactic: StringName = &""
## Ids of earned achievements the player has already seen in the Index.
var achievements_seen: Array[String] = []
## Ids of story scenes already played or skipped (see `Story`).
var story_seen: Array[String] = []
## Recent battle snapshots for replay (oldest first, at most BattleHistory.MAX_ENTRIES).
var battle_history: Array[Dictionary] = []
var volume := 1.0
var music_volume := 1.0
var sfx_volume := 1.0
var battle_speed := 1.0
## Turns off screen shake and hit-stop. Particles stay on.
var reduce_effects := false


func _init() -> void:
	for i in PRESET_COUNT:
		team_presets.append(empty_team())


## TEAM_SIZE empty slots.
static func empty_team() -> Array[StringName]:
	var result: Array[StringName] = []
	result.resize(TEAM_SIZE)
	result.fill(&"")
	return result


static func fresh(catalog: Catalog) -> PlayerSave:
	var save := PlayerSave.new()
	var balance := catalog.balance
	save.crystals = balance.start_crystals
	save.gold = balance.start_gold
	save.xp_potions = balance.start_potions
	for slot in balance.starter_team.size():
		var troop := balance.starter_team[slot]
		if troop:
			Upgrades.add_troop(save, troop.id, balance)
			save.team[slot] = troop.id
	return save


func add_history(
	banner_id: StringName, troop_id: StringName, result: String, time: int, offset := 0
) -> void:
	var entries: Array = history.get_or_add(String(banner_id), [])
	var n: int = entries[-1].n + 1 if entries else 1
	entries.append(
		{"n": n, "troop": String(troop_id), "result": result, "time": time, "offset": offset}
	)
	if entries.size() > HISTORY_SIZE:
		entries.remove_at(0)


## Puts `id` in `slot` (&"" empties it). A troop already in another slot moves here,
## so a troop is never in two slots.
func set_team_slot(slot: int, id: StringName) -> void:
	if id:
		var current := team.find(id)
		if current != -1:
			team[current] = &""
	team[slot] = id


func save_team_preset(index: int) -> void:
	if index < 0 or index >= PRESET_COUNT:
		return
	var copy: Array[StringName] = []
	for slot in TEAM_SIZE:
		copy.append(team[slot])
	team_presets[index] = copy


func has_team_preset(index: int) -> bool:
	if index < 0 or index >= team_presets.size():
		return false
	for id: StringName in team_presets[index]:
		if id != &"" and troops.has(id):
			return true
	return false


func load_team_preset(index: int) -> bool:
	if not has_team_preset(index):
		return false
	var preset: Array = team_presets[index]
	var next_team := empty_team()
	for slot in mini(preset.size(), TEAM_SIZE):
		var id: StringName = preset[slot]
		if id != &"" and troops.has(id) and not next_team.has(id):
			next_team[slot] = id
	team = next_team
	return true


func add_gear(gear_id: StringName) -> int:
	var uid := next_gear_uid
	next_gear_uid += 1
	gear[uid] = gear_id
	return uid


## The troop wearing gear copy `uid`, or &"" if nobody is.
func gear_owner(uid: int) -> StringName:
	for id: StringName in troops:
		if (troops[id] as OwnedTroop).gear.find_key(uid) != null:
			return id
	return &""


func to_dict() -> Dictionary:
	var troop_dicts := {}
	for id: StringName in troops:
		var owned: OwnedTroop = troops[id]
		troop_dicts[String(id)] = {
			"level": owned.level,
			"favorite": owned.favorite,
			"stars": owned.stars,
			"dupes": owned.dupes,
			"boss_shards": owned.boss_shards,
			"skill_levels": owned.skill_levels,
			"gear": owned.gear,
		}
	var gear_dict := {}
	for uid: int in gear:
		gear_dict[str(uid)] = String(gear[uid])
	var preset_dicts: Array = []
	for preset: Array in team_presets:
		preset_dicts.append(preset.map(func(id: StringName) -> String: return String(id)))
	var result := {
		"version": VERSION,
		"troops": troop_dicts,
		"gear": gear_dict,
		"next_gear_uid": next_gear_uid,
		"gear_levels": _gear_levels_dict(),
		"team": team.map(func(id: StringName) -> String: return String(id)),
		"team_presets": preset_dicts,
		"cleared": cleared.keys().map(func(id: StringName) -> String: return String(id)),
		"pity": pity,
		"featured_due": featured_due,
		"ascent_boons": ascent_boons,
		"ascent_offer": ascent_offer,
		"daily_base": daily_base,
		"daily_claimed": daily_claimed,
		"daily_bonus": daily_bonus,
		"daily_shard_wins": daily_shard_wins,
		"duel_beaten": duel_beaten,
		"draft_team": draft_team,
		"draft_offer": draft_offer,
		"focus_family": String(focus_family),
		"history": history,
		"tactic": String(tactic),
		"achievements_seen": achievements_seen,
		"story_seen": story_seen,
		"battle_history": battle_history,
		"volume": volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"battle_speed": battle_speed,
		"reduce_effects": reduce_effects,
	}
	for key in COUNT_FIELDS:
		result[key] = get(key)
	return result


## Converts JSON types back to game types. Returns null for malformed save data.
static func from_dict(data: Dictionary) -> PlayerSave:
	var team_ids: Variant = data.get("team", [])
	var cleared_ids: Variant = data.get("cleared", [])
	var inventory: Variant = data.get("gear", {})
	var troop_entries: Variant = data.get("troops", {})
	if not team_ids is Array or not cleared_ids is Array:
		return null
	if not inventory is Dictionary or not troop_entries is Dictionary:
		return null
	if not _valid_counts(data, COUNT_FIELDS) or not _is_count(data.get("next_gear_uid", 1)):
		return null
	for key: String in VOLUME_FIELDS:
		var saved_volume: Variant = data.get(key, 1.0)
		if not _is_number(saved_volume) or saved_volume < 0.0 or saved_volume > 1.0:
			return null
	var saved_speed: Variant = data.get("battle_speed", 1.0)
	var saved_reduce_effects: Variant = data.get("reduce_effects", false)
	if not (_is_number(saved_speed) and saved_speed > 0.0 and saved_reduce_effects is bool):
		return null

	var result := PlayerSave.new()
	for key in COUNT_FIELDS:
		result.set(key, int(data.get(key, 0)))
	result.next_gear_uid = int(data.get("next_gear_uid", 1))
	if not result._load_inventory(inventory) or not result._load_troops(troop_entries):
		return null
	if not result._load_gear_levels(data.get("gear_levels", {})):
		return null

	# Keep the first valid occurrence in its original slot.
	for slot in mini(team_ids.size(), TEAM_SIZE):
		if _is_id(team_ids[slot]):
			var id := StringName(team_ids[slot])
			if result.troops.has(id) and not result.team.has(id):
				result.team[slot] = id
	if not result._load_team_presets(data.get("team_presets", [])):
		return null
	for id: Variant in cleared_ids:
		if not _is_id(id):
			return null
		result.cleared[StringName(id)] = true
	if not result._load_pity(data.get("pity", {})):
		return null
	if not result._load_featured_due(data.get("featured_due", {})):
		return null
	if not result._load_ascent(data) or not result._load_daily(data):
		return null
	if not result._load_duels(data) or not result._load_draft(data):
		return null
	var saved_focus: Variant = data.get("focus_family", "")
	if not saved_focus is String:
		return null
	result.focus_family = StringName(saved_focus)
	if not result._load_history(data.get("history", {})):
		return null
	var saved_tactic: Variant = data.get("tactic", "")
	if _is_id(saved_tactic) and Tactics.IDS.has(StringName(saved_tactic)):
		result.tactic = StringName(saved_tactic)
	var seen: Variant = data.get("achievements_seen", [])
	if seen is Array:
		for id: Variant in seen:
			if _is_id(id):
				result.achievements_seen.append(String(id))
	var story: Variant = data.get("story_seen", [])
	if story is Array:
		for id: Variant in story:
			if _is_id(id):
				result.story_seen.append(String(id))
	var saved_battles: Variant = data.get("battle_history", [])
	if saved_battles is Array:
		for entry: Variant in saved_battles:
			if BattleHistory.is_valid_entry(entry):
				result.battle_history.append(entry)
		if result.battle_history.size() > BattleHistory.MAX_ENTRIES:
			result.battle_history = result.battle_history.slice(-BattleHistory.MAX_ENTRIES)
	for key: String in VOLUME_FIELDS:
		result.set(key, float(data.get(key, 1.0)))
	result.battle_speed = float(saved_speed)
	result.reduce_effects = saved_reduce_effects
	return result


func _gear_levels_dict() -> Dictionary:
	var result := {}
	for uid: int in gear_levels:
		result[str(uid)] = gear_levels[uid]
	return result


func _load_gear_levels(saved: Variant) -> bool:
	if not saved is Dictionary:
		return false
	for key: Variant in saved:
		var uid := String(key).to_int() if _is_id(key) else 0
		if not gear.has(uid) or str(uid) != String(key) or not _is_count(saved[key]):
			return false
		if int(saved[key]) > 0:
			gear_levels[uid] = int(saved[key])
	return true


func _load_ascent(data: Dictionary) -> bool:
	for key in ["ascent_boons", "ascent_offer"]:
		var ids: Variant = data.get(key, [])
		if not ids is Array or not ids.all(_is_id):
			return false
		var target: Array[String] = ascent_boons if key == "ascent_boons" else ascent_offer
		for id: Variant in ids:
			target.append(String(id))
	return true


func _load_duels(data: Dictionary) -> bool:
	var beaten: Variant = data.get("duel_beaten", [])
	if not beaten is Array or not beaten.all(func(slot: Variant) -> bool: return _is_count(slot)):
		return false
	for slot: Variant in beaten:
		duel_beaten.append(int(slot))
	return true


func _load_draft(data: Dictionary) -> bool:
	var ids: Variant = data.get("draft_team", [])
	var offer: Variant = data.get("draft_offer", [])
	if not ids is Array or not offer is Array or not (ids + offer).all(_is_id):
		return false
	draft_team.assign(ids.slice(0, TEAM_SIZE))
	draft_offer.assign(offer)
	return true


func _load_daily(data: Dictionary) -> bool:
	var base: Variant = data.get("daily_base", {})
	var claimed: Variant = data.get("daily_claimed", [])
	var bonus: Variant = data.get("daily_bonus", false)
	var shard_wins: Variant = data.get("daily_shard_wins", {})
	if not base is Dictionary or not claimed is Array or not bonus is bool:
		return false
	if not shard_wins is Dictionary:
		return false
	for key: Variant in shard_wins:
		if not _is_id(key) or not _is_count(shard_wins[key]):
			return false
		daily_shard_wins[String(key)] = int(shard_wins[key])
	for key: Variant in base:
		if not _is_id(key) or not _is_count(base[key]):
			return false
		daily_base[String(key)] = int(base[key])
	for id: Variant in claimed:
		if not _is_id(id):
			return false
		daily_claimed.append(String(id))
	daily_bonus = bonus
	return true


func _load_team_presets(saved: Variant) -> bool:
	if not saved is Array:
		return false
	for p in mini(saved.size(), PRESET_COUNT):
		var entry: Variant = saved[p]
		if not entry is Array:
			return false
		var loaded := empty_team()
		for slot in mini(entry.size(), TEAM_SIZE):
			if _is_id(entry[slot]):
				var id := StringName(entry[slot])
				if troops.has(id) and not loaded.has(id):
					loaded[slot] = id
		team_presets[p] = loaded
	return true


func _load_inventory(inventory: Dictionary) -> bool:
	next_gear_uid = maxi(next_gear_uid, 1)
	for key: Variant in inventory:
		var uid := String(key).to_int() if _is_id(key) else 0
		if uid <= 0 or uid == 9223372036854775807 or str(uid) != String(key):
			return false
		var id: Variant = inventory[key]
		if not _is_id(id):
			return false
		gear[uid] = StringName(id)
		next_gear_uid = maxi(next_gear_uid, uid + 1)
	return true


func _load_pity(saved: Variant) -> bool:
	# Saves before Update 039 kept one counter, for the Standard Banner.
	if _is_number(saved):
		saved = {"standard": saved}
	if not saved is Dictionary:
		return false
	for banner_id: Variant in saved:
		if not _is_id(banner_id) or not _is_count(saved[banner_id]):
			return false
		pity[String(banner_id)] = int(saved[banner_id])
	return true


func _load_featured_due(saved: Variant) -> bool:
	if not saved is Dictionary:
		return false
	for banner_id: Variant in saved:
		if not _is_id(banner_id) or not saved[banner_id] is bool:
			return false
		featured_due[String(banner_id)] = saved[banner_id]
	return true


func _load_history(saved: Variant) -> bool:
	if not saved is Dictionary:
		return false
	for banner_id: Variant in saved:
		var entries: Variant = saved[banner_id]
		if not _is_id(banner_id) or not entries is Array:
			return false
		var loaded: Array = []
		for entry: Variant in entries:
			if (
				not entry is Dictionary
				or not _valid_counts(entry, ["n", "time"])
				or not _is_id(entry.get("troop"))
				or not _is_id(entry.get("result"))
				or not _is_offset(entry.get("offset", 0))
			):
				return false
			var row := {
				"n": int(entry.get("n", 0)),
				"troop": String(entry.troop),
				"result": String(entry.result),
				"time": int(entry.get("time", 0)),
			}
			if entry.has("offset"):
				row.offset = int(entry.offset)
			loaded.append(row)
		history[String(banner_id)] = loaded.slice(-HISTORY_SIZE)
	return true


func _load_troops(entries: Dictionary) -> bool:
	var equipped := {}
	for id: Variant in entries:
		var entry: Variant = entries[id]
		if (
			not _is_id(id)
			or not entry is Dictionary
			or not _valid_counts(entry, ["level", "stars", "dupes", "boss_shards"])
		):
			return false
		var owned := OwnedTroop.new()
		owned.level = int(entry.get("level", 1))
		owned.stars = int(entry.get("stars", 0))
		owned.dupes = int(entry.get("dupes", 0))
		owned.boss_shards = int(entry.get("boss_shards", 0))
		var levels: Variant = entry.get("skill_levels", [1, 1])
		var worn: Variant = entry.get("gear", {})
		var favorite: Variant = entry.get("favorite", false)
		if (
			owned.level < 1
			or not levels is Array
			or levels.size() != owned.skill_levels.size()
			or not worn is Dictionary
			or not favorite is bool
		):
			return false
		owned.favorite = favorite
		for index in owned.skill_levels.size():
			if not _is_count(levels[index]) or levels[index] < 1:
				return false
			owned.skill_levels[index] = int(levels[index])
		for slot: Variant in worn:
			var uid: Variant = worn[slot]
			if (
				not _is_id(slot)
				or not _is_count(uid)
				or not gear.has(int(uid))
				or equipped.has(int(uid))
			):
				return false
			equipped[int(uid)] = true
			owned.gear[StringName(slot)] = int(uid)
		troops[StringName(id)] = owned
	return true


static func _is_id(value: Variant) -> bool:
	return value is StringName or value is String


static func _is_number(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value))


## UTC offset in seconds; real zones sit within ±14 hours.
static func _is_offset(value: Variant) -> bool:
	return (value is int or value is float) and absf(value) <= 50400.0 and floor(value) == value


static func _is_count(value: Variant) -> bool:
	if value is int:
		return value >= 0
	return (
		value is float and value >= 0.0 and value < 9223372036854775808.0 and floor(value) == value
	)


static func _valid_counts(data: Dictionary, keys: Array[String]) -> bool:
	return keys.all(func(key: String) -> bool: return _is_count(data.get(key, 0)))
