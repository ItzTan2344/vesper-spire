extends RefCounted
## Shared setup for meta tests.


## A new-player save, built the same way as GameState.new_game().
static func new_save(catalog: Catalog) -> PlayerSave:
	return PlayerSave.fresh(catalog)


static func rng(battle_seed := 1) -> RandomNumberGenerator:
	var result := RandomNumberGenerator.new()
	result.seed = battle_seed
	return result
