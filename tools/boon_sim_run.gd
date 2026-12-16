extends SceneTree
## Headless boon strength sim for tools/boon_sim.py. Args after --:
## <team ids "a,b" or "-"> <level or 0> <floors "12,18"> <seeds> <overrides "id=v1;v2,id=v" or "-">
## Prints one JSON line: the no-boon baseline and each boon's mean win rate over the floors.

var _catalog: Catalog


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_catalog = Catalog.load_default()
	var team: Array[TroopData] = []
	if args[0] == "-":
		team = _catalog.spire.unlock_stage.reference_team
	else:
		for id in args[0].split(","):
			if not _catalog.troops.has(StringName(id)):
				return _fail("Unknown troop: %s" % id)
			team.append(_catalog.troops[StringName(id)])
	var level := int(args[1])
	var floors: Array[int] = []
	for text in args[2].split(","):
		if int(text) < 1:
			return _fail("Bad floor: %s" % text)
		floors.append(int(text))
	var seeds := int(args[3])
	if args[4] != "-" and not _apply_overrides(args[4]):
		return

	var stages: Array[StageData] = []
	for floor_number in floors:
		stages.append(Spire.stage_for(floor_number, _catalog))
	var empty: Array[FamilyBonus] = []
	var rows := []
	for boon in _catalog.boons:
		rows.append(
			{
				"id": String(boon.id),
				"rarity": String(boon.rarity),
				"values": boon.bonuses.map(func(b: FamilyBonus) -> float: return b.value),
				"win": _mean_win(team, level, stages, seeds, boon.bonuses),
			}
		)
	var payload := {
		"team": ", ".join(team.map(func(t: TroopData) -> String: return String(t.id))),
		"level": level,
		"floors": floors,
		"seeds": seeds,
		"baseline": _mean_win(team, level, stages, seeds, empty),
		"boons": rows,
	}
	print("JSON:" + JSON.stringify(payload))
	quit()


## Mean win rate in percent over the floors. Level 0 means each floor's own enemy level.
func _mean_win(
	team: Array[TroopData],
	level: int,
	stages: Array[StageData],
	seeds: int,
	bonuses: Array[FamilyBonus]
) -> float:
	var wins := 0
	for stage in stages:
		var leveled := Leveling.team_at(team, level if level > 0 else stage.level, _catalog.balance)
		var foes := StageFlow.enemy_team(stage, _catalog.balance)
		for battle_seed in seeds:
			var sim := BattleSim.new(
				leveled, foes, battle_seed, _catalog.balance, stage.omen, stage.affixes, bonuses
			)
			sim.run(false)
			if sim.winner == BattleSim.ATTACKER:
				wins += 1
	return 100.0 * wins / (seeds * stages.size())


## "id=v1;v2" sets the boon's bonus values in order, in memory only (data files are untouched).
func _apply_overrides(text: String) -> bool:
	for pair in text.split(","):
		var parts := pair.split("=")
		var boon: BoonData = null
		for candidate in _catalog.boons:
			if parts.size() == 2 and candidate.id == StringName(parts[0]):
				boon = candidate
		if boon == null:
			_fail("Bad override (unknown boon?): %s" % pair)
			return false
		var values := parts[1].split(";")
		if values.size() != boon.bonuses.size():
			_fail(
				"%s has %d bonus value(s), got %d" % [boon.id, boon.bonuses.size(), values.size()]
			)
			return false
		var copies: Array[FamilyBonus] = []
		for index in values.size():
			var copy: FamilyBonus = boon.bonuses[index].duplicate()
			copy.value = float(values[index])
			copies.append(copy)
		boon.bonuses = copies
	return true


func _fail(message: String) -> void:
	printerr("SIM ERROR: " + message)
	quit(2)
