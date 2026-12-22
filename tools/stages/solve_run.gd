extends "res://tools/stages/tune_run.gd"
## Headless chapter solver for `tune.py solve`. Reuses the tuner's spec, scoring and helpers.
##
## Plays the pacing gate's own accounts and seeds through the campaign. On each stage of the
## chapter it picks a level, then single enemy swaps only if no level works, then an in-band
## reference team. The accounts that cleared the chosen version walk on to the next stage, so
## the means printed here are the ones `tune.py pacing` reports once the solution is applied.
## Data files are never written: tune.py saves the solution and `tune.py apply` writes it.

## Tighter than the gates, so that a chapter built from in-window stages also passes the chapter
## rules (mean 3-8, bosses >= normal) and later small changes don't push a stage over an edge.
const NORMAL_PACE := Vector2(2.4, 4.5)
const BOSS_PACE := Vector2(4.5, 8.0)
const REF_MARGIN := 2.0
## An account needing more farming than this counts as stalled (the gate gives up at 50).
const MAX_REPEATS := 30
## Accounts played before deciding whether the rest are worth playing.
const SCREEN_ACCOUNTS := 8
## Arriving accounts and battles per account used to rank enemy swaps.
const SWAP_ACCOUNTS := 8
const SWAP_SEEDS := 6
const SWAPS_PER_ROUND := 5
const SWAP_ROUNDS := 3
## Battles at which hopeless reference teams are dropped, with the allowed miss in points.
const REF_SCREENS: Array[Vector2i] = [Vector2i(12, 25), Vector2i(40, 10)]
const REF_BATCH := 32

## Each account at the entrance of the current stage: {"save": Dictionary, "rng": int}.
var _entry: Array[Dictionary] = []
## Reference teams already accepted in this chapter, newest first. Cheap first guesses.
var _refs: Array = []
var _pool: Array = []
## Battle teams of a few accounts arriving at the current stage, for the first-try estimate.
var _teams: Array = []


## Replaces the single-stage mode of the base tuner.
func _stage() -> int:
	var chapter_num := int(_spec.chapter)
	if chapter_num < 1 or chapter_num > _catalog.chapters.size():
		_fail("Unknown chapter: %d (have %d)" % [chapter_num, _catalog.chapters.size()])
		return 2
	var chapter: ChapterData = _catalog.chapters[chapter_num - 1]
	var start := _catalog.stages.find(chapter.stages[0])
	var end := start + chapter.stages.size()
	var first := start
	if _spec.from:
		first = _catalog.stages.find_custom(
			func(s: StageData) -> bool: return s.id == StringName(_spec.from)
		)
		if not _catalog.stages.get(first) in chapter.stages or first < 0:
			_fail("%s is not in chapter %d" % [_spec.from, chapter_num])
			return 2
	first = maxi(first, 1)  # nothing can be farmed before the very first stage
	_pool = _spec.pool if _spec.pool else _families(chapter.stages)
	if not _enter(first, start):
		return 2
	var rows: Array[Dictionary] = []
	for k in range(first, end):
		var began := Time.get_ticks_msec()
		var arriving := _arrival_summary()
		var rise := int(_spec.max_step)
		if k == start:
			rise = 40  # accounts outgrew the last chapter
		elif k == end - 1:
			rise *= 3  # nothing after the finale has to climb above it
		if end < _catalog.stages.size():
			# Leave every remaining stage a level below the next chapter's first.
			var room := _catalog.stages[end].level - (end - k) - _catalog.stages[k - 1].level
			rise = clampi(rise, 1, maxi(room, 1))
		var row := _solve(k, rise)
		row["arriving"] = arriving
		row["seconds"] = (Time.get_ticks_msec() - began) / 1000
		rows.append(row)
		_save_solution(rows)
		if not row.runs_complete:
			break  # no accounts survive to test the next stage
	_trace("finished")
	for row in rows:
		_print_solved(row)
	var solved := rows.all(func(r: Dictionary) -> bool: return r.ok)
	print("SOLVED" if solved else "UNSOLVED: redesign the marked stages, then rerun with --from")
	return 0 if solved else 100


# --- one stage ------------------------------------------------------------------------------


func _solve(k: int, max_step: int) -> Dictionary:
	var original := _catalog.stages[k]
	var window := BOSS_PACE if original.is_boss else NORMAL_PACE
	var low := _catalog.stages[k - 1].level + 1
	var high := low + max_step - 1
	_teams = _arriving_teams()
	var queue: Array[StageData] = [original]
	var tried := {}
	var best := {}
	for round_index in SWAP_ROUNDS + 1:
		for lineup in queue:
			tried[_ids(lineup.enemies)] = true
			var result := _find_level(k, lineup, low, high, window)
			if result.paced:
				result.merge(_find_ref(result.stage), true)
			result["ok"] = result.paced and result.ref_ok
			if best.is_empty() or _rank(result, window) < _rank(best, window):
				best = result
			if best.ok:
				break
		if best.ok or round_index == SWAP_ROUNDS:
			break
		var base: StageData = best.stage.duplicate()
		if best.paced:
			# The accounts were fine, the reference team was not. Only level tells them apart: it
			# hurts players and not the reference team. So look for easier foes at a higher level.
			base.level = high
		queue = _ranked_swaps(base, tried, best.paced, best.stalls > 0)
	if not best.has("ref"):
		best.merge(_ref_result(best.stage, best.stage.reference_team), true)
	_set_stage(k, best.stage)
	_refs.push_front(best.stage.reference_team)
	if best.stalls == 0 and best.runs.size() < _entry.size():
		# A clear miss was only sampled. Everyone has to pass for the next stage to be tested.
		best.runs = Batch.map_indices(_entry.size(), _advance.bind(k, 0))
		best.stalls = _stalls(best.runs)
		best.mean = _mean_repeats(best.runs)
	best["runs_complete"] = best.stalls == 0
	if best.runs_complete:
		_entry.assign(best.runs)
	best.erase("runs")
	best["changed"] = _ids(best.stage.enemies) != _ids(original.enemies)
	return best


## Lower is better: solved, then well paced, then closest to the window.
func _rank(result: Dictionary, window: Vector2) -> float:
	var miss: float = absf(result.mean - (window.x + window.y) / 2.0) + result.stalls * 10.0
	return miss + (0.0 if result.ok else 100.0) + (0.0 if result.paced else 1000.0)


## The cheap first-try estimate picks a starting level, then real pacing runs correct it: steps
## double until one level is too easy and another too hard, then the gap is halved.
func _find_level(k: int, lineup: StageData, low: int, high: int, window: Vector2) -> Dictionary:
	var best := {}
	var level := _estimate_level(lineup, low, high)
	var easy := low - 1
	var hard := high + 1
	var step := 1
	while level > easy and level < hard:
		var stage: StageData = lineup.duplicate()
		stage.level = level
		var result := _pace(k, stage, window)
		result["ref_ok"] = false
		result["ok"] = false
		if best.is_empty() or _rank(result, window) < _rank(best, window):
			best = result
		if result.paced:
			break
		if result.stalls == 0 and result.mean < window.x:
			easy = level
			level = (easy + hard) / 2 if hard <= high else mini(level + step, high)
		else:
			hard = level
			level = (easy + hard) / 2 if easy >= low else maxi(level - step, low)
		step *= 2
	return best


## The lowest level at which arriving accounts win about as rarely as the first-try aim.
func _estimate_level(lineup: StageData, low: int, high: int) -> int:
	var aim := (BOSS_PROXY if lineup.is_boss else NORMAL_PROXY).y
	while low < high:
		var stage: StageData = lineup.duplicate()
		stage.level = (low + high) / 2
		if _proxy_rate(stage, _teams) > aim:
			low = stage.level + 1
		else:
			high = stage.level
	return low


func _arriving_teams() -> Array:
	_spec["proxy_seeds"] = SWAP_SEEDS
	return Batch.map_indices(
		mini(SWAP_ACCOUNTS, _entry.size()),
		func(account: int) -> Array[TroopData]:
			var save := _save(account)
			var rng := H.rng()
			rng.state = _entry[account].rng
			PACING.prepare_team(save, _catalog, rng)
			return StageFlow.player_team(save, _catalog)
	)


## Mean repeat clears of the entry accounts on `stage`. Clear misses skip the last accounts.
func _pace(k: int, stage: StageData, window: Vector2) -> Dictionary:
	_set_stage(k, stage)
	var accounts := int(_spec.accounts)
	var runs := Batch.map_indices(mini(SCREEN_ACCOUNTS, accounts), _advance.bind(k, 0))
	var mean := _mean_repeats(runs)
	if _stalls(runs) == 0 and mean > window.x * 0.4 and mean < window.y * 1.6:
		runs.append_array(Batch.map_indices(accounts - runs.size(), _advance.bind(k, runs.size())))
		mean = _mean_repeats(runs)
	var stalls := _stalls(runs)
	_trace(
		(
			"%s Lv %d %s: pace %.2f over %d accounts, %d stalls"
			% [stage.id, stage.level, _ids(stage.enemies), mean, runs.size(), stalls]
		)
	)
	return {
		"stage": stage,
		"mean": mean,
		"stalls": stalls,
		"runs": runs,
		"paced": runs.size() == accounts and stalls == 0 and _in_band(mean, window),
	}


## Same streams as pacing_test.gd: battles are seeded per stage, rewards carry on per account.
func _advance(index: int, k: int, offset: int, attempts := MAX_REPEATS + 1) -> Dictionary:
	var account := index + offset
	var save := _save(account)
	var reward_rng := H.rng()
	reward_rng.state = _entry[account].rng
	var repeats := PACING.clear_stage(
		save, _catalog, k, H.rng(account * 100 + k), reward_rng, attempts
	)
	return {"repeats": repeats, "save": save.to_dict(), "rng": reward_rng.state}


## Swaps that bring first-try wins closest to the aim, scored on accounts arriving here.
## With `fix_ref` the best of those are reordered by how close the current reference team
## gets to its band. When accounts stalled, the average hides them: a few strong accounts win
## and the rest never do. Aim much easier then.
func _ranked_swaps(
	base: StageData, tried: Dictionary, fix_ref: bool, stalled: bool
) -> Array[StageData]:
	_spec["pool"] = _pool
	var swaps: Array[StageData] = []
	for entry in _swaps(base):
		if not tried.has(_ids(entry[1].enemies)):
			swaps.append(entry[1])
	var aim := BOSS_PROXY if base.is_boss else NORMAL_PROXY
	if stalled:
		aim += Vector2(25, 25)
	var first_try := func(stage: StageData) -> float: return _proxy_rate(stage, _teams)
	if not fix_ref:
		return _closest(swaps, first_try, aim, SWAPS_PER_ROUND)
	var band := BOSS_BAND if base.is_boss else NORMAL_BAND
	var ref := func(stage: StageData) -> float:
		var team := Leveling.team_at(stage.reference_team, stage.level, _catalog.balance)
		var foes := StageFlow.enemy_team(stage, _catalog.balance)
		return 100.0 * Batch.tally(team, foes, stage, _catalog.balance, 40).x / 40
	return _closest(_closest(swaps, first_try, aim, 20), ref, band, SWAPS_PER_ROUND)


## The `count` stages whose `score` is nearest the middle of `target`, nearest first.
func _closest(
	stages: Array[StageData], score: Callable, target: Vector2, count: int
) -> Array[StageData]:
	var middle := (target.x + target.y) / 2.0
	var misses := Batch.map_indices(
		stages.size(), func(i: int) -> float: return absf(score.call(stages[i]) - middle)
	)
	var order := range(stages.size())
	order.sort_custom(
		func(a: int, b: int) -> bool:
			return misses[a] < misses[b] if misses[a] != misses[b] else a < b
	)
	var result: Array[StageData] = []
	for i: int in order.slice(0, count):
		result.append(stages[i])
	return result


# --- reference team -------------------------------------------------------------------------


## The stage's own team, then teams accepted earlier in the chapter, then their single swaps.
func _find_ref(stage: StageData) -> Dictionary:
	var seeds: Array = [stage.reference_team] + _refs.slice(0, 2)
	var teams: Array = seeds.duplicate()
	var recruits := _catalog.troops.values().filter(
		func(t: TroopData) -> bool: return t.rarity != &"legendary"
	)
	recruits.sort_custom(
		func(a: TroopData, b: TroopData) -> bool:
			var themed_a := _in_pool(a)
			return themed_a if themed_a != _in_pool(b) else String(a.id) < String(b.id)
	)
	for team: Array[TroopData] in seeds:
		for recruit: TroopData in recruits:
			for slot in team.size():
				if not recruit in team:
					var swapped := team.duplicate()
					swapped[slot] = recruit
					teams.append(swapped)
	var band := BOSS_BAND if stage.is_boss else NORMAL_BAND
	var middle := (band.x + band.y) / 2.0
	var seen := {}
	teams = teams.filter(
		func(team: Array[TroopData]) -> bool:
			var key := _ids(team)
			var fresh := not seen.has(key)
			seen[key] = true
			return fresh
	)
	var best := {}
	var from := 0
	while from < teams.size():
		# The seed teams go first and alone: a hit there saves the whole search.
		var batch := teams.slice(from, from + (seeds.size() if from == 0 else REF_BATCH))
		from += batch.size()
		for result: Dictionary in Batch.map_indices(
			batch.size(), func(i: int) -> Dictionary: return _ref_result(stage, batch[i], true)
		):
			if (
				result.get("ref_ok", false)
				and (best.is_empty() or absf(result.ref - middle) < absf(best.ref - middle))
			):
				best = result
		if not best.is_empty():
			return best
	return {}


## The gate's exact rate for one team. With `screen`, {} as soon as the team looks hopeless.
func _ref_result(stage: StageData, team: Array[TroopData], screen := false) -> Dictionary:
	var variant: StageData = stage.duplicate()
	variant.reference_team = team
	var band := BOSS_BAND if stage.is_boss else NORMAL_BAND
	var attackers := Leveling.team_at(team, stage.level, _catalog.balance)
	var foes := StageFlow.enemy_team(stage, _catalog.balance)
	var wins := 0
	var played := 0
	if screen:
		for gate in REF_SCREENS:
			wins = (
				Batch
				. tally(
					attackers, foes, stage, _catalog.balance, gate.x, Vector2.ZERO, played, wins
				)
				. x
			)
			played = gate.x
			var rate := 100.0 * wins / played
			if rate < band.x - gate.y or rate > band.y + gate.y:
				return {}
	var seeds := int(_spec.seeds)
	var total := (
		Batch.tally(attackers, foes, stage, _catalog.balance, seeds, Vector2.ZERO, played, wins).x
	)
	var ref := 100.0 * total / seeds
	var inner := Vector2(band.x + REF_MARGIN, band.y - REF_MARGIN)
	return {"stage": variant, "ref": ref, "ref_ok": _in_band(ref, inner)}


# --- helpers --------------------------------------------------------------------------------


## Every account at the entrance of stage `first`. tune.py names the cache file after everything
## that can change it, so a redesigned chapter doesn't replay the earlier ones.
func _enter(first: int, chapter_start: int) -> bool:
	var file := FileAccess.open(_spec.entry, FileAccess.READ)
	if file:
		_entry.assign(file.get_var())
		file.close()
	else:
		for account in int(_spec.accounts):
			var fresh := H.new_save(_catalog)
			_entry.append({"save": fresh.to_dict(), "rng": H.rng(account).state})
		if not _walk(0, chapter_start):
			return false
		file = FileAccess.open(_spec.entry, FileAccess.WRITE)
		if file:
			file.store_var(_entry)
			file.close()
	_trace("accounts ready")
	return _walk(chapter_start, first)


## Clears stages from..to-1 as they are on disk, moving the entry accounts forward.
func _walk(from: int, to: int) -> bool:
	for k in range(from, to):
		var runs := Batch.map_indices(_entry.size(), _advance.bind(k, 0, PACING.MAX_ATTEMPTS))
		if _stalls(runs):
			_fail("Accounts stall at %s. Fix it first." % _catalog.stages[k].id)
			return false
		_entry.assign(runs)
	return true


func _save(account: int) -> PlayerSave:
	return PlayerSave.from_dict((_entry[account].save as Dictionary).duplicate(true))


func _set_stage(k: int, stage: StageData) -> void:
	_catalog.stages[k] = stage


## Progress for whoever is watching: a chapter takes minutes and Godot's output arrives at the end.
func _trace(text: String) -> void:
	var file := FileAccess.open(_spec.trace, FileAccess.READ_WRITE)
	if file:
		file.seek_end()
		file.store_line("%4d s  %s" % [Time.get_ticks_msec() / 1000, text])
		file.close()


func _in_pool(troop: TroopData) -> bool:
	return String(troop.id) in _pool or String(troop.family) in _pool


static func _families(stages: Array[StageData]) -> Array:
	var result := {}
	for stage in stages:
		for troop in stage.enemies:
			if troop:
				result[String(troop.family)] = true
	return result.keys()


static func _stalls(runs: Array) -> int:
	return runs.filter(func(r: Dictionary) -> bool: return r.repeats < 0).size()


## Stalled accounts count as MAX_REPEATS.
static func _mean_repeats(runs: Array) -> float:
	var sum := 0.0
	for run: Dictionary in runs:
		sum += run.repeats if run.repeats >= 0 else MAX_REPEATS
	return sum / runs.size()


## What the accounts field, and how many troops can't level further without more stars.
func _arrival_summary() -> String:
	var levels := 0
	var stars := 0
	var capped := 0
	var count := 0
	for account in _entry.size():
		var save := _save(account)
		for id in save.team:
			if id:
				var owned: PlayerSave.OwnedTroop = save.troops[id]
				count += 1
				levels += owned.level
				stars += owned.stars
				capped += int(owned.level >= Upgrades.level_cap(owned, _catalog.balance))
	count = maxi(count, 1)
	return (
		"Lv %d, %.1f stars, %d%% at their star level cap"
		% [levels / count, float(stars) / count, 100 * capped / count]
	)


func _save_solution(rows: Array[Dictionary]) -> void:
	var data := rows.map(
		func(row: Dictionary) -> Dictionary:
			return {
				"stage": String(row.stage.id),
				"level": row.stage.level,
				"enemies": _ids(row.stage.enemies),
				"ref_team": _ids(row.stage.reference_team),
				"pace": row.mean,
				"stalls": row.stalls,
				"ref": row.ref,
				"ok": row.ok,
				"seconds": row.seconds,
			}
	)
	var file := FileAccess.open(_spec.solution, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()


func _print_solved(row: Dictionary) -> void:
	var stage: StageData = row.stage
	var notes: Array[String] = []
	if not row.paced:
		notes.append("PACE")
	if not row.ref_ok:
		notes.append("REF")
	if row.stalls:
		notes.append("%d STALLS" % row.stalls)
	print(
		(
			"%-11s %s Lv %3d  pace %5.2f  ref %5.1f%%  %s  %s%s"
			% [
				stage.id,
				"boss" if stage.is_boss else "    ",
				stage.level,
				row.mean,
				row.ref,
				"ok" if row.ok else "FAIL " + "+".join(notes),
				_ids(stage.enemies),
				"  (lineup changed)" if row.changed else "",
			]
		)
	)
	print("            ref team %s" % _ids(stage.reference_team))
	print("            arriving teams: %s  [%d s]" % [row.arriving, row.seconds])
