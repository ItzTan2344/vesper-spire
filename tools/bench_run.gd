extends SceneTree
## Performance benchmark runner for tools/bench.py.
## Modes (args after --):
##   sim <stage_id> <runs>
##   scenes <screens_csv|all> <runs>
##   frames <frame_count> <WxH>

const SCREENS := {
	"hub": "res://scenes/hub/hub.tscn",
	"stages": "res://scenes/stages/stages.tscn",
	"summon": "res://scenes/summon/summon.tscn",
	"team": "res://scenes/team/team.tscn",
	"troops": "res://scenes/troops/troops.tscn",
	"index": "res://scenes/index/index.tscn",
	"missions": "res://scenes/missions/missions.tscn",
	"settings": "res://scenes/settings/settings.tscn",
	"spire": "res://scenes/spire/spire.tscn",
	"duel": "res://scenes/duel/duel.tscn",
	"battle": "res://scenes/battle/battle.tscn",
}
const SAVE_PATH := "user://bench.json"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "sim"
	match mode:
		"sim":
			var stage_id: String = args[1] if args.size() > 1 else "stage_10"
			var runs: int = int(args[2]) if args.size() > 2 else 100
			_bench_sim(stage_id, maxi(1, runs))
		"scenes":
			var spec: String = args[1] if args.size() > 1 else "all"
			var runs: int = int(args[2]) if args.size() > 2 else 3
			await _bench_scenes(spec, maxi(1, runs))
		"frames":
			var count: int = int(args[1]) if args.size() > 1 else 120
			var size_str: String = args[2] if args.size() > 2 else "1280x720"
			await _bench_frames(maxi(10, count), size_str)
		_:
			print("BENCH ERROR: unknown mode " + mode)
			quit(2)


func _bench_sim(stage_id: String, runs: int) -> void:
	var catalog := Catalog.load_default()
	var stage: StageData = null
	for s in catalog.stages:
		if String(s.id) == stage_id:
			stage = s
			break
	if stage == null:
		print("BENCH ERROR: unknown stage " + stage_id)
		quit(2)
		return
	var team := Leveling.team_at(stage.reference_team, stage.level, catalog.balance)
	var foes := StageFlow.enemy_team(stage, catalog.balance)
	# Warmup
	BattleSim.new(team, foes, 0, catalog.balance, stage.omen, stage.affixes).run()

	var total_events := 0
	var samples: Array[float] = []
	var t_all := Time.get_ticks_usec()
	for i in runs:
		var t0 := Time.get_ticks_usec()
		var sim := BattleSim.new(team, foes, i, catalog.balance, stage.omen, stage.affixes)
		var evs := sim.run()
		var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
		samples.append(dt_ms)
		total_events += evs.size()
	var total_ms := float(Time.get_ticks_usec() - t_all) / 1000.0
	var stats := _summarize(samples)
	var payload := {
		"mode": "sim",
		"stage": stage_id,
		"runs": runs,
		"total_ms": snappedf(total_ms, 0.01),
		"battles_per_sec": snappedf(runs / maxf(total_ms / 1000.0, 0.0001), 0.1),
		"events_total": total_events,
		"ms_per_battle": stats,
	}
	print("JSON:" + JSON.stringify(payload))
	quit(0)


func _bench_scenes(spec: String, runs: int) -> void:
	_seed_save()
	var targets := _resolve_screens(spec)
	if targets.is_empty():
		print("BENCH ERROR: invalid screens " + spec)
		quit(2)
		return
	var rows: Array[Dictionary] = []
	for entry: Dictionary in targets:
		var path: String = entry["path"]
		var packed := ResourceLoader.load(path) as PackedScene
		if packed == null:
			print("BENCH ERROR: failed to load " + path)
			quit(100)
			return
		var samples: Array[float] = []
		for _i in runs:
			var t0 := Time.get_ticks_usec()
			var node: Node = packed.instantiate()
			if entry["name"] == "battle":
				node.set("battle_seed", 7)
			root.add_child(node)
			await process_frame
			var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
			samples.append(dt_ms)
			node.queue_free()
			await process_frame
		(
			rows
			. append(
				{
					"screen": entry["name"],
					"runs": runs,
					"ms": _summarize(samples),
				}
			)
		)
	DirAccess.remove_absolute(SAVE_PATH)
	print("JSON:" + JSON.stringify({"mode": "scenes", "results": rows}))
	quit(0)


func _bench_frames(frame_count: int, size_str: String) -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var parts := size_str.to_lower().split("x")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		print("BENCH ERROR: invalid size " + size_str)
		quit(2)
		return
	root.size = Vector2i(int(parts[0]), int(parts[1]))
	_seed_save()
	var gs: Node = root.get_node("GameState")
	var all: Array = gs.catalog.troops.values()
	var legendary: Array[TroopData] = []
	for t: TroopData in all:
		if t.rarity == &"legendary":
			legendary.append(t)
	var battle: Node = load("res://scenes/battle/battle.tscn").instantiate()
	var attackers: Array[TroopData] = []
	var defenders: Array[TroopData] = []
	attackers.assign(legendary.slice(0, 4))
	defenders.assign(legendary.slice(4, 8))
	battle.set("attackers", attackers)
	battle.set("defenders", defenders)
	battle.set("battle_seed", 11)
	root.add_child(battle)
	# Warmup 15 frames so shader compilation doesn't skew steady-state frame times.
	for _w in 15:
		await process_frame
	var samples: Array[float] = []
	var prev := Time.get_ticks_usec()
	for _f in frame_count:
		await process_frame
		var now := Time.get_ticks_usec()
		samples.append(float(now - prev) / 1000.0)
		prev = now
	battle.queue_free()
	await process_frame
	DirAccess.remove_absolute(SAVE_PATH)
	var stats := _summarize(samples)
	var avg_ms: float = stats["avg"]
	var payload := {
		"mode": "frames",
		"size": size_str,
		"frames": frame_count,
		"frame_ms": stats,
		"approx_fps": snappedf(1000.0 / maxf(avg_ms, 0.001), 0.1),
	}
	print("JSON:" + JSON.stringify(payload))
	quit(0)


func _seed_save() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = SAVE_PATH
	gs.new_game()
	var save: PlayerSave = gs.save
	var catalog: Catalog = gs.catalog
	for id: StringName in catalog.troops:
		Upgrades.add_troop(save, id, catalog.balance)
	save.crystals = 3000
	save.gold = 25000
	if catalog.spire and catalog.spire.unlock_stage:
		save.cleared[catalog.spire.unlock_stage.id] = true
		save.spire_best = 10
	gs.commit()


func _resolve_screens(spec: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if spec == "all":
		for key: String in SCREENS:
			out.append({"name": key, "path": SCREENS[key]})
		return out
	for raw: String in spec.split(","):
		var token := raw.strip_edges()
		if SCREENS.has(token):
			out.append({"name": token, "path": SCREENS[token]})
		else:
			return []
	return out


func _summarize(samples: Array[float]) -> Dictionary:
	var sorted := samples.duplicate()
	sorted.sort()
	var total := 0.0
	for v in sorted:
		total += v
	var n := sorted.size()
	return {
		"avg": snappedf(total / maxf(float(n), 1.0), 0.01),
		"p50": snappedf(sorted[int(n * 0.50)], 0.01),
		"p95": snappedf(sorted[mini(n - 1, int(n * 0.95))], 0.01),
		"p99": snappedf(sorted[mini(n - 1, int(n * 0.99))], 0.01),
		"max": snappedf(sorted[n - 1], 0.01),
	}
