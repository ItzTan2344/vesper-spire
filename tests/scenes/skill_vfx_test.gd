extends GdUnitTestSuite
## Update 035: skill effects take a shape from what the skill targets.

const BATTLE_SCENE := "res://scenes/battle/battle.tscn"


func after_test() -> void:
	Engine.time_scale = 1.0


## Update 035: an active skill's target type picks how its effect travels.
func test_active_skill_delivery_follows_target_type() -> void:
	var effect_script := BattleScreen.AttackEffect
	var skill := SkillData.new()
	var expected := {
		SkillData.TargetType.ENEMY: effect_script.Delivery.STRIKE,
		SkillData.TargetType.ALL_ENEMIES: effect_script.Delivery.STORM,
		SkillData.TargetType.RANDOM_ENEMIES: effect_script.Delivery.BARRAGE,
		SkillData.TargetType.LOWEST_HP_ENEMY: effect_script.Delivery.EXECUTE,
		SkillData.TargetType.ROW: effect_script.Delivery.COLUMN,
	}
	for target_type: int in expected:
		skill.target_type = target_type
		assert_int(effect_script.delivery_for(skill)).is_equal(expected[target_type])
	assert_int(effect_script.delivery_for(null)).is_equal(effect_script.Delivery.STRIKE)

	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	battle.retreat()
	var arena: Control = battle.get_node("%Arena")
	var unit: BattleUnit = battle.sim.units[0]
	var storm: SkillData = unit.troop.skill_1.duplicate()
	storm.target_type = SkillData.TargetType.ALL_ENEMIES
	unit.troop = unit.troop.duplicate()
	unit.troop.skill_1 = storm
	var reduce := GameState.save.reduce_effects
	GameState.save.reduce_effects = false
	var event := BattleEvent.new(BattleEvent.Type.SKILL_USED, 1)
	event.actor = unit.id
	event.skill_id = storm.id
	event.targets.assign([4, 5, 6])
	var before := arena.get_child_count()
	var wait: float = battle.call("_animate_cast", event, false)
	assert_float(wait).is_equal(effect_script.cast_time(effect_script.Delivery.STORM))
	for i in 3:
		var effect: Node = arena.get_child(before + i)
		assert_int(effect.get("delivery")).is_equal(effect_script.Delivery.STORM)
		assert_int(effect.get("target_index")).is_equal(i)
	GameState.save.reduce_effects = reduce


func test_status_aura_follows_card_statuses_and_reduce_effects() -> void:
	var troop: TroopData = Catalog.load_default().troops[&"ihara"]
	var card: TroopCard = auto_free(TroopCard.new())
	add_child(card)
	card.setup_troop(troop, troop.base_stats, 1, 1, 5)
	var aura: StatusAura = card.get("_aura")
	var reduce := GameState.save.reduce_effects
	GameState.save.reduce_effects = false
	card.add_status(EffectData.Status.BURN)
	card.add_status(EffectData.Status.STUN)
	card.add_status(EffectData.Status.BURN)
	assert_array(aura.statuses).contains_exactly_in_any_order(
		[EffectData.Status.BURN, EffectData.Status.STUN]
	)
	assert_bool(aura.is_processing()).is_true()
	card.remove_status(EffectData.Status.BURN)
	assert_array(aura.statuses).contains_exactly([EffectData.Status.STUN])
	card.die()
	assert_array(aura.statuses).is_empty()
	assert_bool(aura.is_processing()).is_false()
	GameState.save.reduce_effects = true
	card.add_status(EffectData.Status.DEF_UP)
	assert_array(aura.statuses).is_empty()
	GameState.save.reduce_effects = reduce


func test_status_seals_fit_the_card_and_the_aura_fades_out() -> void:
	var troop: TroopData = Catalog.load_default().troops[&"ihara"]
	var card: TroopCard = auto_free(TroopCard.new())
	add_child(card)
	card.setup_troop(troop, troop.base_stats, 1, 1, 5)
	var reduce := GameState.save.reduce_effects
	GameState.save.reduce_effects = false
	for status: int in EffectData.Status.values():
		card.add_status(status)
	var row: HBoxContainer = card.get("_statuses")
	assert_int(row.get_child_count()).is_equal(EffectData.Status.size())
	assert_float(row.get_combined_minimum_size().x).is_less_equal(TroopCard.STATUS_ROW)
	var aura: StatusAura = card.get("_aura")
	for status: int in EffectData.Status.values():
		card.remove_status(status)
	assert_int(row.get_child_count()).is_equal(0)
	aura._process(1.0)
	assert_bool(aura.is_processing()).is_false()
	GameState.save.reduce_effects = reduce


func test_legendary_skill_2_plays_the_signature_cut_in() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	battle.retreat()
	var fx_overlay: Control = battle.get_node("FxOverlay")
	var unit: BattleUnit = battle.sim.units[0]
	unit.troop = unit.troop.duplicate()
	unit.troop.rarity = &"legendary"
	assert_bool(SignatureCutIn.is_signature(unit, unit.troop.skill_2)).is_true()
	assert_bool(SignatureCutIn.is_signature(unit, unit.troop.skill_1)).is_false()
	var reduce := GameState.save.reduce_effects
	GameState.save.reduce_effects = false
	var event := BattleEvent.new(BattleEvent.Type.SKILL_USED, 1)
	event.actor = unit.id
	event.skill_id = unit.troop.skill_2.id
	event.targets.assign([4])
	var wait: float = battle.call("_show_skill", event)
	assert_object(fx_overlay.get_child(0)).is_instanceof(SignatureCutIn)
	var base := BattleScreen.AttackEffect.cast_time(
		BattleScreen.AttackEffect.delivery_for(unit.troop.skill_2)
	)
	assert_float(wait).is_equal_approx(base * BattleScreen.SIGNATURE_STRETCH, 0.001)
	unit.troop.rarity = &"epic"
	battle.call("_show_skill", event)
	assert_object(fx_overlay.get_child(0)).is_not_instanceof(SignatureCutIn)
	GameState.save.reduce_effects = reduce


func test_passive_trigger_draws_an_echo_from_its_source() -> void:
	var runner := scene_runner(BATTLE_SCENE)
	var battle: BattleScreen = runner.scene()
	battle.retreat()
	var arena: Control = battle.get_node("%Arena")
	var reduce := GameState.save.reduce_effects
	GameState.save.reduce_effects = false
	var event := BattleEvent.new(BattleEvent.Type.PASSIVE_TRIGGERED, 1)
	event.actor = 0
	event.target = 4
	battle.call("_show_passive_echo", event, SkillData.Trigger.ON_HIT)
	var echo: PassiveEcho = arena.get_child(-1)
	assert_int(echo.trigger).is_equal(SkillData.Trigger.ON_HIT)
	assert_vector(echo.origin).is_equal(battle.call("_slot_center", battle.sim.units[4]))
	assert_vector(echo.destination).is_equal(battle.call("_slot_center", battle.sim.units[0]))
	event.target = -1
	battle.call("_show_passive_echo", event, SkillData.Trigger.BATTLE_START)
	echo = arena.get_child(-1)
	assert_vector(echo.origin).is_equal(echo.destination)
	var before := arena.get_child_count()
	GameState.save.reduce_effects = true
	battle.call("_show_passive_echo", event, SkillData.Trigger.ON_KILL)
	assert_int(arena.get_child_count()).is_equal(before)
	GameState.save.reduce_effects = reduce
