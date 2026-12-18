extends SceneTree
## Headless troop and comp balance sim for tools/matchup_sim.py. Args after --:
## <mode solo|mixed|comps> <level> <seeds> <shard> <shards>
## Prints one JSON line of win counts for this shard; the Python side sums the shards.
## Every pairing is played with each team as attacker and as defender, so the round-cap rule
## (attacker loses) cancels out.

const RARITIES: Array[StringName] = [&"common", &"rare", &"epic", &"legendary"]

var _catalog: Catalog
var _level := 1
var _seeds := 1
var _shard := 0
var _shards := 1
var _played := 0
## Key -> [wins, games]
var _tally := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_catalog = Catalog.load_default()
	_level = int(args[1])
	_seeds = int(args[2])
	_shard = int(args[3])
	_shards = int(args[4])
	match args[0]:
		"solo":
			_solo()
		"mixed":
			_mixed()
		"comps":
			_comps()
		_:
			printerr("SIM ERROR: unknown mode %s" % args[0])
			quit(2)
			return
	print("JSON:" + JSON.stringify({"tally": _tally}))
	quit()


## Each troop against every other troop of its rarity, one on one.
func _solo() -> void:
	for rarity in RARITIES:
		var pool := _by_rarity(rarity)
		for i in pool.size():
			for j in range(i + 1, pool.size()):
				var a: Array[TroopData] = [pool[i]]
				var b: Array[TroopData] = [pool[j]]
				_match(a, b, _troop_key(pool[i]), _troop_key(pool[j]))


## Random teams of one troop per rarity, any family. A troop's score is the mean result of
## the teams it was in, so it reflects its value in ordinary mixed teams.
func _mixed() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var pools: Array = RARITIES.map(_by_rarity)
	var pairs := _seeds * 500  # Here `seeds` scales the number of random pairs, one battle each way.
	_seeds = 1
	for index in pairs:
		var a := _random_team(rng, pools)
		var b := _random_team(rng, pools)
		if index % _shards != _shard:
			continue
		_play_pair(a, b, index, a.map(_troop_key), b.map(_troop_key))


## Mono-family comps of one troop per rarity, every comp against every other family's comps.
## Tallied per comp ("family:a,b,c,d") and per family pair ("family>other").
func _comps() -> void:
	var comps: Array = []
	for family: FamilyData in _catalog.balance.families:
		var slots: Array = []
		for rarity in RARITIES:
			slots.append(
				_by_rarity(rarity).filter(func(t: TroopData) -> bool: return t.family == family.id)
			)
		for team in _product(slots):
			comps.append({"family": String(family.id), "team": _arranged(team)})
	var index := 0
	for i in comps.size():
		for j in range(i + 1, comps.size()):
			if comps[i].family == comps[j].family:
				continue
			index += 1
			if index % _shards != _shard:
				continue
			var a: Array[TroopData] = comps[i].team
			var b: Array[TroopData] = comps[j].team
			var a_keys := [_comp_key(comps[i]), comps[i].family + ">" + comps[j].family]
			var b_keys := [_comp_key(comps[j]), comps[j].family + ">" + comps[i].family]
			_play_pair(a, b, index, a_keys, b_keys)


func _match(a: Array[TroopData], b: Array[TroopData], a_key: String, b_key: String) -> void:
	_played += 1
	if _played % _shards == _shard:
		_play_pair(a, b, _played, [a_key], [b_key])


## Plays `_seeds` battles each way and credits every key of each side.
func _play_pair(
	a: Array[TroopData], b: Array[TroopData], index: int, a_keys: Array, b_keys: Array
) -> void:
	var la := Leveling.team_at(a, _level, _catalog.balance)
	var lb := Leveling.team_at(b, _level, _catalog.balance)
	var a_wins := 0
	for s in _seeds:
		var battle_seed := index * 1000 + s
		var first := BattleSim.new(la, lb, battle_seed, _catalog.balance)
		first.run(false)
		a_wins += int(first.winner == BattleSim.ATTACKER)
		var second := BattleSim.new(lb, la, battle_seed, _catalog.balance)
		second.run(false)
		a_wins += int(second.winner == BattleSim.DEFENDER)
	for key: String in a_keys:
		_credit(key, a_wins, _seeds * 2)
	for key: String in b_keys:
		_credit(key, _seeds * 2 - a_wins, _seeds * 2)


func _credit(key: String, wins: int, games: int) -> void:
	var row: Array = _tally.get_or_add(key, [0, 0])
	row[0] += wins
	row[1] += games


func _by_rarity(rarity: StringName) -> Array[TroopData]:
	var result: Array[TroopData] = []
	var ids: Array = _catalog.troops.keys()
	ids.sort()
	for id: StringName in ids:
		if _catalog.troops[id].rarity == rarity:
			result.append(_catalog.troops[id])
	return result


func _random_team(rng: RandomNumberGenerator, pools: Array) -> Array[TroopData]:
	var team: Array[TroopData] = []
	for pool: Array[TroopData] in pools:
		team.append(pool[rng.randi() % pool.size()])
	return _arranged(team)


## Tankiest (highest HP) in front, like the rival duel teams.
func _arranged(team: Array) -> Array[TroopData]:
	var result: Array[TroopData] = []
	result.assign(team)
	result.sort_custom(
		func(x: TroopData, y: TroopData) -> bool:
			if x.base_stats.hp != y.base_stats.hp:
				return x.base_stats.hp > y.base_stats.hp
			return String(x.id) < String(y.id)
	)
	return result


func _product(slots: Array) -> Array:
	var result: Array = [[]]
	for options: Array in slots:
		var grown: Array = []
		for partial: Array in result:
			for troop: TroopData in options:
				grown.append(partial + [troop])
		result = grown
	return result


func _comp_key(comp: Dictionary) -> String:
	var ids: Array = comp.team.map(func(t: TroopData) -> String: return String(t.id))
	return "%s:%s" % [comp.family, ",".join(ids)]


func _troop_key(troop: TroopData) -> String:
	return "%d %s %s" % [RARITIES.find(troop.rarity), troop.rarity, troop.id]
