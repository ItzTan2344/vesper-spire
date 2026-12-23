extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)


func test_spire_opens_after_the_unlock_stage() -> void:
	assert_bool(Spire.is_unlocked(save, catalog)).is_false()
	save.cleared[catalog.spire.unlock_stage.id] = true
	assert_bool(Spire.is_unlocked(save, catalog)).is_true()


func test_a_floor_is_always_the_same_fight() -> void:
	var a := Spire.stage_for(7, catalog)
	var b := Spire.stage_for(7, catalog)
	(
		assert_array(a.enemies.map(func(t: TroopData) -> StringName: return t.id))
		. is_equal(b.enemies.map(func(t: TroopData) -> StringName: return t.id))
	)
	assert_int(a.level).is_equal(b.level)


func test_floors_climb_and_every_fifth_is_a_boss() -> void:
	var data := catalog.spire
	assert_int(Spire.floor_level(2, data)).is_greater(Spire.floor_level(1, data))
	var boss := Spire.stage_for(data.boss_every, catalog)
	assert_bool(boss.is_boss).is_true()
	(
		assert_int(
			boss.enemies.filter(func(t: TroopData) -> bool: return t.rarity == &"legendary").size()
		)
		. is_equal(data.boss_legends)
	)
	(
		assert_int(boss.affixes.filter(func(a: AffixData) -> bool: return a != null).size())
		. is_equal(data.boss_elites)
	)
	assert_bool(Spire.stage_for(1, catalog).is_boss).is_false()


func test_every_floor_is_a_full_team_and_simulates() -> void:
	for floor_number in range(1, 41):
		var stage := Spire.stage_for(floor_number, catalog)
		assert_int(stage.enemies.size()).is_equal(PlayerSave.TEAM_SIZE)
		assert_int(stage.affixes.size()).is_equal(PlayerSave.TEAM_SIZE)
		(
			assert_int(stage.enemies.filter(func(t: TroopData) -> bool: return t != null).size())
			. is_equal(4)
		)
	StageFlow.simulate(save, Spire.stage_for(3, catalog), catalog, 1)
	StageFlow.simulate(save, Spire.stage_for(5, catalog), catalog, 1)


func test_winning_a_new_floor_advances_and_pays_once() -> void:
	var stage := Spire.stage_for(1, catalog)
	var crystals := save.crystals
	var first := Spire.resolve(save, stage, true, catalog)
	assert_int(save.spire_best).is_equal(1)
	assert_bool(first.first_clear).is_true()
	assert_int(save.crystals).is_equal(crystals + catalog.spire.first_clear_crystals)
	assert_int(first.gold).is_equal(stage.gold)
	var repeat := Spire.resolve(save, stage, true, catalog)
	assert_bool(repeat.first_clear).is_false()
	assert_int(repeat.crystals).is_equal(0)
	assert_int(save.spire_best).is_equal(1)


func test_losing_changes_nothing_but_the_record() -> void:
	var gold := save.gold
	Spire.resolve(save, Spire.stage_for(1, catalog), false, catalog)
	assert_int(save.spire_best).is_equal(0)
	assert_int(save.gold).is_equal(gold)
	assert_int(save.battles_lost).is_equal(1)


func test_best_floor_survives_the_save_round_trip() -> void:
	save.spire_best = 12
	var loaded := PlayerSave.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	assert_int(loaded.spire_best).is_equal(12)
	var data := save.to_dict()
	data.erase("spire_best")
	assert_int(PlayerSave.from_dict(data).spire_best).is_equal(0)


## Summoners only appear in Duels and Drafts (Update 073).
func test_no_floor_or_trial_fields_a_summoner() -> void:
	for floor_number in range(1, 121):
		for enemy: TroopData in Spire.stage_for(floor_number, catalog).enemies:
			assert_bool(enemy.summons_beasts()).is_false()
	for week in catalog.troops.size():
		assert_bool(Trial.boss(catalog, week).summons_beasts()).is_false()
