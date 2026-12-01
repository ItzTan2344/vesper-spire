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
	var still_needed := 0
	for i in range(owned.stars, balance.max_stars):
		still_needed += balance.star_costs[i]
	if owned.dupes >= still_needed:
		save.crystals += balance.spare_dupe_crystals
		return "crystals"
	owned.dupes += 1
	return "dupe"


## Adds shards of an owned boss troop. Every boss_shards_per_dupe of them becomes a duplicate.
static func add_boss_shards(
	save: PlayerSave, id: StringName, amount: int, balance: BalanceData
) -> void:
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	owned.boss_shards += amount
	while owned.boss_shards >= balance.boss_shards_per_dupe:
		owned.boss_shards -= balance.boss_shards_per_dupe
		add_troop(save, id, balance)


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
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	var cost := level_cost(owned.level, balance)
	return (
		owned.level < level_cap(owned, balance)
		and save.xp_potions >= cost.potions
		and save.gold >= cost.gold
	)


static func level_up(save: PlayerSave, id: StringName, balance: BalanceData) -> bool:
	if not can_level_up(save, id, balance):
		return false
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	var cost := level_cost(owned.level, balance)
	save.xp_potions -= cost.potions
	save.gold -= cost.gold
	owned.level += 1
	return true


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


static func unequip(save: PlayerSave, id: StringName, slot: StringName) -> void:
	save.troops[id].gear.erase(slot)
