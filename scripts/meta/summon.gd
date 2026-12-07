class_name Summon
extends RefCounted
## Banner pulls with rarity rates and pity.


## Spends Crystals and pulls `count` troops from `banner` (null = Standard). Returns [] if the
## player can't afford it. Each result is {"troop": TroopData, "result": "new" / "dupe" /
## "crystals"}.
static func pull(
	save: PlayerSave,
	catalog: Catalog,
	count: int,
	rng: RandomNumberGenerator,
	banner: BannerData = null
) -> Array[Dictionary]:
	if banner == null:
		banner = catalog.banner
	var results: Array[Dictionary] = []
	@warning_ignore("integer_division")
	if count <= 0 or banner.cost <= 0 or count > save.crystals / banner.cost:
		return results
	save.crystals -= banner.cost * count
	save.total_pulls += count
	var time := int(Time.get_unix_time_from_system())
	var offset := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var key := String(banner.id)
	var focus := focus_of(banner, save)
	for i in count:
		var pity: int = save.pity.get(key, 0) + 1
		var rarity := banner.pity_rarity if pity >= banner.pity else roll_rarity(banner, rng)
		save.pity[key] = 0 if rarity == banner.pity_rarity else pity
		var choices := _choices_for(banner, rarity)
		var troop: TroopData = _pick_troop(choices, focus, banner.focus_weight, rng)
		var result := Upgrades.add_troop(save, troop.id, catalog.balance)
		save.add_history(banner.id, troop.id, result, time, offset)
		results.append({"troop": troop, "result": result})
	return results


## The family rated up on `banner`: its featured family, else the player's focus pick.
static func focus_of(banner: BannerData, save: PlayerSave) -> StringName:
	return banner.featured_family if banner.featured_family else save.focus_family


## Unconditional chance for each troop on the very next pull, from 0 to 1.
static func next_pull_rates(banner: BannerData, focus_family: StringName, pity: int) -> Dictionary:
	var rates := {}
	for troop in banner.pool:
		rates[troop.id] = 0.0
	var rarity_weights := {banner.pity_rarity: 1.0} if pity + 1 >= banner.pity else banner.rates
	var total := _rarity_total(rarity_weights)
	if total == 0.0 and not rarity_weights.is_empty():
		# Match the roll's last-rarity fallback when all weights are zero.
		rarity_weights = {rarity_weights.keys()[-1]: 1.0}
		total = 1.0
	for rarity: StringName in rarity_weights:
		var choices := _choices_for(banner, rarity)
		var tier_rate: float = rarity_weights[rarity] / total
		var troop_total := _troop_total(choices, focus_family, banner.focus_weight)
		for troop in choices:
			var weight := _troop_weight(troop, focus_family, banner.focus_weight)
			rates[troop.id] += tier_rate * weight / troop_total
	return rates


static func _choices_for(banner: BannerData, rarity: StringName) -> Array[TroopData]:
	var choices := banner.pool.filter(func(t: TroopData) -> bool: return t.rarity == rarity)
	return banner.pool if choices.is_empty() else choices


static func _troop_weight(troop: TroopData, focus_family: StringName, focus_weight: float) -> float:
	return maxf(1.0, focus_weight) if focus_family and troop.family == focus_family else 1.0


static func _troop_total(
	choices: Array[TroopData], focus_family: StringName, focus_weight: float
) -> float:
	var total := 0.0
	for troop in choices:
		total += _troop_weight(troop, focus_family, focus_weight)
	return total


static func _pick_troop(
	choices: Array[TroopData],
	focus_family: StringName,
	focus_weight: float,
	rng: RandomNumberGenerator
) -> TroopData:
	if focus_family == &"" or focus_weight <= 1.0:
		return choices[rng.randi_range(0, choices.size() - 1)]
	var roll := rng.randf() * _troop_total(choices, focus_family, focus_weight)
	for troop in choices:
		roll -= _troop_weight(troop, focus_family, focus_weight)
		if roll < 0.0:
			return troop
	return choices[-1]


static func _rarity_total(weights: Dictionary) -> float:
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	return total


static func roll_rarity(banner: BannerData, rng: RandomNumberGenerator) -> StringName:
	var roll := rng.randf() * _rarity_total(banner.rates)
	for rarity: StringName in banner.rates:
		roll -= banner.rates[rarity]
		if roll < 0.0:
			return rarity
	return banner.rates.keys()[-1]
