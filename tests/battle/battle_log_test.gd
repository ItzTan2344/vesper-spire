extends GdUnitTestSuite

const F := preload("res://tests/battle/troop_factory.gd")


func _sim() -> BattleSim:
	var ally := F.troop(&"ally", 200, 5000)
	ally.display_name = "Ash"
	ally.basic.display_name = "Slash"
	var foe := F.troop(&"foe")
	foe.display_name = "Gloom"
	var sim := BattleSim.new(F.team([ally]), F.team([foe]), 1)
	sim.run()
	return sim


func _event(type: BattleEvent.Type, actor := 0, target := 1, amount := 0) -> BattleEvent:
	var event := BattleEvent.new(type, 2)
	event.actor = actor
	event.target = target
	event.amount = amount
	return event


func test_names_mark_the_enemy_side() -> void:
	var sim := _sim()
	var used := _event(BattleEvent.Type.SKILL_USED)
	used.basic = true
	assert_str(BattleLog.line(sim, used)).is_equal("Ash uses Slash.")
	assert_str(BattleLog.line(sim, _event(BattleEvent.Type.DEATH))).is_equal("Foe Gloom falls!")


func test_damage_tags_crit_and_element() -> void:
	var sim := _sim()
	var hit := _event(BattleEvent.Type.DAMAGE, 0, 1, 120)
	hit.crit = true
	hit.element_mult = 1.5
	assert_str(BattleLog.line(sim, hit)).is_equal("Foe Gloom takes 120. Critical! Strong.")
	var burn := _event(BattleEvent.Type.DAMAGE, 0, 1, 30)
	burn.status = EffectData.Status.BURN
	assert_str(BattleLog.line(sim, burn)).is_equal("Foe Gloom burns for 30.")


func test_rounds_heals_and_skipped_events() -> void:
	var sim := _sim()
	assert_str(BattleLog.line(sim, _event(BattleEvent.Type.ROUND_START))).is_equal("— Round 2 —")
	assert_str(BattleLog.line(sim, _event(BattleEvent.Type.HEAL, 0, 0, 40))).is_equal(
		"Ash heals 40."
	)
	assert_str(BattleLog.line(sim, _event(BattleEvent.Type.TURN_START))).is_empty()


func test_every_event_of_a_real_battle_reads() -> void:
	var sim := _sim()
	var lines := sim.events.map(func(e: BattleEvent) -> String: return BattleLog.line(sim, e))
	assert_array(lines).contains(["— Round 1 —", "Victory."])
	for text: String in lines:
		assert_bool(text.contains("<null>")).is_false()


func test_lines_are_marked_by_side_and_tinted_by_outcome() -> void:
	var sim := _sim()
	var used := _event(BattleEvent.Type.SKILL_USED)
	used.basic = true
	# A cast is about its caster (ours); a death is about its target (theirs).
	assert_int(BattleLog.subject(used)).is_equal(0)
	assert_object(CombatLogPanel.side_color(sim, used)).is_equal(CombatLogPanel.ALLY)
	var death := _event(BattleEvent.Type.DEATH)
	assert_object(CombatLogPanel.side_color(sim, death)).is_equal(CombatLogPanel.FOE)
	assert_object(CombatLogPanel.text_color(death)).is_equal(Palette.BAD)
	var round_start := _event(BattleEvent.Type.ROUND_START)
	assert_int(BattleLog.subject(round_start)).is_equal(-1)
	assert_float(CombatLogPanel.side_color(sim, round_start).a).is_equal(0.0)
	var hit := _event(BattleEvent.Type.DAMAGE, 1, 0, 50)
	var plain := CombatLogPanel.text_color(hit)
	hit.crit = true
	assert_object(CombatLogPanel.text_color(hit)).is_equal(Palette.GOLD)
	assert_object(plain).is_not_equal(Palette.GOLD)
	assert_object(CombatLogPanel.text_color(_event(BattleEvent.Type.HEAL))).is_equal(Palette.GOOD)
	# The panel's text stays the plain log lines, so search and copy are unchanged.
	var panel: CombatLogPanel = auto_free(CombatLogPanel.new())
	panel.add(sim, used)
	assert_str(panel.text()).contains("Ash uses Slash.")
