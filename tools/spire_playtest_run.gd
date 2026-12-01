extends SceneTree

const FLOORS := 45
const ASCENT_LIMIT := 100
const TRIALS := 12
const CURRENCIES := [&"crystals", &"gold", &"xp_potions", &"universal_shards"]

var catalog: Catalog
var rng := RandomNumberGenerator.new()
var floors: Array[StageData] = []
var battle_seeds: Array[int] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	catalog = Catalog.load_default()
	for floor_number in range(1, FLOORS + 1):
		floors.append(Spire.stage_for(floor_number, catalog))
	var runs: Array[Dictionary] = []
	for strategy: String in PlaytestBot.STRATEGIES:
		for account_seed in range(int(args[1]), int(args[1]) + int(args[0])):
			var bot := PlaytestBot.new(catalog, strategy, account_seed)
			var report := bot.run()
			var row := {"strategy": strategy, "seed": account_seed, "campaign": report}
			if report.status == "complete":
				assert(Spire.is_unlocked(bot.save, catalog))
				rng.seed = hash("spire-playtest-%d" % account_seed)
				battle_seeds.clear()
				for trial in TRIALS:
					battle_seeds.append(rng.randi_range(6, 2147483647))
				row.merge(_measure(bot.save, account_seed))
			runs.append(row)
			print("%s seed %d: %s" % [strategy, account_seed, report.status])
	var file := FileAccess.open(args[2], FileAccess.WRITE)
	if not file or not file.store_string(JSON.stringify(runs)):
		push_error("Could not write Spire playtest results")
		quit(100)
		return
	file.close()
	print("Spire matrix complete")
	quit()


func _measure(account: PlayerSave, account_seed: int) -> Dictionary:
	var base := _tower(_copy(account))
	var advised := _tower(_copy(account), base)
	var replay: Array[Array] = []
	var save := _copy(account)
	for stage in catalog.stages:
		replay.append(_replay(save, stage, _sample(save, stage)))
	var boon_trials: Array[Dictionary] = []
	for floor_number in [maxi(1, base.depth), mini(FLOORS, base.depth + 1)]:
		var stage := Spire.stage_for(floor_number, catalog)
		var control := _sample(account, stage)
		var effects := {}
		for boon in catalog.boons:
			stage.boons.assign(boon.bonuses)
			effects[String(boon.id)] = _sample(account, stage)
		boon_trials.append({"floor": floor_number, "control": control, "effects": effects})
	return {
		"levels":
		Array(account.team).map(func(id: StringName) -> int: return account.troops[id].level),
		"tower": base,
		"advised": advised,
		"campaign_replay": replay,
		"ascent": _ascent(_copy(account), account_seed, true),
		"ascent_control": _ascent(_copy(account), account_seed, false),
		"boons": boon_trials,
	}


func _copy(save: PlayerSave) -> PlayerSave:
	return PlayerSave.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))


func _tower(save: PlayerSave, base := {}) -> Dictionary:
	var original := save.team.duplicate()
	var rows: Array[Dictionary] = []
	var depth := 0
	for stage in floors:
		save.team.assign(original)
		var number := stage.spire_floor
		if not base.is_empty() and depth != number - 1:
			break
		var fights: Array = (
			_sample(save, stage) if base.is_empty() else base.rows[number - 1].fights
		)
		if not base.is_empty() and fights.any(func(fight: Array) -> bool: return not fight[0]):
			var advice := TeamAdvisor.suggest(save, stage, catalog)
			save.team.assign(advice.team)
			if save.team != original:
				fights = _sample(save, stage)
		var row := {"fights": fights, "clear": [], "replay": []}
		if depth == number - 1:
			for fight: Array in fights:
				var reward := _resolve(save, stage, fight[0])
				row.clear.append(fight + reward)
				if fight[0]:
					depth = number
					break
			if depth == number:
				row.replay = _replay(save, stage, fights)
		rows.append(row)
	assert(save.spire_best == depth)
	return {"depth": depth, "rows": rows}


func _ascent(save: PlayerSave, account_seed: int, take_boons: bool) -> Dictionary:
	var fights: Array[Array] = []
	var picks: Array[Array] = []
	Ascent.start(save, account_seed)
	for _i in ASCENT_LIMIT:
		var stage := Ascent.stage(save, catalog)
		if not take_boons:
			stage.boons.clear()
		var fight := _fight(save, stage, battle_seeds[0])
		fights.append(fight + _resolve(save, stage, fight[0]))
		if not fight[0]:
			assert(not Ascent.is_running(save) and save.ascent_boons.is_empty())
			break
		if Ascent.has_offer(save):
			var offer := Ascent.offer(save, catalog)
			var pick := offer[posmod(hash([account_seed, stage.spire_floor]), offer.size())]
			var accepted := Ascent.pick(save, pick.id)
			assert(accepted)
			picks.append(
				[
					stage.spire_floor,
					offer.map(func(b: BoonData) -> String: return String(b.id)),
					pick.id
				]
			)
	if Ascent.is_running(save):
		Ascent.abandon(save)
	var depth := save.ascent_best
	assert(save.spire_best == 0)
	var restart: Array[Array] = []
	Ascent.start(save, account_seed)
	for _i in mini(depth, catalog.spire.boon_every):
		var stage := Ascent.stage(save, catalog)
		var fight := _fight(save, stage, battle_seeds[0])
		var reward := _resolve(save, stage, fight[0])
		assert(fight[0] and reward[0] == 0 and reward[3] == 0)
		restart.append(fight + reward)
	assert(save.ascent_best == depth)
	return {"depth": depth, "fights": fights, "picks": picks, "restart": restart}


func _sample(save: PlayerSave, stage: StageData) -> Array[Array]:
	var fights: Array[Array] = []
	for battle_seed in battle_seeds:
		fights.append(_fight(save, stage, battle_seed))
	return fights


func _fight(save: PlayerSave, stage: StageData, battle_seed: int) -> Array:
	var sim := BattleSim.new(
		StageFlow.player_team(save, catalog),
		StageFlow.enemy_team(stage, catalog.balance),
		6 + hash([String(stage.id), battle_seed]),
		catalog.balance,
		stage.omen,
		stage.affixes,
		stage.boons
	)
	var turns := 0
	for event in sim.run():
		turns += int(event.type == BattleEvent.Type.TURN_START)
	return [sim.winner == BattleSim.ATTACKER, turns, sim.round_num == catalog.balance.round_cap]


func _resolve(save: PlayerSave, stage: StageData, won: bool) -> Array:
	var before := CURRENCIES.map(func(key: StringName) -> int: return save.get(key))
	var reward := StageFlow.resolve_fight(save, stage, won, catalog, rng)
	var actual: Array = []
	for i in CURRENCIES.size():
		var delta: int = save.get(CURRENCIES[i]) - before[i]
		assert(delta == reward.get(CURRENCIES[i]) and (won or delta == 0))
		actual.append(delta)
	return actual


func _replay(save: PlayerSave, stage: StageData, fights: Array) -> Array[Array]:
	var rows: Array[Array] = []
	for fight: Array in fights:
		var reward := _resolve(save, stage, fight[0])
		assert(stage.spire_floor == 0 or (reward[0] == 0 and reward[3] == 0))
		rows.append(fight + reward)
	return rows
