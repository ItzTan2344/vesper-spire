extends GdUnitTestSuite
## M6 "done when" (Updates/000-original-plan.md): start → summon → build team → clear stages
## → upgrade → beat boss → get boss troop → save, quit and reload. Played headless through
## the same meta functions the screens call.

const H := preload("res://tests/meta/meta_helpers.gd")

var catalog: Catalog
var save: PlayerSave
var rng: RandomNumberGenerator


func test_full_loop() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)
	rng = H.rng(42)

	# Summon with the starting Crystals, then field the 4 highest-rarity troops.
	assert_int(Summon.pull(save, catalog, 10, rng).size()).is_equal(10)
	_build_best_team()

	# Clear stages 1–4, grinding and upgrading whenever a stage is lost.
	for index in 4:
		var stage := catalog.stages[index]
		assert_bool(StageFlow.is_unlocked(save, catalog.stages, index)).is_true()
		var tries := 0
		while not save.cleared.has(stage.id):
			tries += 1
			assert_int(tries).override_failure_message("stuck on %s" % stage.id).is_less(200)
			if tries >= 200:
				return
			var won := StageFlow.simulate(save, stage, catalog, rng.randi())
			StageFlow.resolve(save, stage, won, catalog, rng)
			if not won and index > 0:
				var farm := catalog.stages[index - 1]
				var farm_won := StageFlow.simulate(save, farm, catalog, rng.randi())
				StageFlow.resolve(save, farm, farm_won, catalog, rng)
			_upgrade_team()

	# The boss stage gave its troop.
	assert_bool(save.troops.has(&"pale_saint")).is_true()

	# Save, "quit" and reload.
	var text := JSON.stringify(save.to_dict())
	var reloaded := PlayerSave.from_dict(JSON.parse_string(text))
	assert_dict(reloaded.to_dict()).is_equal(save.to_dict())
	assert_bool(reloaded.troops.has(&"pale_saint")).is_true()
	assert_bool(StageFlow.is_unlocked(reloaded, catalog.stages, 4)).is_true()


func _build_best_team() -> void:
	StageFlow.place_team(save, StageFlow.ranked_troops(save, catalog), catalog)


## Spends what's available on the team: star-ups, levels, skills and all owned gear.
func _upgrade_team() -> void:
	var balance := catalog.balance
	for id in save.team:
		if not id:
			continue
		while Upgrades.star_up(save, id, balance):
			pass
		while Upgrades.level_up(save, id, balance):
			pass
		Upgrades.skill_up(save, id, 0, catalog)
	for uid: int in save.gear:
		if not save.gear_owner(uid):
			for id in save.team:
				if id and not save.troops[id].gear.has(catalog.gear[save.gear[uid]].slot):
					Upgrades.equip(save, id, uid, catalog)
					break
