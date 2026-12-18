extends SceneTree
## Headless stage tuner for tools/stages/tune.py.
## The only arg after -- is a JSON spec file (see tune.py).
## Modes:
##   pacing: replays tests/content/pacing_test.gd's policy and prints mean repeat clears per stage.
##   stage:  scores lineup variants for one stage on the reference band and the pacing proxy.

const Batch := preload("res://tools/stages/batch.gd")
const PACING := preload("res://tests/content/pacing_test.gd")
const H := preload("res://tests/meta/meta_helpers.gd")
## Mirrors tests/content/stage_balance_test.gd.
const BOSS_BAND := Vector2(50, 65)
const NORMAL_BAND := Vector2(70, 85)
## Mirrors tests/content/pacing_test.gd.
const STAGE_PACE := Vector2(1.5, 9.0)
const CHAPTER_PACE := Vector2(3.0, 8.0)
## First-try win rate of pacing accounts arriving at a stage, calibrated on Update 012:
## stages in these ranges ended up needing about 2-5 repeat clears. A heuristic, not a test.
const BOSS_PROXY := Vector2(0, 15)
const NORMAL_PROXY := Vector2(10, 25)

var _catalog: Catalog
var _spec: Dictionary
var _json := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0]) if args else "")
	if not parsed is Dictionary:
		return _fail("Bad spec file")
	_spec = parsed
	_json = _spec.get("json", false)
	_catalog = Catalog.load_default()
	if _spec.mode == "audit":
		quit(_audit())
	elif _spec.mode == "pacing":
		quit(_pacing())
	else:
		quit(_stage())


# --- audit ----------------------------------------------------------------------------------


func _audit() -> int:
	var chapter_num := int(_spec.get("chapter", 0))
	var chapters: Array[ChapterData] = _catalog.chapters
	if chapter_num > 0:
		if chapter_num > chapters.size():
			_fail("Unknown chapter: %d (have %d)" % [chapter_num, chapters.size()])
			return 2
		chapters = [chapters[chapter_num - 1]]
	var rows: Array[Dictionary] = []
	var failed := false
	for chapter in chapters:
		var rates := Batch.map_indices(
			chapter.stages.size(), func(i: int) -> Array: return _ref_rate(chapter.stages[i])
		)
		for i in chapter.stages.size():
			var stage := chapter.stages[i]
			var band := BOSS_BAND if stage.is_boss else NORMAL_BAND
			var ref: Array = rates[i]
			var ok := _in_band(ref[0], band)
			var status := "ok"
			if ref[0] < band.x:
				status = "LOW"
			elif ref[0] > band.y:
				status = "HIGH"
			failed = failed or not ok
			(
				rows
				. append(
					{
						"chapter": String(chapter.id),
						"stage": String(stage.id),
						"level": stage.level,
						"boss": stage.is_boss,
						"ref": ref[0],
						"caps": ref[1],
						"band": [band.x, band.y],
						"ok": ok,
						"status": status,
					}
				)
			)
	if _json:
		_emit({"seeds": int(_spec.seeds), "stages": rows, "ok": not failed})
	else:
		print("Reference band audit (%d seeds, matches stage_balance_test.gd)" % int(_spec.seeds))
		for row in rows:
			print(
				(
					"  %-12s Lv %3d %s  ref %5.1f%% (%d-%d%%)  caps %3d%s"
					% [
						row.stage,
						row.level,
						"boss" if row.boss else "    ",
						row.ref,
						row.band[0],
						row.band[1],
						row.caps,
						"" if row.ok else "  " + row.status,
					]
				)
			)
		print("PASS" if not failed else "FAIL")
	return 100 if failed else 0


# --- pacing ---------------------------------------------------------------------------------


func _pacing() -> int:
	var accounts := int(_spec.accounts)
	var through := int(_spec.get("through_chapter", 0))
	var chapters_to_run: Array[ChapterData] = _catalog.chapters
	if through > 0:
		if through > chapters_to_run.size():
			_fail("Unknown chapter: %d (have %d)" % [through, chapters_to_run.size()])
			return 2
		chapters_to_run = chapters_to_run.slice(0, through)
	var stage_count := 0
	for chapter in chapters_to_run:
		stage_count += chapter.stages.size()
	var stages: Array[StageData] = []
	stages.assign(_catalog.stages.slice(0, stage_count))
	var totals: Array[int] = []
	totals.resize(stages.size())
	totals.fill(0)
	var stalls: Array[String] = []
	var results := PACING.play_accounts(_catalog, accounts, stage_count)
	for account in accounts:
		var clears: Array = results[account]
		for index in clears.size():
			var repeats: int = clears[index]
			if repeats < 0:
				stalls.append("account %d stalled at %s" % [account, stages[index].id])
				break
			totals[index] += repeats
	var rows: Array[Dictionary] = []
	var failed := not stalls.is_empty()
	var start := 0
	var chapters: Array[Dictionary] = []
	for chapter in chapters_to_run:
		var boss_means: Array[float] = []
		var normal_means: Array[float] = []
		for index in range(maxi(start, 1), start + chapter.stages.size()):
			var stage := stages[index]
			var mean := float(totals[index]) / accounts
			var ok := _in_band(mean, STAGE_PACE)
			failed = failed or not ok
			rows.append({"stage": String(stage.id), "boss": stage.is_boss, "mean": mean, "ok": ok})
			(boss_means if stage.is_boss else normal_means).append(mean)
		var overall := _mean(boss_means + normal_means)
		var bosses_harder := _mean(boss_means) >= _mean(normal_means)
		var chapter_ok := _in_band(overall, CHAPTER_PACE) and bosses_harder
		failed = failed or not chapter_ok
		(
			chapters
			. append(
				{
					"chapter": String(chapter.id),
					"mean": overall,
					"boss_mean": _mean(boss_means),
					"normal_mean": _mean(normal_means),
					"ok": chapter_ok,
				}
			)
		)
		start += chapter.stages.size()
	if _json:
		_emit({"stages": rows, "chapters": chapters, "stalls": stalls, "ok": not failed})
	else:
		print("Pacing (%d accounts, same policy and seeds as pacing_test.gd)" % accounts)
		for row in rows:
			print(
				(
					"  %-12s %s %5.2f%s"
					% [
						row.stage,
						"boss" if row.boss else "    ",
						row.mean,
						"" if row.ok else "  FAIL (%.1f-%.1f)" % [STAGE_PACE.x, STAGE_PACE.y]
					]
				)
			)
		for chapter in chapters:
			print(
				(
					"%s mean %.2f (bosses %.2f, normal %.2f)%s"
					% [
						chapter.chapter,
						chapter.mean,
						chapter.boss_mean,
						chapter.normal_mean,
						"" if chapter.ok else "  FAIL (mean 3-8, bosses >= normal)"
					]
				)
			)
		for stall in stalls:
			print("STALL: " + stall)
		print("PASS" if not failed else "FAIL")
	return 100 if failed else 0


# --- stage ----------------------------------------------------------------------------------


func _stage() -> int:
	var k := -1
	for i in _catalog.stages.size():
		if _catalog.stages[i].id == StringName(_spec.stage):
			k = i
	if k < 0:
		_fail("Unknown stage: %s" % _spec.stage)
		return 2
	var stage := _catalog.stages[k]
	var base := _variant(
		stage, _spec.get("swaps", []), int(_spec.get("level", 0)), _spec.get("ref", [])
	)
	if base == null:
		return 2
	var arrivals := _arrival_teams(k)
	var is_current := (
		base.enemies == stage.enemies
		and base.level == stage.level
		and base.reference_team == stage.reference_team
	)
	var candidates: Array[Array] = [["current" if is_current else "variant", base]]
	for level: int in _spec.get("sweep", []):
		var swept: StageData = base.duplicate()
		swept.level = level
		candidates.append(["level=%d" % level, swept])
	if _spec.get("search", false):
		candidates.append_array(_swaps(base))
	var band := BOSS_BAND if stage.is_boss else NORMAL_BAND
	var proxy_band := BOSS_PROXY if stage.is_boss else NORMAL_PROXY
	var rows := Batch.map_indices(
		candidates.size(), _score.bind(candidates, arrivals, band, proxy_band)
	)
	var head: Dictionary = rows[0]
	var rest := rows.slice(1)
	if _spec.get("search", false):
		rest = rest.filter(func(r: Dictionary) -> bool: return not r.is_empty())
		var mid := (proxy_band.x + proxy_band.y) / 2.0
		rest.sort_custom(
			func(a: Dictionary, b: Dictionary) -> bool:
				return absf(a.proxy - mid) + a.caps * 0.1 < absf(b.proxy - mid) + b.caps * 0.1
		)
		rest = rest.slice(0, int(_spec.get("top", 15)))
	if _json:
		_emit(
			{
				"stage": String(stage.id),
				"boss": stage.is_boss,
				"omen": String(stage.omen.id) if stage.omen else "",
				"reference_team": _ids(base.reference_team),
				"ref_band": [band.x, band.y],
				"proxy_band": [proxy_band.x, proxy_band.y],
				"arrival_accounts": arrivals.size(),
				"rows": [head] + rest,
			}
		)
		return 0
	print(
		(
			"%s (%s, Lv %d%s) reference team: %s"
			% [
				stage.id,
				"boss" if stage.is_boss else "normal",
				base.level,
				", omen %s" % stage.omen.display_name if stage.omen else "",
				_ids(base.reference_team)
			]
		)
	)
	print(
		(
			"ref = reference win %% (band %d-%d), caps = its round-cap losses of %d,"
			% [band.x, band.y, int(_spec.seeds)]
		)
	)
	print(
		(
			"first-try = win %% of %d pacing accounts arriving here (aim %d-%d; lower = more farming)"
			% [arrivals.size(), proxy_band.x, proxy_band.y]
		)
	)
	_print_row(head)
	if _spec.get("search", false):
		print("Single swaps that keep the reference band, closest to the first-try aim first:")
	for row in rest:
		_print_row(row)
	return 0


func _score(
	index: int, candidates: Array[Array], arrivals: Array, band: Vector2, proxy_band: Vector2
) -> Dictionary:
	var entry := candidates[index]
	var variant: StageData = entry[1]
	var ref := _ref_rate(variant, band if index > 0 and _spec.search else Vector2.ZERO)
	var ok := _in_band(ref[0], band)
	if index > 0 and _spec.search and not ok:
		return {}
	var proxy := _proxy_rate(variant, arrivals)
	return {
		"label": entry[0],
		"level": variant.level,
		"enemies": _ids(variant.enemies),
		"ref": ref[0],
		"caps": ref[1],
		"proxy": proxy,
		"ref_ok": ok,
		"proxy_ok": _in_band(proxy, proxy_band),
	}


func _print_row(row: Dictionary) -> void:
	print(
		(
			"  %-34s ref %5.1f%s caps %3d  first-try %5.1f%s  Lv %d  %s"
			% [
				row.label,
				row.ref,
				" " if row.ref_ok else "!",
				row.caps,
				row.proxy,
				" " if row.proxy_ok else "!",
				row.level,
				row.enemies
			]
		)
	)


## The stage with swaps ("old=new"), a level and a reference team applied. null on bad input.
func _variant(stage: StageData, swaps: Array, level: int, ref: Array) -> StageData:
	var result: StageData = stage.duplicate()
	var enemies: Array[TroopData] = stage.enemies.duplicate()
	for pair: String in swaps:
		var parts := pair.split("=")
		if (
			parts.size() != 2
			or not _catalog.troops.has(StringName(parts[0]))
			or not _catalog.troops.has(StringName(parts[1]))
		):
			_fail("Bad swap: %s" % pair)
			return null
		var index := enemies.find(_catalog.troops[StringName(parts[0])])
		if index < 0:
			_fail("%s is not an enemy on %s" % [parts[0], stage.id])
			return null
		enemies[index] = _catalog.troops[StringName(parts[1])]
	result.enemies = enemies
	if level > 0:
		result.level = level
	if not ref.is_empty():
		var team: Array[TroopData] = []
		for id: String in ref:
			if not _catalog.troops.has(StringName(id)):
				_fail("Unknown troop: %s" % id)
				return null
			team.append(_catalog.troops[StringName(id)])
		result.reference_team = team
	return result


## Every single enemy swap (the boss stays). --pool limits replacements to ids or family ids.
func _swaps(base: StageData) -> Array[Array]:
	var pool: Array = _spec.get("pool", [])
	var ids: Array = _catalog.troops.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var result: Array[Array] = []
	for index in base.enemies.size():
		var old := base.enemies[index]
		if old == null or old == base.boss_troop:
			continue
		for id: StringName in ids:
			var troop: TroopData = _catalog.troops[id]
			if troop in base.enemies or _is_boss_of_any_stage(troop):
				continue
			if not pool.is_empty() and not (String(id) in pool or String(troop.family) in pool):
				continue
			var swapped: StageData = base.duplicate()
			var enemies: Array[TroopData] = base.enemies.duplicate()
			enemies[index] = troop
			swapped.enemies = enemies
			result.append(["%s=%s" % [old.id, id], swapped])
	return result


func _is_boss_of_any_stage(troop: TroopData) -> bool:
	return _catalog.stages.any(func(s: StageData) -> bool: return s.boss_troop == troop)


## Pacing accounts as they arrive at stage k, with the pacing policy's team and spending.
func _arrival_teams(k: int) -> Array:
	var path: String = _spec.get("arrivals", "")
	var snapshots: Array = []
	if path and FileAccess.file_exists(path):
		snapshots = JSON.parse_string(FileAccess.get_file_as_string(path))
	else:
		snapshots = Batch.map_indices(int(_spec.accounts), _arrival.bind(k))
		if path:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file:
				file.store_string(JSON.stringify(snapshots, "", false))
				file.close()
	var teams := []
	for snapshot: Dictionary in snapshots:
		if not snapshot.is_empty():
			teams.append(StageFlow.player_team(PlayerSave.from_dict(snapshot), _catalog))
	return teams


func _arrival(account: int, k: int) -> Dictionary:
	var save := H.new_save(_catalog)
	var reward_rng := H.rng(account)
	for index in k:
		if PACING.clear_stage(save, _catalog, index, H.rng(account * 100 + index), reward_rng) < 0:
			return {}
	PACING.prepare_team(save, _catalog, reward_rng)
	return save.to_dict()


## [win %, round-cap losses] for the reference team at the stage's level.
func _ref_rate(stage: StageData, band := Vector2.ZERO) -> Array:
	var team := Leveling.team_at(stage.reference_team, stage.level, _catalog.balance)
	var foes := StageFlow.enemy_team(stage, _catalog.balance)
	var seeds := int(_spec.seeds)
	var counts := Batch.tally(team, foes, stage, _catalog.balance, seeds, band)
	return [100.0 * counts.x / seeds, counts.y]


func _proxy_rate(stage: StageData, arrivals: Array) -> float:
	if arrivals.is_empty():
		return 0.0
	var foes := StageFlow.enemy_team(stage, _catalog.balance)
	var wins := 0
	var seeds := int(_spec.proxy_seeds)
	for team: Array[TroopData] in arrivals:
		for i in seeds:
			var sim := BattleSim.new(
				team, foes, 1000 + i, _catalog.balance, stage.omen, stage.affixes
			)
			sim.run(false)
			if sim.winner == BattleSim.ATTACKER:
				wins += 1
	return 100.0 * wins / (arrivals.size() * seeds)


# --- helpers --------------------------------------------------------------------------------


func _emit(data: Dictionary) -> void:
	print("JSON:" + JSON.stringify(data))


static func _mean(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var sum := 0.0
	for value in values:
		sum += value
	return sum / values.size()


static func _in_band(value: float, band: Vector2) -> bool:
	return value >= band.x and value <= band.y


static func _ids(team: Array[TroopData]) -> String:
	return ",".join(team.map(func(t: TroopData) -> String: return String(t.id) if t else "-"))


func _fail(message: String) -> void:
	printerr("TUNE ERROR: " + message)
	quit(2)
