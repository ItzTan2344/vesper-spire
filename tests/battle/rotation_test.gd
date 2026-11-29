extends GdUnitTestSuite

const F := preload("res://tests/battle/troop_factory.gd")


func test_skill_1_then_skill_2_then_basic_with_cooldowns() -> void:
	var hero := F.troop(&"hero", 200, 1, 99999)
	hero.skill_1 = F.skill(&"s1", 3)
	hero.skill_2 = F.skill(&"s2", 2)
	var events := BattleSim.new(F.team([hero]), F.team([F.troop(&"dummy", 100, 1, 99999)]), 1).run()

	var used: Array[StringName] = []
	for event in events:
		if event.type == BattleEvent.Type.SKILL_USED and event.actor == 0:
			used.append(event.skill_id)
	# Both skills start ready. Cooldown N = usable every N turns.
	assert_array(used.slice(0, 7)).is_equal([&"s1", &"s2", &"basic", &"s1", &"s2", &"basic", &"s1"])


func test_cooldown_1_skill_is_used_every_turn() -> void:
	var hero := F.troop(&"hero", 200, 1, 99999)
	hero.skill_1 = F.skill(&"s1", 1)
	var events := BattleSim.new(F.team([hero]), F.team([F.troop(&"dummy", 100, 1, 99999)]), 1).run()
	for event in events:
		if event.type == BattleEvent.Type.SKILL_USED and event.actor == 0:
			assert_str(event.skill_id).is_equal(&"s1")


func test_missing_basic_does_not_freeze_skill_cooldown() -> void:
	var hero := F.troop(&"hero", 200, 1, 99999)
	hero.skill_1 = F.skill(&"s1", 2)
	hero.basic = null
	var events := BattleSim.new(F.team([hero]), F.team([F.troop(&"dummy", 100, 1, 99999)]), 1).run()
	var rounds: Array[int] = []
	for event in F.of_type(events, BattleEvent.Type.SKILL_USED):
		if event.actor == 0:
			rounds.append(event.round_num)
	assert_array(rounds.slice(0, 3)).is_equal([1, 3, 5])


func test_skill_used_flags_the_basic_attack() -> void:
	var hero := F.troop(&"hero", 200, 1, 99999)
	hero.skill_1 = F.skill(&"s1", 2)
	var events := BattleSim.new(F.team([hero]), F.team([F.troop(&"dummy", 100, 1, 99999)]), 1).run()
	for event in F.of_type(events, BattleEvent.Type.SKILL_USED):
		assert_bool(event.basic).is_equal(event.skill_id == &"basic")
