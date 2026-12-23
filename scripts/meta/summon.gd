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
	var time := Clock.now()
	var offset := Clock.utc_offset()
	var key := String(banner.id)
	var focus := focus_of(banner, save)
	for i in count:
		var pity: int = save.pity.get(key, 0) + 1
		var rarity := banner.pity_rarity if pity >= banner.pity else roll_rarity(banner, rng)
		save.pity[key] = 0 if rarity == banner.pity_rarity else pity
		var choices := _choices_for(banner, rarity, save.featured_due.get(key, false))
		var troop: TroopData = _pick_troop(
			choices, focus, _focus_weight(banner, choices, focus), rng
		)
		if banner.featured_family and rarity == banner.pity_rarity:
			save.featured_due[key] = troop.family != banner.featured_family
		var result := Upgrades.add_troop(save, troop.id, catalog.balance)
		save.add_history(banner.id, troop.id, result, time, offset)
		results.append({"troop": troop, "result": result})
	return results


## The family rated up on `banner`: its featured family, else the player's focus pick if the
## banner offers that family.
static func focus_of(banner: BannerData, save: PlayerSave) -> StringName:
	if banner.featured_family:
		return banner.featured_family
	return save.focus_family if has_family(banner, save.focus_family) else &""


static func has_family(banner: BannerData, family: StringName) -> bool:
	return banner.pool.any(func(t: TroopData) -> bool: return t.family == family)


## Unconditional chance for each troop on the very next pull, from 0 to 1. `featured_due`: the
## next pity-rarity pull must be featured.
static func next_pull_rates(
	banner: BannerData, focus_family: StringName, pity: int, featured_due := false
) -> Dictionary:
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
		var choices := _choices_for(banner, rarity, featured_due)
		var tier_rate: float = rarity_weights[rarity] / total
		var focus_weight := _focus_weight(banner, choices, focus_family)
		var troop_total := _troop_total(choices, focus_family, focus_weight)
		for troop in choices:
			var weight := _troop_weight(troop, focus_family, focus_weight)
			rates[troop.id] += tier_rate * weight / troop_total
	return rates


static func _choices_for(
	banner: BannerData, rarity: StringName, featured_due: bool
) -> Array[TroopData]:
	var choices := banner.pool.filter(func(t: TroopData) -> bool: return t.rarity == rarity)
	if featured_due and rarity == banner.pity_rarity:
		var featured := choices.filter(
			func(t: TroopData) -> bool: return t.family == banner.featured_family
		)
		if not featured.is_empty():
			return featured
	return banner.pool if choices.is_empty() else choices


## Pull weight of one focus-family troop among `choices`, where every other troop weighs 1.
static func _focus_weight(
	banner: BannerData, choices: Array[TroopData], focus_family: StringName
) -> float:
	if not banner.featured_family:
		return maxf(1.0, banner.focus_weight)
	var featured := 0
	for troop in choices:
		if troop.family == focus_family:
			featured += 1
	var others := choices.size() - featured
	if featured == 0 or others == 0:
		return 1.0
	return banner.featured_share * others / ((1.0 - banner.featured_share) * featured)


static func _troop_weight(troop: TroopData, focus_family: StringName, focus_weight: float) -> float:
	return focus_weight if focus_family and troop.family == focus_family else 1.0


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
	if focus_family == &"" or focus_weight == 1.0:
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
