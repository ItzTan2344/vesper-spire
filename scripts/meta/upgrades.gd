class_name Upgrades
extends RefCounted
## Gaining troops, levels, stars, skill levels and gear.
## Each action returns false, changing nothing, if it can't happen.


## "new", "dupe" or "crystals" (a duplicate no star-up can use any more).
static func add_troop(save: PlayerSave, id: StringName, balance: BalanceData) -> String:
	if not save.troops.has(id):
		save.troops[id] = PlayerSave.OwnedTroop.new()
		return "new"
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	if owned.dupes >= _remaining_dupes(owned, balance):
		save.crystals += balance.spare_dupe_crystals
		return "crystals"
	owned.dupes += 1
	return "dupe"


static func _remaining_dupes(owned: PlayerSave.OwnedTroop, balance: BalanceData) -> int:
	var needed := 0
	for i in range(owned.stars, balance.max_stars):
		needed += balance.star_costs[i]
	return needed


## Adds shards of an owned boss troop. Every boss_shards_per_dupe of them becomes a duplicate.
static func add_boss_shards(
	save: PlayerSave, id: StringName, amount: int, balance: BalanceData
) -> void:
	var owned: PlayerSave.OwnedTroop = save.troops.get(id)
	var rate := balance.boss_shards_per_dupe
	if owned == null or amount < 0 or rate <= 0:
		return
	if amount > 9223372036854775807 - owned.boss_shards:
		return
	var total := owned.boss_shards + amount
	@warning_ignore("integer_division")
	var copies := total / rate
	var room := maxi(0, _remaining_dupes(owned, balance) - owned.dupes)
	var kept := mini(copies, room)
	var surplus := copies - kept
	var payout := balance.spare_dupe_crystals
	@warning_ignore("integer_division")
	if payout > 0 and surplus > (9223372036854775807 - save.crystals) / payout:
		return
	owned.boss_shards = total % rate
	owned.dupes += kept
	save.crystals += surplus * payout


static func level_cap(owned: PlayerSave.OwnedTroop, balance: BalanceData) -> int:
	return balance.levels_per_star * (owned.stars + 1)


## {"potions", "gold"} for the next level.
static func level_cost(level: int, balance: BalanceData) -> Dictionary:
	@warning_ignore("integer_division")
	var potions := balance.level_potions_base + level / balance.level_potions_step
	return {
		"potions": potions,
		"gold": balance.level_gold * level,
	}


static func can_level_up(save: PlayerSave, id: StringName, balance: BalanceData) -> bool:
	return level_up_preview(save, id, 1, balance).levels == 1


static func level_up(save: PlayerSave, id: StringName, balance: BalanceData) -> bool:
	return level_up_many(save, id, 1, balance) == 1


## {"levels", "potions", "gold"} for up to `max_steps` level-ups (`max_steps < 0` = max to cap).
static func level_up_preview(
	save: PlayerSave, id: StringName, max_steps: int, balance: BalanceData
) -> Dictionary:
	var owned: PlayerSave.OwnedTroop = save.troops.get(id)
	if owned == null:
		return {"levels": 0, "potions": 0, "gold": 0}
	var cap := level_cap(owned, balance)
	var limit := cap - owned.level if max_steps < 0 else mini(max_steps, cap - owned.level)
	var rem_potions := save.xp_potions
	var rem_gold := save.gold
	var levels := 0
	var potions := 0
	var gold := 0
	for i in limit:
		var cost := level_cost(owned.level + i, balance)
		if rem_potions < cost.potions or rem_gold < cost.gold:
			break
		rem_potions -= cost.potions
		rem_gold -= cost.gold
		potions += cost.potions
		gold += cost.gold
		levels += 1
	return {"levels": levels, "potions": potions, "gold": gold}


## Applies up to `max_steps` level-ups (`max_steps < 0` = max affordable to cap).
## Returns the number of levels gained.
static func level_up_many(
	save: PlayerSave, id: StringName, max_steps: int, balance: BalanceData
) -> int:
	var preview := level_up_preview(save, id, max_steps, balance)
	var levels: int = preview.levels
	if levels <= 0:
		return 0
	save.xp_potions -= preview.potions
	save.gold -= preview.gold
	(save.troops[id] as PlayerSave.OwnedTroop).level += levels
	return levels


## {"dupes", "shards"} the next star-up would spend, or {} at max stars.
static func star_cost(owned: PlayerSave.OwnedTroop, balance: BalanceData) -> Dictionary:
	if owned.stars >= balance.max_stars:
		return {}
	var needed := balance.star_costs[owned.stars]
	var dupes := mini(owned.dupes, needed)
	return {"dupes": dupes, "shards": needed - dupes}


static func can_star_up(save: PlayerSave, id: StringName, balance: BalanceData) -> bool:
	if not save.troops.has(id):
		return false
	var cost := star_cost(save.troops[id], balance)
	return not cost.is_empty() and save.universal_shards >= cost.shards


## Spends duplicates first, then universal shards for the gap.
static func star_up(save: PlayerSave, id: StringName, balance: BalanceData) -> bool:
	if not can_star_up(save, id, balance):
		return false
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	var cost := star_cost(owned, balance)
	owned.dupes -= cost.dupes
	save.universal_shards -= cost.shards
	owned.stars += 1
	return true


static func skill_cost(skill_level: int, balance: BalanceData) -> int:
	return balance.skill_gold * skill_level


## `index` is 0 for Skill 1, 1 for Skill 2.
static func can_skill_up(save: PlayerSave, id: StringName, index: int, catalog: Catalog) -> bool:
	var owned: PlayerSave.OwnedTroop = save.troops.get(id)
	if owned == null or index < 0 or index >= owned.skill_levels.size():
		return false
	var troop: TroopData = catalog.troops.get(id)
	if not troop or not skill_scales(troop.skill_1 if index == 0 else troop.skill_2):
		return false
	var current := owned.skill_levels[index]
	var balance := catalog.balance
	return current < balance.skill_max_level and save.gold >= skill_cost(current, balance)


static func skill_scales(skill: SkillData) -> bool:
	if skill == null:
		return false
	for effect in skill.effects:
		if effect.type != EffectData.Type.APPLY_STATUS and effect.multiplier != 0.0:
			return true
	return false


static func skill_up(save: PlayerSave, id: StringName, index: int, catalog: Catalog) -> bool:
	if not can_skill_up(save, id, index, catalog):
		return false
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	save.gold -= skill_cost(owned.skill_levels[index], catalog.balance)
	owned.skill_levels[index] += 1
	return true


## Puts gear copy `uid` on troop `id`, taking it off whoever wore it.
static func equip(save: PlayerSave, id: StringName, uid: int, catalog: Catalog) -> bool:
	if not save.gear.has(uid) or not save.troops.has(id):
		return false
	var previous := save.gear_owner(uid)
	if previous:
		var worn: Dictionary = save.troops[previous].gear
		worn.erase(worn.find_key(uid))
	var piece: GearData = catalog.gear[save.gear[uid]]
	save.troops[id].gear[piece.slot] = uid
	return true


## Puts the best gear on the team: highest tier, then enhancement level, strongest troop
## (highest level, then Front first) choosing first, so whole sets tend to land together.
## Only free gear and gear already on the team moves; benched troops keep theirs.
## Returns the number of team gear slots that changed.
static func auto_gear(save: PlayerSave, catalog: Catalog) -> int:
	var members: Array[StringName] = []
	for id in save.team:
		if id:
			members.append(id)
	members.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			var levels: Array[int] = [save.troops[a].level, save.troops[b].level]
			if levels[0] != levels[1]:
				return levels[0] > levels[1]
			return save.team.find(a) < save.team.find(b)
	)
	var pool: Array[int] = []
	for uid: int in save.gear:
		var owner := save.gear_owner(uid)
		if not owner or owner in members:
			pool.append(uid)
	var plan := {}
	for id in members:
		var worn: Dictionary = save.troops[id].gear
		var picks := {}
		for uid in pool:
			var slot: StringName = catalog.gear[save.gear[uid]].slot
			if (
				not picks.has(slot)
				or (
					_gear_rank(save, uid, worn, catalog)
					> _gear_rank(save, picks[slot], worn, catalog)
				)
			):
				picks[slot] = uid
		for uid: int in picks.values():
			pool.erase(uid)
		plan[id] = picks
	var changed := 0
	for id in members:
		var worn: Dictionary = save.troops[id].gear
		var slots := worn.merged(plan[id])
		for slot: StringName in slots:
			changed += int(worn.get(slot, 0) != plan[id].get(slot, 0))
		save.troops[id].gear = plan[id]
	return changed


## Tier first, then enhancement; ties keep the piece the troop already wears.
static func _gear_rank(save: PlayerSave, uid: int, worn: Dictionary, catalog: Catalog) -> int:
	var piece: GearData = catalog.gear[save.gear[uid]]
	return piece.tier * 100 + gear_level(save, uid) * 10 + int(worn.values().has(uid))


static func unequip(save: PlayerSave, id: StringName, slot: StringName) -> void:
	if save.troops.has(id):
		save.troops[id].gear.erase(slot)


static func gear_level(save: PlayerSave, uid: int) -> int:
	return save.gear_levels.get(uid, 0)


## Gold to enhance copy `uid` one more level, or -1 when it is missing or at the top level.
static func gear_cost(save: PlayerSave, uid: int, catalog: Catalog) -> int:
	if not save.gear.has(uid) or gear_level(save, uid) >= catalog.balance.gear_max_level:
		return -1
	var piece: GearData = catalog.gear[save.gear[uid]]
	return catalog.balance.gear_enhance_gold * piece.tier * (gear_level(save, uid) + 1)


static func can_enhance_gear(save: PlayerSave, uid: int, catalog: Catalog) -> bool:
	var cost := gear_cost(save, uid, catalog)
	return cost >= 0 and save.gold >= cost


static func enhance_gear(save: PlayerSave, uid: int, catalog: Catalog) -> bool:
	if not can_enhance_gear(save, uid, catalog):
		return false
	save.gold -= gear_cost(save, uid, catalog)
	save.gear_levels[uid] = gear_level(save, uid) + 1
	return true


## Gear copy `uid` as worn: the catalog piece with its enhancement added to HP, ATK and DEF.
## Level 0 returns the catalog piece itself.
static func gear_piece(save: PlayerSave, uid: int, catalog: Catalog) -> GearData:
	var piece: GearData = catalog.gear[save.gear[uid]]
	var level := gear_level(save, uid)
	if level == 0:
		return piece
	var mult := 1.0 + catalog.balance.gear_bonus_per_level * level
	var result: GearData = piece.duplicate()
	result.stats = piece.stats.duplicate()
	result.stats.hp = roundi(piece.stats.hp * mult)
	result.stats.atk = roundi(piece.stats.atk * mult)
	result.stats.def = roundi(piece.stats.def * mult)
	return result
