extends RefCounted
## Independent simulations write disjoint slots. Keep input order for deterministic ties.


static func map_indices(count: int, work: Callable) -> Array:
	var rows := []
	rows.resize(count)
	if count > 0:
		var task := func(index: int) -> void: rows[index] = work.call(index)
		var group := WorkerThreadPool.add_group_task(task, count, mini(4, count))
		WorkerThreadPool.wait_for_group_task_completion(group)
	return rows


## Even a perfect (or winless) finish cannot bring this candidate back into the band.
static func outside_band(wins: int, played: int, seeds: int, band: Vector2) -> bool:
	return 100 * wins > band.y * seeds or 100 * (wins + seeds - played) < band.x * seeds


## Wins and round-cap losses. Only searches may discard an impossible candidate early.
static func tally(
	team: Array[TroopData],
	foes: Array[TroopData],
	stage: StageData,
	balance: BalanceData,
	seeds: int,
	band := Vector2.ZERO,
	start := 0,
	wins := 0
) -> Vector2i:
	var caps := 0
	for battle_seed in range(start, seeds):
		var sim := BattleSim.new(team, foes, battle_seed, balance, stage.omen, stage.affixes)
		sim.run(false)
		if sim.winner == BattleSim.ATTACKER:
			wins += 1
		elif sim.round_num >= balance.round_cap:
			caps += 1
		if band != Vector2.ZERO and outside_band(wins, battle_seed + 1, seeds, band):
			return Vector2i(-1, 0)
	return Vector2i(wins, caps)
