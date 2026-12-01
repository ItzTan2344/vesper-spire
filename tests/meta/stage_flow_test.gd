extends GdUnitTestSuite

const H := preload("res://tests/meta/meta_helpers.gd")
const F := preload("res://tests/battle/troop_factory.gd")

var catalog: Catalog
var save: PlayerSave


func before_test() -> void:
	catalog = Catalog.load_default()
	save = H.new_save(catalog)


func _stage(n: int) -> StageData:
	return catalog.stages[n - 1]


func test_stages_unlock_in_order() -> void:
	assert_bool(StageFlow.is_unlocked(save, catalog.stages, 0)).is_true()
	assert_bool(StageFlow.is_unlocked(save, catalog.stages, 1)).is_false()
	StageFlow.resolve(save, _stage(1), true, catalog, H.rng())
	assert_bool(StageFlow.is_unlocked(save, catalog.stages, 1)).is_true()


func test_stage_after_last_is_not_unlocked() -> void:
	save.cleared[catalog.stages[-1].id] = true
	assert_bool(StageFlow.is_unlocked(save, catalog.stages, catalog.stages.size())).is_false()


func test_next_chapter_opens_after_the_last_stage_of_the_one_before() -> void:
	var first_of_2 := catalog.chapters[0].stages.size()
	assert_object(catalog.stages[first_of_2]).is_same(catalog.chapters[1].stages[0])
	assert_bool(StageFlow.is_unlocked(save, catalog.stages, first_of_2)).is_false()
	save.cleared[catalog.chapters[0].stages[-1].id] = true
	assert_bool(StageFlow.is_unlocked(save, catalog.stages, first_of_2)).is_true()


func test_first_clear_gives_bonus_crystals_and_gear_once() -> void:
	var stage := _stage(1)
	var crystals := save.crystals
	var first := StageFlow.resolve(save, stage, true, catalog, H.rng())
	assert_bool(first.first_clear).is_true()
	assert_int(save.crystals).is_equal(crystals + stage.crystals + stage.first_clear_crystals)
	assert_array(first.gear).is_equal([&"weapon_t1"])
	var second := StageFlow.resolve(save, stage, true, catalog, H.rng())
	assert_bool(second.first_clear).is_false()
	assert_int(second.crystals).is_equal(stage.crystals)


func test_repeat_gear_drops_about_a_quarter_of_the_time() -> void:
	var stage := _stage(1)
	StageFlow.resolve(save, stage, true, catalog, H.rng())
	var rng := H.rng(9)
	var drops := 0
	for i in 1000:
		drops += StageFlow.resolve(save, stage, true, catalog, rng).gear.size()
	assert_int(drops).is_between(200, 300)


func test_a_loss_gives_nothing() -> void:
	var gold := save.gold
	var gained := StageFlow.resolve(save, _stage(1), false, catalog, H.rng())
	assert_int(save.gold).is_equal(gold)
	assert_bool(gained.won).is_false()
	assert_bool(save.cleared.is_empty()).is_true()


func test_boss_rewards_grant_troop_shards_and_report_crystal_conversion() -> void:
	var stage := _stage(4)
	var gained := StageFlow.resolve(save, stage, true, catalog, H.rng())
	assert_str(gained.boss).is_equal(&"pale_saint")
	assert_bool(save.troops.has(&"pale_saint")).is_true()
	assert_int(save.troops[&"pale_saint"].boss_shards).is_equal(stage.troop_shards)
	StageFlow.resolve(save, stage, true, catalog, H.rng())
	assert_int(save.troops[&"pale_saint"].dupes).is_equal(0)
	assert_int(save.troops[&"pale_saint"].boss_shards).is_equal(stage.troop_shards * 2)
	var balance := catalog.balance
	var boss: PlayerSave.OwnedTroop = save.troops[stage.boss_troop.id]
	boss.stars = balance.max_stars
	boss.boss_shards = balance.boss_shards_per_dupe - stage.troop_shards
	var crystals := save.crystals
	gained = StageFlow.resolve(save, stage, true, catalog, H.rng())
	assert_int(gained.crystals).is_equal(stage.crystals + balance.spare_dupe_crystals)
	assert_int(save.crystals - crystals).is_equal(gained.crystals)


func test_player_team_applies_level_gear_and_skills() -> void:
	var owned: PlayerSave.OwnedTroop = save.troops[&"cinder_ghoul"]
	owned.level = 11
	owned.skill_levels[0] = 3
	Upgrades.equip(save, &"cinder_ghoul", save.add_gear(&"weapon_t1"), catalog)
	var team := StageFlow.player_team(save, catalog)
	var base: TroopData = catalog.troops[&"cinder_ghoul"]
	var built := team[0]
	# Lv11 = ×1.5, then +20 ATK from the weapon.
	assert_int(built.base_stats.atk).is_equal(roundi(base.base_stats.atk * 1.5) + 20)
	assert_float(built.skill_1.effects[0].multiplier).is_equal_approx(
		base.skill_1.effects[0].multiplier * 1.2, 0.0001
	)
	# Skill levels never touch status values, and the source data is left alone.
	assert_float(built.skill_1.effects[1].multiplier).is_equal(base.skill_1.effects[1].multiplier)
	assert_float(base.skill_1.effects[0].multiplier).is_equal(2.0)
	assert_object(team[2]).is_null()


func test_starters_win_stage_1_simulated() -> void:
	var wins := 0
	for battle_seed in 20:
		if StageFlow.simulate(save, _stage(1), catalog, battle_seed):
			wins += 1
	assert_int(wins).is_greater_equal(16)


func test_win_chance_is_high_for_the_starters_on_stage_1() -> void:
	assert_float(StageFlow.win_chance(save, _stage(1), catalog)).is_greater_equal(0.8)


func test_win_chance_is_zero_for_the_starters_on_the_last_stage() -> void:
	assert_float(StageFlow.win_chance(save, catalog.stages.back(), catalog)).is_equal(0.0)


func test_win_chance_is_zero_without_a_team() -> void:
	for slot in PlayerSave.TEAM_SIZE:
		save.team[slot] = &""
	assert_float(StageFlow.win_chance(save, _stage(1), catalog)).is_equal(0.0)


func test_win_chance_is_the_same_every_time_it_is_asked() -> void:
	var first := StageFlow.win_chance(save, _stage(3), catalog)
	assert_float(StageFlow.win_chance(save, _stage(3), catalog)).is_equal(first)


func test_win_chance_counts_whole_fights() -> void:
	var chance := StageFlow.win_chance(save, _stage(2), catalog, 8)
	assert_float(chance * 8.0).is_equal_approx(roundf(chance * 8.0), 0.0001)


func test_win_chance_bands() -> void:
	assert_str(StageFlow.win_band(1.0)).is_equal("likely")
	assert_str(StageFlow.win_band(StageFlow.LIKELY_FROM)).is_equal("likely")
	assert_str(StageFlow.win_band(StageFlow.LIKELY_FROM - 0.01)).is_equal("even")
	assert_str(StageFlow.win_band(StageFlow.EVEN_FROM)).is_equal("even")
	assert_str(StageFlow.win_band(StageFlow.EVEN_FROM - 0.01)).is_equal("unlikely")
	assert_str(StageFlow.win_band(0.0)).is_equal("unlikely")


func test_ranked_troops_puts_rarity_then_level_first() -> void:
	var catalog := Catalog.load_default()
	var save := H.new_save(catalog)
	var ranked := StageFlow.ranked_troops(save, catalog)
	for i in ranked.size() - 1:
		var a := TroopData.RARITIES.find(catalog.troops[ranked[i]].rarity)
		var b := TroopData.RARITIES.find(catalog.troops[ranked[i + 1]].rarity)
		assert_bool(a >= b).is_true()


func test_place_team_fields_highest_hp_in_front() -> void:
	var catalog := Catalog.load_default()
	var save := H.new_save(catalog)
	var placed := StageFlow.place_team(save, StageFlow.ranked_troops(save, catalog), catalog)
	assert_int(placed.size()).is_equal(mini(save.troops.size(), PlayerSave.TEAM_SIZE))
	for slot in placed.size():
		assert_str(save.team[slot]).is_equal(placed[slot])
	for i in placed.size() - 1:
		var hp_a: int = catalog.troops[placed[i]].base_stats.hp
		var hp_b: int = catalog.troops[placed[i + 1]].base_stats.hp
		assert_bool(hp_a >= hp_b).is_true()


func test_reward_totals_add_up() -> void:
	var catalog := Catalog.load_default()
	var save := H.new_save(catalog)
	var totals := StageReward.new()
	totals.add(StageFlow.resolve(save, _stage(1), true, catalog, H.rng()))
	totals.add(StageFlow.resolve(save, _stage(1), true, catalog, H.rng()))
	assert_int(totals.gold).is_equal(_stage(1).gold * 2)
	for key in StageReward.CURRENCIES:
		assert_bool(key in GameIcon.KINDS).is_true()


func test_matchup_sorts_the_team_by_element() -> void:
	var fire := F.troop(&"fire_one", 100, 100, 1000, &"fire")
	var water := F.troop(&"water_one", 100, 100, 1000, &"water")
	var light := F.troop(&"light_one", 100, 100, 1000, &"light")
	var team: Array[TroopData] = [fire, null, water, light]
	var enemy := F.troop(&"foe", 100, 100, 1000, &"nature")
	var result := StageFlow.matchup(team, enemy, catalog.balance)
	assert_array(result.strong).is_equal([fire])
	assert_array(result.weak).is_equal([water])
	assert_array(result.threatened).is_equal([water])
	var dark := F.troop(&"dark_foe", 100, 100, 1000, &"dark")
	var versus_dark := StageFlow.matchup(team, dark, catalog.balance)
	assert_array(versus_dark.strong).is_equal([light])
	assert_array(versus_dark.threatened).is_equal([light])
