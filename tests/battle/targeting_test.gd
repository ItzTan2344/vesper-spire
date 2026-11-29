extends GdUnitTestSuite

const F := preload("res://tests/battle/troop_factory.gd")

var _units: Array[BattleUnit] = []


## Unit 0 is the actor (side 0). Units 1-4 are enemies in slots Front, Mid A, Mid B, Back.
## Unit 5 is an ally of the actor in the Back slot.
func before_test() -> void:
	_units = [BattleUnit.new(0, 0, 0, F.troop(&"me"))]
	for slot in 4:
		_units.append(BattleUnit.new(slot + 1, 1, slot, F.troop(&"foe")))
	_units.append(BattleUnit.new(5, 0, 3, F.troop(&"ally")))


func _kill(ids: Array[int]) -> void:
	for id in ids:
		_units[id].hp = 0


func _pick_ids(target_type: SkillData.TargetType, battle_seed := 1) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = battle_seed
	var skill := F.skill(&"s", 0, 1.0, target_type)
	skill.target_count = 2
	skill.target_row = 2
	var result: Array[int] = []
	for unit in Targeting.pick(skill, _units[0], _units, rng):
		result.append(unit.id)
	return result


func test_hits_front_when_alive() -> void:
	for battle_seed in 20:
		assert_array(_pick_ids(SkillData.TargetType.ENEMY, battle_seed)).is_equal([1])


func test_front_dead_coin_flips_between_middles() -> void:
	_kill([1])
	var seen := {}
	for battle_seed in 50:
		seen[_pick_ids(SkillData.TargetType.ENEMY, battle_seed)[0]] = true
	assert_array(seen.keys()).contains_exactly_in_any_order([2, 3])


func test_one_middle_left_is_always_hit() -> void:
	_kill([1, 2])
	for battle_seed in 20:
		assert_array(_pick_ids(SkillData.TargetType.ENEMY, battle_seed)).is_equal([3])


func test_both_middles_dead_hits_back() -> void:
	_kill([1, 2, 3])
	assert_array(_pick_ids(SkillData.TargetType.ENEMY)).is_equal([4])


func test_no_living_enemies_gives_no_target() -> void:
	_kill([1, 2, 3, 4])
	assert_array(_pick_ids(SkillData.TargetType.ENEMY)).is_empty()


func test_empty_front_slot_is_skipped_in_battle() -> void:
	var defenders := F.team([null, F.troop(&"mid_a", 1), null, F.troop(&"back", 1)])
	var events := BattleSim.new(F.team([F.troop(&"me", 200)]), defenders, 1).run()
	for event in events:
		if event.type == BattleEvent.Type.SKILL_USED and event.actor == 0:
			assert_array(event.targets).is_equal([1])
			break


func test_all_enemies_and_all_allies() -> void:
	_kill([2])
	assert_array(_pick_ids(SkillData.TargetType.ALL_ENEMIES)).is_equal([1, 3, 4])
	assert_array(_pick_ids(SkillData.TargetType.ALL_ALLIES)).is_equal([0, 5])


func test_random_enemies_are_distinct() -> void:
	for battle_seed in 20:
		var ids := _pick_ids(SkillData.TargetType.RANDOM_ENEMIES, battle_seed)
		assert_int(ids.size()).is_equal(2)
		assert_int(ids[0]).is_not_equal(ids[1])
	_kill([1, 2, 3])
	assert_array(_pick_ids(SkillData.TargetType.RANDOM_ENEMIES)).is_equal([4])


func test_lowest_hp_uses_percentage() -> void:
	_units[3].hp = 400
	_units[0].hp = 900
	_units[5].hp = 300
	assert_array(_pick_ids(SkillData.TargetType.LOWEST_HP_ENEMY)).is_equal([3])
	assert_array(_pick_ids(SkillData.TargetType.LOWEST_HP_ALLY)).is_equal([5])


func test_row_targets_and_falls_back_when_empty() -> void:
	assert_array(_pick_ids(SkillData.TargetType.ROW)).is_equal([4])
	_kill([4])
	assert_array(_pick_ids(SkillData.TargetType.ROW)).is_equal([1])


func test_self() -> void:
	assert_array(_pick_ids(SkillData.TargetType.SELF)).is_equal([0])
