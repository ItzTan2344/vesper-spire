class_name Duel
extends RefCounted
## Rival duels: each local day five rival teams challenge the player, weakest first. Starting a
## fight spends one of the day's attempts, a win pays that rival once and raises the rating, a
## defeat lowers it. The same day always gives the same rivals. Pure apart from the save.

const SLOTS := 5
const RANKS: Array[String] = ["Initiate", "Squire", "Knight", "Warden", "Marshal", "Archon"]
const FIRST_NAMES: Array[String] = [
	"Ilsa",
	"Brannoch",
	"Maelis",
	"Tovin",
	"Sorrel",
	"Quillon",
	"Haldis",
	"Perrin",
	"Neve",
	"Orrick",
	"Vesna",
	"Dagan",
	"Lorne",
	"Ysolt",
	"Corvane",
	"Mirelle",
]
const EPITHETS: Array[String] = [
	"the Pale",
	"of the Ash Road",
	"Lanternbearer",
	"Saltborn",
	"the Unbowed",
	"Wickwalker",
	"of Hollow Bell",
	"the Quiet",
	"Stormwright",
	"Thornkeeper",
	"the Late",
	"Gladeward",
]


static func random_name(rng: RandomNumberGenerator) -> String:
	return (
		"%s %s"
		% [FIRST_NAMES[rng.randi() % FIRST_NAMES.size()], EPITHETS[rng.randi() % EPITHETS.size()]]
	)


static func is_unlocked(save: PlayerSave, balance: BalanceData) -> bool:
	return save.cleared.size() >= balance.duel_unlock_cleared


## Starts `day` for the save if it isn't the current one. Returns true if the save changed.
static func sync(save: PlayerSave, day: int) -> bool:
	if save.duel_day == day:
		return false
	save.duel_day = day
	save.duel_used = 0
	save.duel_beaten = []
	return true


static func attempts_left(save: PlayerSave, balance: BalanceData) -> int:
	return maxi(balance.duel_attempts - save.duel_used, 0)


static func is_beaten(save: PlayerSave, slot: int) -> bool:
	return save.duel_beaten.has(slot)


static func can_fight(save: PlayerSave, slot: int, balance: BalanceData) -> bool:
	return (
		is_unlocked(save, balance)
		and StageFlow.has_team(save)
		and not is_beaten(save, slot)
		and attempts_left(save, balance) > 0
	)


## Spends an attempt. Call it when the fight starts, so leaving a battle can't dodge a loss.
static func begin(save: PlayerSave, slot: int, balance: BalanceData) -> bool:
	if not can_fight(save, slot, balance):
		return false
	save.duel_used += 1
	return true


## 0 for the first rank, then one more per `duel_rating_per_rank` rating, capped at the last.
@warning_ignore("integer_division")
static func rank_index(rating: int, balance: BalanceData) -> int:
	return mini(rating / maxi(balance.duel_rating_per_rank, 1), RANKS.size() - 1)


static func rank_name(rating: int, balance: BalanceData) -> String:
	return RANKS[rank_index(rating, balance)]


## The player's strength for scaling rivals: the average level of their four highest troops.
@warning_ignore("integer_division")
static func power_level(save: PlayerSave) -> int:
	var levels: Array[int] = []
	for owned: PlayerSave.OwnedTroop in save.troops.values():
		levels.append(owned.level)
	levels.sort()
	levels.reverse()
	var top := levels.slice(0, PlayerSave.TEAM_SIZE)
	if top.is_empty():
		return 1
	var total := 0
	for level in top:
		total += level
	return maxi(total / top.size(), 1)


## The rivals of `day`, slot 1 (weakest) to 5.
static func rivals(save: PlayerSave, catalog: Catalog, day: int) -> Array[StageData]:
	var result: Array[StageData] = []
	for slot in range(1, SLOTS + 1):
		result.append(rival(save, catalog, day, slot))
	return result


static func rival(save: PlayerSave, catalog: Catalog, day: int, slot: int) -> StageData:
	var balance := catalog.balance
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("duel_%d_%d" % [day, slot])
	var stage := StageData.new()
	stage.id = StringName("duel_%d" % slot)
	stage.display_name = random_name(rng)
	stage.duel_slot = slot
	stage.level = maxi(power_level(save) + balance.duel_level_offsets[slot - 1], 1)
	stage.is_boss = slot == SLOTS
	stage.enemies = _team(rng, slot, catalog)
	stage.affixes = [null, null, null, null]
	stage.gold = balance.duel_gold[slot - 1]
	stage.crystals = balance.duel_crystals[slot - 1]
	return stage


## Applies a duel's outcome. A win pays once per rival per day; a defeat costs rating.
static func resolve(save: PlayerSave, stage: StageData, won: bool, catalog: Catalog) -> StageReward:
	var balance := catalog.balance
	var gained := StageReward.new()
	gained.won = won
	if not won:
		save.battles_lost += 1
		save.duel_rating = maxi(save.duel_rating - balance.duel_rating_loss, 0)
		return gained
	save.battles_won += 1
	if is_beaten(save, stage.duel_slot):
		return gained
	save.duel_beaten.append(stage.duel_slot)
	save.duel_rating += balance.duel_rating_win[stage.duel_slot - 1]
	gained.gold = stage.gold
	gained.crystals = stage.crystals
	for key in StageReward.CURRENCIES:
		save.set(key, save.get(key) + gained.get(key))
	return gained


## A rival team built around one family: two of its troops at the lowest slots, three above,
## and the last rival fields a Legendary. Tankiest in front.
static func _team(rng: RandomNumberGenerator, slot: int, catalog: Catalog) -> Array[TroopData]:
	var families: Array[FamilyData] = catalog.balance.families
	var family: FamilyData = families[rng.randi() % families.size()]
	var common: Array[TroopData] = []
	var themed: Array[TroopData] = []
	var legends: Array[TroopData] = []
	var ids: Array = catalog.troops.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id: StringName in ids:
		var troop: TroopData = catalog.troops[id]
		if troop.rarity == &"legendary":
			legends.append(troop)
		elif troop.family == family.id:
			themed.append(troop)
		else:
			common.append(troop)
	var picked: Array[TroopData] = []
	if slot == SLOTS:
		picked.append(_take(rng, legends))
	var themed_count := 2 + int(slot >= 3) + int(slot == SLOTS)
	while picked.size() < themed_count and not themed.is_empty():
		picked.append(_take(rng, themed))
	while picked.size() < PlayerSave.TEAM_SIZE:
		picked.append(_take(rng, common))
	picked.sort_custom(
		func(a: TroopData, b: TroopData) -> bool:
			if a.base_stats.hp != b.base_stats.hp:
				return a.base_stats.hp > b.base_stats.hp
			return String(a.id) < String(b.id)
	)
	return picked


static func _take(rng: RandomNumberGenerator, pool: Array[TroopData]) -> TroopData:
	return pool.pop_at(rng.randi() % pool.size())
