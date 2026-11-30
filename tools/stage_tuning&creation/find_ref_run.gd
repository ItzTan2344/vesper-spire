extends SceneTree
## Headless reference-team finder for tools/stage_tuning&creation/find_ref.py.
## The only arg after -- is a JSON spec file (see find_ref.py).

const NORMAL_BAND := [0.70, 0.85]
const BOSS_BAND := [0.50, 0.65]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0]) if args else "")
	if not parsed is Dictionary:
		return _fail("Bad spec file")
	var spec: Dictionary = parsed
	var stage_id := StringName(spec.stage)
	var top := int(spec.top)
	var screen := int(spec.screen)
	var seeds := int(spec.seeds)
	var level_override := int(spec.get("level", 0))
	var swaps: Array = spec.get("swaps", [])
	var pool_filter: Array = spec.get("pool", [])
	var as_json := bool(spec.get("json", false))

	var catalog := Catalog.load_default()
	var matches := catalog.stages.filter(func(s: StageData) -> bool: return s.id == stage_id)
	if matches.is_empty():
		return _fail("Unknown stage: %s" % stage_id)
	var stage: StageData = matches[0].duplicate()
	if level_override > 0:
		stage.level = level_override
	if not swaps.is_empty():
		var enemies_copy: Array[TroopData] = stage.enemies.duplicate()
		for pair: String in swaps:
			var parts := pair.split("=")
			if (
				parts.size() != 2
				or not catalog.troops.has(StringName(parts[0]))
				or not catalog.troops.has(StringName(parts[1]))
			):
				return _fail("Bad swap: %s" % pair)
			var idx := enemies_copy.find(catalog.troops[StringName(parts[0])])
			if idx < 0:
				return _fail("%s is not an enemy on %s" % [parts[0], stage.id])
			enemies_copy[idx] = catalog.troops[StringName(parts[1])]
		stage.enemies = enemies_copy

	var band: Array = BOSS_BAND if stage.is_boss else NORMAL_BAND
	var lo: float = band[0]
	var hi: float = band[1]
	var mid := (lo + hi) * 0.5
	var enemies := StageFlow.enemy_team(stage, catalog.balance)
	var current_attackers := Leveling.team_at(stage.reference_team, stage.level, catalog.balance)
	var current_wr := (
		float(_wins(current_attackers, enemies, 0, seeds, catalog.balance, stage)) / seeds
	)

	var pool: Array[TroopData] = []
	for troop: TroopData in catalog.troops.values():
		if troop.rarity == &"legendary":
			continue
		if (
			not pool_filter.is_empty()
			and not (String(troop.id) in pool_filter or String(troop.family) in pool_filter)
		):
			continue
		pool.append(troop)
	pool.sort_custom(func(a: TroopData, b: TroopData) -> bool: return String(a.id) < String(b.id))

	var found: Array[Dictionary] = []
	for slot in stage.reference_team.size():
		if stage.reference_team[slot] == null:
			continue
		for candidate in pool:
			if stage.reference_team.has(candidate):
				continue
			var team := stage.reference_team.duplicate()
			team[slot] = candidate
			var attackers := Leveling.team_at(team, stage.level, catalog.balance)
			var w_screen := _wins(attackers, enemies, 0, screen, catalog.balance, stage)
			var wr_screen := float(w_screen) / screen
			if wr_screen < lo - 0.08 or wr_screen > hi + 0.08:
				continue
			var total := w_screen + _wins(attackers, enemies, screen, seeds, catalog.balance, stage)
			var wr := float(total) / seeds
			if wr >= lo and wr <= hi:
				var ids := team.map(func(t: TroopData) -> String: return String(t.id) if t else "-")
				found.append({"wr": wr * 100.0, "dist": absf(wr - mid), "team": ",".join(ids)})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.dist < b.dist)
	var top_rows := found.slice(0, top)
	if as_json:
		var out_rows := top_rows.map(
			func(r: Dictionary) -> Dictionary: return {"wr": r.wr, "team": r.team}
		)
		print(
			(
				"JSON:"
				+ (
					JSON
					. stringify(
						{
							"stage": String(stage.id),
							"level": stage.level,
							"boss": stage.is_boss,
							"band": [roundi(lo * 100), roundi(hi * 100)],
							"current_wr": current_wr * 100.0,
							"matches": out_rows,
						}
					)
				)
			)
		)
		quit(0)
		return
	print(
		(
			"%s (Lv %d, %s, band %d-%d%%, current %.1f%%):"
			% [
				stage.id,
				stage.level,
				"boss" if stage.is_boss else "normal",
				roundi(lo * 100),
				roundi(hi * 100),
				current_wr * 100.0,
			]
		)
	)
	if top_rows.is_empty():
		print("  No single-slot non-Legendary swap landed in band.")
	for row in top_rows:
		print("  %5.1f%%  %s" % [row.wr, row.team])
	quit(0)


func _wins(
	attackers: Array[TroopData],
	enemies: Array[TroopData],
	first_seed: int,
	end_seed: int,
	balance: BalanceData,
	stage: StageData
) -> int:
	var wins := 0
	for battle_seed in range(first_seed, end_seed):
		var sim := BattleSim.new(
			attackers, enemies, battle_seed, balance, stage.omen, stage.affixes
		)
		sim.run()
		if sim.winner == BattleSim.ATTACKER:
			wins += 1
	return wins


func _fail(message: String) -> void:
	printerr("FIND_REF ERROR: " + message)
	quit(2)
