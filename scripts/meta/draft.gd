class_name Draft
extends RefCounted
## Draft Gauntlet: build a squad one-of-three from the whole roster, then fight drafted rivals until
## the goal of wins or too many losses. Both sides fight at set levels with no gear or skill levels,
## so the player's own collection never matters. It pays nothing. Pure apart from the save.

enum Phase { NONE, PICKING, REINFORCING, READY, OVER }


static func phase(save: PlayerSave, balance: BalanceData) -> Phase:
	if save.draft_seed == 0:
		return Phase.NONE
	if save.draft_losses >= balance.draft_max_losses or save.draft_wins >= goal(balance):
		return Phase.OVER
	if save.draft_team.size() < PlayerSave.TEAM_SIZE:
		return Phase.PICKING
	return Phase.READY if save.draft_offer.is_empty() else Phase.REINFORCING


## Wins that complete a run: one per rival level.
static func goal(balance: BalanceData) -> int:
	return balance.draft_rival_offsets.size()


static func start(save: PlayerSave, catalog: Catalog, run_seed: int) -> void:
	save.draft_seed = maxi(run_seed, 1)
	save.draft_wins = 0
	save.draft_losses = 0
	save.draft_team = []
	save.draft_offer = _offer_for(save, catalog)


## Ends the run. The best score stays.
static func retire(save: PlayerSave) -> void:
	save.draft_seed = 0
	save.draft_team = []
	save.draft_offer = []


## Takes an offered troop into the next empty slot. False if it can't be picked now.
static func pick(save: PlayerSave, id: StringName, catalog: Catalog) -> bool:
	if phase(save, catalog.balance) != Phase.PICKING or not save.draft_offer.has(String(id)):
		return false
	save.draft_team.append(String(id))
	var full := save.draft_team.size() == PlayerSave.TEAM_SIZE
	save.draft_offer = [] as Array[String] if full else _offer_for(save, catalog)
	return true


## Puts an offered reinforcement in `slot`, replacing the troop there.
static func reinforce(save: PlayerSave, id: StringName, slot: int, balance: BalanceData) -> bool:
	if phase(save, balance) != Phase.REINFORCING or not save.draft_offer.has(String(id)):
		return false
	if slot < 0 or slot >= save.draft_team.size():
		return false
	save.draft_team[slot] = String(id)
	save.draft_offer = []
	return true


static func skip_offer(save: PlayerSave, balance: BalanceData) -> void:
	if phase(save, balance) == Phase.REINFORCING:
		save.draft_offer = []


static func swap(save: PlayerSave, a: int, b: int) -> void:
	var held := save.draft_team[a]
	save.draft_team[a] = save.draft_team[b]
	save.draft_team[b] = held


## The drafted ids as troops. An id that left the game becomes null.
static func troops(ids: Array[String], catalog: Catalog) -> Array[TroopData]:
	var result: Array[TroopData] = []
	for id in ids:
		result.append(catalog.troops.get(StringName(id)))
	return result


## The drafted squad, battle-ready.
static func team(save: PlayerSave, catalog: Catalog) -> Array[TroopData]:
	return Leveling.team_at(
		troops(save.draft_team, catalog), catalog.balance.draft_level, catalog.balance
	)


## The next rival. The run's seed and win count fix it, so a loss meets the same rival again.
static func stage(save: PlayerSave, catalog: Catalog) -> StageData:
	var balance := catalog.balance
	var rng := _rng("rival_%d_%d" % [save.draft_seed, save.draft_wins])
	var ids: Array[String] = []
	while ids.size() < PlayerSave.TEAM_SIZE:
		var offer := roll_offer(ids, catalog, rng)
		ids.append(offer[rng.randi() % offer.size()])
	var result := StageData.new()
	result.id = &"draft"
	result.draft_round = save.draft_wins + 1
	result.display_name = "Draft %d: %s" % [result.draft_round, Duel.random_name(rng)]
	result.level = maxi(balance.draft_level + balance.draft_rival_offsets[save.draft_wins], 1)
	result.enemies = troops(
		Array(StageFlow.formation(ids, catalog), TYPE_STRING, "", null), catalog
	)
	return result


## Records a fight. While the run goes on, a reinforcement offer follows, win or lose.
static func resolve(save: PlayerSave, won: bool, catalog: Catalog) -> StageReward:
	var result := StageReward.new()
	result.won = won
	if phase(save, catalog.balance) != Phase.READY:
		return result
	if won:
		save.battles_won += 1
		save.draft_wins += 1
		save.draft_best = maxi(save.draft_best, save.draft_wins)
	else:
		save.battles_lost += 1
		save.draft_losses += 1
	if phase(save, catalog.balance) == Phase.READY:
		save.draft_offer = _offer_for(save, catalog)
	return result


## Distinct troops of one rolled rarity, none already in `taken`. When a family in `taken` has a
## troop of that rarity left, one choice comes from it: a nudge towards bonuses, never forced.
static func roll_offer(
	taken: Array[String], catalog: Catalog, rng: RandomNumberGenerator
) -> Array[String]:
	var balance := catalog.balance
	var rarity := TroopData.RARITIES[rng.rand_weighted(balance.draft_rarity_weights)]
	var families := {}
	for troop in troops(taken, catalog):
		if troop:
			families[troop.family] = true
	var pool: Array[String] = []
	for id: StringName in catalog.troops:
		if catalog.troops[id].rarity == rarity and not taken.has(String(id)):
			pool.append(String(id))
	pool.sort()
	var kin := pool.filter(
		func(id: String) -> bool: return families.has(catalog.troops[StringName(id)].family)
	)
	var result: Array[String] = []
	if not kin.is_empty():
		result.append(kin[rng.randi() % kin.size()])
		pool.erase(result[0])
	while result.size() < balance.draft_choices and not pool.is_empty():
		result.append(pool.pop_at(rng.randi() % pool.size()))
	return result


static func _offer_for(save: PlayerSave, catalog: Catalog) -> Array[String]:
	var key := [save.draft_seed, save.draft_wins, save.draft_losses, save.draft_team.size()]
	return roll_offer(save.draft_team, catalog, _rng("offer_%d_%d_%d_%d" % key))


static func _rng(key: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("draft_" + key)
	return rng
