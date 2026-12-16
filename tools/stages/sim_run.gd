extends SceneTree
## Headless battle sim for tools/stages/sim.py. Args after --:
## <stage_id[,stage_id...]> <team ids "a,b" or "-"> <level or 0> <seeds>
## <swaps "a=b,c=d" or "-"> <search 0|1>

const Batch := preload("res://tools/stages/batch.gd")
## Mirrors tests/content/stage_balance_test.gd.
const BOSS_BAND := Vector2(50, 65)
const NORMAL_BAND := Vector2(70, 85)

var _catalog: Catalog
var _seeds: int
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_catalog = Catalog.load_default()
	_seeds = int(args[3])
	var results: Array[Dictionary] = []
	for id in args[0].split(","):
		_simulate(id, args, results)
		if _failed:
			return
	if results:
		print("JSON:" + JSON.stringify(results[0] if results.size() == 1 else results))
	quit()


func _simulate(stage_id: String, args: PackedStringArray, results: Array[Dictionary]) -> void:
	var stage := _find_stage(stage_id)
	if not stage:
		return _fail("Unknown stage: %s" % stage_id)
	var team: Array[TroopData] = []
	if args[1] != "-":
		for id in args[1].split(","):
			if not _catalog.troops.has(StringName(id)):
				return _fail("Unknown troop: %s" % id)
			team.append(_catalog.troops[StringName(id)])
	var level := int(args[2]) if int(args[2]) > 0 else stage.level
	if args[4] != "-":
		for pair in args[4].split(","):
			var parts := pair.split("=")
			if (
				parts.size() != 2
				or not _catalog.troops.has(StringName(parts[0]))
				or not _catalog.troops.has(StringName(parts[1]))
			):
				return _fail("Bad swap: %s" % pair)
			var index := stage.enemies.find(_catalog.troops[StringName(parts[0])])
			if index < 0:
				return _fail("%s is not an enemy on %s" % [parts[0], stage.id])
			stage = _swapped(stage, index, _catalog.troops[StringName(parts[1])])

	var as_json := args.size() > 7 and args[7] == "1"
	if args.size() > 6 and args[6] != "-":
		var custom_ref: Array[TroopData] = []
		for id in args[6].split(","):
			if not _catalog.troops.has(StringName(id)):
				return _fail("Unknown troop: %s" % id)
			custom_ref.append(_catalog.troops[StringName(id)])
		stage = stage.duplicate()
		stage.reference_team = custom_ref

	var band := BOSS_BAND if stage.is_boss else NORMAL_BAND
	var ref := _win_rate(
		Leveling.team_at(stage.reference_team, stage.level, _catalog.balance), stage
	)
	var team_wr := -1.0
	if team:
		team_wr = _win_rate(Leveling.team_at(team, level, _catalog.balance), stage)
	var search_rows: Array[Array] = []
	if args[5] == "1":
		search_rows = _search_rows(stage, team, level, band)
	if as_json:
		var payload := {
			"stage": String(stage.id),
			"level": stage.level,
			"boss": stage.is_boss,
			"enemies": _ids(stage.enemies),
			"reference_team": _ids(stage.reference_team),
			"ref": ref,
			"band": [band.x, band.y],
			"ref_ok": _in_band(ref, band),
		}
		if team:
			payload["team"] = _ids(team)
			payload["team_level"] = level
			payload["team_wr"] = team_wr
		if args[5] == "1":
			payload["swaps"] = search_rows.map(
				func(r: Array) -> Dictionary: return {"swap": r[0], "ref": r[1], "team": r[2]}
			)
		results.append(payload)
		return
	print(
		(
			"Stage %s (level %d%s): %s"
			% [stage.id, stage.level, ", boss" if stage.is_boss else "", _ids(stage.enemies)]
		)
	)
	print(
		(
			"Reference team %s: %.1f%% (test band %d-%d%%%s)"
			% [
				_ids(stage.reference_team),
				ref,
				band.x,
				band.y,
				"" if _in_band(ref, band) else ", OUT OF BAND"
			]
		)
	)
	if team:
		print("Team %s at level %d: %.1f%%" % [_ids(team), level, team_wr])
	if args[5] == "1":
		print(
			(
				"Swaps keeping the reference team in band (%d), sorted by %s:"
				% [search_rows.size(), "team win rate" if team else "reference win rate"]
			)
		)
		for row in search_rows:
			print(
				(
					"  %-40s ref %5.1f%%%s"
					% [row[0], row[1], "  team %5.1f%%" % row[2] if team else ""]
				)
			)


## Every single non-boss enemy swap that keeps the reference team in band.
func _search_rows(
	stage: StageData, team: Array[TroopData], level: int, band: Vector2
) -> Array[Array]:
	var ref_team := Leveling.team_at(stage.reference_team, stage.level, _catalog.balance)
	var leveled := Leveling.team_at(team, level, _catalog.balance) if team else ref_team
	var candidates: Array[Array] = []
	for index in stage.enemies.size():
		var old := stage.enemies[index]
		if old == stage.boss_troop:
			continue
		for troop: TroopData in _catalog.troops.values():
			if troop in stage.enemies or _is_boss_of_any_stage(troop):
				continue
			var candidate := _swapped(stage, index, troop)
			candidates.append(["%s=%s" % [old.id, troop.id], candidate])
	var score := func(i: int) -> Array:
		var candidate: StageData = candidates[i][1]
		var ref := _win_rate(ref_team, candidate, band)
		if not _in_band(ref, band):
			return []
		return [candidates[i][0], ref, _win_rate(leveled, candidate) if team else ref]
	var rows: Array[Array] = []
	for row: Array in Batch.map_indices(candidates.size(), score):
		if not row.is_empty():
			rows.append(row)
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	return rows


func _win_rate(team: Array[TroopData], stage: StageData, band := Vector2.ZERO) -> float:
	var foes := StageFlow.enemy_team(stage, _catalog.balance)
	var counts := Batch.tally(team, foes, stage, _catalog.balance, _seeds, band)
	return 100.0 * counts.x / _seeds


func _swapped(stage: StageData, index: int, troop: TroopData) -> StageData:
	var result: StageData = stage.duplicate()
	var enemies: Array[TroopData] = stage.enemies.duplicate()
	enemies[index] = troop
	result.enemies = enemies
	return result


func _is_boss_of_any_stage(troop: TroopData) -> bool:
	return _catalog.stages.any(func(s: StageData) -> bool: return s.boss_troop == troop)


func _find_stage(id: String) -> StageData:
	for stage in _catalog.stages:
		if stage.id == StringName(id):
			return stage
	return null


func _in_band(value: float, band: Vector2) -> bool:
	return value >= band.x and value <= band.y


func _ids(team: Array[TroopData]) -> String:
	return ", ".join(team.map(func(t: TroopData) -> String: return String(t.id) if t else "-"))


func _fail(message: String) -> void:
	_failed = true
	printerr("SIM ERROR: " + message)
	quit(2)
