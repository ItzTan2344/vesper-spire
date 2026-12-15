extends SceneTree
## Headless game inspector for tools/game_inspect.py.
## Subcommands (args after --):
##   catalog <kind> <id_filter>
##   battle <stage_id|-> <team_csv|-> <enemies_csv|-> <level> <seed> <trace:0|1>
##   scene <scene_path> <WxH>

const SAVE_PATH := "user://inspect.json"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "catalog"
	match mode:
		"catalog":
			var kind: String = args[1] if args.size() > 1 else "summary"
			var id_filter: String = args[2] if args.size() > 2 else ""
			_run_catalog(kind, id_filter)
		"battle":
			if args.size() < 7:
				_err("battle requires 6 arguments")
				return
			_run_battle(args[1], args[2], args[3], int(args[4]), int(args[5]), args[6] == "1")
		"scene":
			if args.size() < 3:
				_err("scene requires path and WxH")
				return
			await _run_scene(args[1], args[2])
		_:
			_err("unknown mode: " + mode)


func _err(message: String) -> void:
	print("INSPECT ERROR: " + message)
	quit(2)


func _run_catalog(kind: String, id_filter: String) -> void:
	var catalog := Catalog.load_default()
	var out := {}
	match kind:
		"summary":
			out = {
				"troops": catalog.troops.size(),
				"chapters": catalog.chapters.size(),
				"stages": catalog.stages.size(),
				"gear": catalog.gear.size(),
				"banners": catalog.banners.size(),
				"boons": catalog.boons.size(),
				"missions": catalog.missions.size(),
				"achievements": catalog.achievements.size(),
			}
		"troops":
			var rows: Array[Dictionary] = []
			for id: StringName in catalog.troops:
				if not id_filter.is_empty() and String(id) != id_filter:
					continue
				var t: TroopData = catalog.troops[id]
				var s := t.base_stats
				(
					rows
					. append(
						{
							"id": String(t.id),
							"name": t.display_name,
							"rarity": String(t.rarity),
							"family": String(t.family),
							"role": String(t.role),
							"element": String(t.element),
							"hp": s.hp if s else 0,
							"atk": s.atk if s else 0,
							"def": s.def if s else 0,
							"spd": s.spd if s else 0,
						}
					)
				)
			rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["id"] < b["id"])
			out = {"kind": "troops", "items": rows}
		"stages":
			var rows: Array[Dictionary] = []
			for stage in catalog.stages:
				if not id_filter.is_empty() and String(stage.id) != id_filter:
					continue
				(
					rows
					. append(
						{
							"id": String(stage.id),
							"name": stage.display_name,
							"level": stage.level,
							"is_boss": stage.is_boss,
							"enemies": _troop_ids(stage.enemies),
							"reference_team": _troop_ids(stage.reference_team),
							"omen": String(stage.omen.id) if stage.omen else "",
						}
					)
				)
			out = {"kind": "stages", "items": rows}
		"gear":
			var rows: Array[Dictionary] = []
			for id: StringName in catalog.gear:
				if not id_filter.is_empty() and String(id) != id_filter:
					continue
				var g: GearData = catalog.gear[id]
				(
					rows
					. append(
						{
							"id": String(g.id),
							"name": g.display_name,
							"slot": String(g.slot),
							"tier": g.tier,
						}
					)
				)
			rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["id"] < b["id"])
			out = {"kind": "gear", "items": rows}
		"boons":
			var rows: Array[Dictionary] = []
			for b in catalog.boons:
				if not id_filter.is_empty() and String(b.id) != id_filter:
					continue
				(
					rows
					. append(
						{
							"id": String(b.id),
							"name": b.display_name,
							"rarity": String(b.rarity),
						}
					)
				)
			out = {"kind": "boons", "items": rows}
		"missions":
			var rows: Array[Dictionary] = []
			for m in catalog.missions:
				if not id_filter.is_empty() and String(m.id) != id_filter:
					continue
				(
					rows
					. append(
						{
							"id": String(m.id),
							"title": m.title,
							"target": m.target,
							"crystals": m.crystals,
							"gold": m.gold,
							"xp_potions": m.xp_potions,
						}
					)
				)
			out = {"kind": "missions", "items": rows}
		_:
			_err("unknown catalog kind: " + kind)
			return
	print("JSON:" + JSON.stringify(out))
	quit(0)


func _run_battle(
	stage_arg: String,
	team_arg: String,
	enemies_arg: String,
	level_arg: int,
	battle_seed: int,
	include_trace: bool
) -> void:
	var catalog := Catalog.load_default()
	var stage: StageData = null
	if stage_arg != "-":
		for s in catalog.stages:
			if String(s.id) == stage_arg:
				stage = s
				break
		if stage == null:
			_err("unknown stage: " + stage_arg)
			return

	var level := level_arg if level_arg > 0 else (stage.level if stage else 1)
	var attackers: Array[TroopData] = []
	var defenders: Array[TroopData] = []
	if team_arg != "-":
		attackers = _resolve_team(team_arg, catalog)
		if attackers.is_empty():
			return
	elif stage:
		attackers = stage.reference_team
	else:
		_err("provide --team or --stage")
		return

	if enemies_arg != "-":
		defenders = _resolve_team(enemies_arg, catalog)
		if defenders.is_empty():
			return
	elif stage:
		defenders = stage.enemies
	else:
		_err("provide --enemies or --stage")
		return

	var scaled_atk := Leveling.team_at(attackers, level, catalog.balance)
	var scaled_def: Array[TroopData]
	if stage and enemies_arg == "-":
		scaled_def = StageFlow.enemy_team(stage, catalog.balance)
	else:
		scaled_def = Leveling.team_at(defenders, level, catalog.balance)

	var omen: OmenData = stage.omen if stage else null
	var affixes: Array[AffixData] = stage.affixes if stage else ([] as Array[AffixData])
	var sim := BattleSim.new(scaled_atk, scaled_def, battle_seed, catalog.balance, omen, affixes)
	var events := sim.run()

	var dmg_dealt := {}
	var dmg_taken := {}
	var healed := {}
	var kills := {}
	for u in sim.units:
		dmg_dealt[u.id] = 0
		dmg_taken[u.id] = 0
		healed[u.id] = 0
		kills[u.id] = 0

	var trace: Array[Dictionary] = []
	for ev in events:
		match ev.type:
			BattleEvent.Type.DAMAGE:
				if dmg_dealt.has(ev.actor):
					dmg_dealt[ev.actor] += ev.amount
				if dmg_taken.has(ev.target):
					dmg_taken[ev.target] += ev.amount
			BattleEvent.Type.HEAL:
				if healed.has(ev.actor):
					healed[ev.actor] += ev.amount
			BattleEvent.Type.DEATH:
				if kills.has(ev.actor):
					kills[ev.actor] += 1
		if include_trace:
			(
				trace
				. append(
					{
						"type": BattleEvent.Type.keys()[ev.type],
						"round": ev.round_num,
						"actor": ev.actor,
						"target": ev.target,
						"targets": ev.targets,
						"skill": String(ev.skill_id),
						"basic": ev.basic,
						"amount": ev.amount,
						"crit": ev.crit,
						"status": ev.status,
					}
				)
			)

	var unit_rows: Array[Dictionary] = []
	for u in sim.units:
		(
			unit_rows
			. append(
				{
					"id": u.id,
					"side": "attacker" if u.side == BattleSim.ATTACKER else "defender",
					"slot": u.slot,
					"troop": String(u.troop.id),
					"alive": u.is_alive(),
					"hp": u.hp,
					"max_hp": u.max_hp,
					"damage_dealt": dmg_dealt[u.id],
					"damage_taken": dmg_taken[u.id],
					"healed": healed[u.id],
					"kills": kills[u.id],
				}
			)
		)

	var payload := {
		"stage": String(stage.id) if stage else "",
		"level": level,
		"seed": battle_seed,
		"winner": "attacker" if sim.winner == BattleSim.ATTACKER else "defender",
		"rounds": sim.round_num,
		"events": events.size(),
		"units": unit_rows,
	}
	if include_trace:
		payload["trace"] = trace
	print("JSON:" + JSON.stringify(payload))
	quit(0)


func _run_scene(scene_path: String, size_str: String) -> void:
	var parts := size_str.to_lower().split("x")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		_err("invalid size: " + size_str)
		return
	var vp := Vector2i(int(parts[0]), int(parts[1]))
	var packed := ResourceLoader.load(scene_path) as PackedScene
	if packed == null:
		_err("could not load scene: " + scene_path)
		return
	var gs: Node = root.get_node("GameState")
	gs.save_path = SAVE_PATH
	gs.new_game()
	var screen: Node = packed.instantiate()
	root.add_child(screen)
	root.size = vp
	await process_frame
	await process_frame
	var nodes: Array[Dictionary] = []
	var stack: Array[Node] = [screen]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Window and node != root:
			continue
		var entry := {
			"path": str(screen.get_path_to(node)),
			"class": node.get_class(),
		}
		if node is CanvasItem:
			entry["visible"] = (node as CanvasItem).is_visible_in_tree()
		if node is Control:
			var r := (node as Control).get_global_rect()
			entry["rect"] = [
				roundi(r.position.x), roundi(r.position.y), roundi(r.size.x), roundi(r.size.y)
			]
		if node is Button:
			entry["text"] = (node as Button).text
			entry["disabled"] = (node as Button).disabled
		elif node is Label:
			entry["text"] = (node as Label).text
		nodes.append(entry)
		var children := node.get_children()
		for i in range(children.size() - 1, -1, -1):
			stack.append(children[i])
	screen.queue_free()
	await process_frame
	DirAccess.remove_absolute(SAVE_PATH)
	print("JSON:" + JSON.stringify({"scene": scene_path, "size": size_str, "nodes": nodes}))
	quit(0)


func _resolve_team(csv: String, catalog: Catalog) -> Array[TroopData]:
	var team: Array[TroopData] = []
	for raw: String in csv.split(","):
		var token := raw.strip_edges()
		if token.is_empty() or token == "-":
			team.append(null)
		elif catalog.troops.has(StringName(token)):
			team.append(catalog.troops[StringName(token)])
		else:
			_err("unknown troop: " + token)
			return []
	return team


func _troop_ids(list: Array[TroopData]) -> Array[String]:
	var out: Array[String] = []
	for t in list:
		out.append(String(t.id) if t else "-")
	return out
