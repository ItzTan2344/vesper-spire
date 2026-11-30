class_name Summon
extends RefCounted
## Banner pulls with rarity rates and pity.


## Spends Crystals and pulls `count` troops. Returns [] if the player can't afford it.
## Each result is {"troop": TroopData, "result": "new" / "dupe" / "crystals"}.
static func pull(
	save: PlayerSave, catalog: Catalog, count: int, rng: RandomNumberGenerator
) -> Array[Dictionary]:
	var banner := catalog.banner
	var results: Array[Dictionary] = []
	@warning_ignore("integer_division")
	if count <= 0 or banner.cost <= 0 or count > save.crystals / banner.cost:
		return results
	save.crystals -= banner.cost * count
	save.total_pulls += count
	var time := int(Time.get_unix_time_from_system())
	var offset := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	for i in count:
		save.pity += 1
		var rarity := banner.pity_rarity if save.pity >= banner.pity else roll_rarity(banner, rng)
		if rarity == banner.pity_rarity:
			save.pity = 0
		var choices := banner.pool.filter(func(t: TroopData) -> bool: return t.rarity == rarity)
		if choices.is_empty():
			choices = banner.pool
		var troop: TroopData = _pick_troop(choices, save.focus_family, banner.focus_weight, rng)
		var result := Upgrades.add_troop(save, troop.id, catalog.balance)
		save.add_history(banner.id, troop.id, result, time, offset)
		results.append({"troop": troop, "result": result})
	return results


static func _pick_troop(
	choices: Array[TroopData],
	focus_family: StringName,
	focus_weight: float,
	rng: RandomNumberGenerator
) -> TroopData:
	if focus_family == &"" or focus_weight <= 1.0:
		return choices[rng.randi_range(0, choices.size() - 1)]
	var total := 0.0
	for troop in choices:
		total += focus_weight if troop.family == focus_family else 1.0
	var roll := rng.randf() * total
	for troop in choices:
		roll -= focus_weight if troop.family == focus_family else 1.0
		if roll < 0.0:
			return troop
	return choices[-1]


static func roll_rarity(banner: BannerData, rng: RandomNumberGenerator) -> StringName:
	var total := 0.0
	for weight: float in banner.rates.values():
		total += weight
	var roll := rng.randf() * total
	for rarity: StringName in banner.rates:
		roll -= banner.rates[rarity]
		if roll < 0.0:
			return rarity
	return banner.rates.keys()[-1]
