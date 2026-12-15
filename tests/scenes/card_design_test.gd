extends GdUnitTestSuite


func test_framed_cards_fit_collection_and_battle() -> void:
	var cards: Array[TroopCard] = []
	for troop: TroopData in GameState.catalog.troops.values():
		var card: TroopCard = auto_free(TroopCard.new())
		add_child(card)
		card.setup_troop(troop, troop.base_stats, 100, 7, 7)
		card.set_dupes(12, 15)
		cards.append(card)
	await get_tree().process_frame
	for card in cards:
		assert_vector(card.size).is_equal(TroopCard.SIZE)
		card.setup(BattleUnit.new(0, 0, 0, card.troop))
	await get_tree().process_frame
	for card in cards:
		assert_vector(card.size).is_equal(TroopCard.SIZE)


func test_legendary_hover_foil_respects_reduce_effects() -> void:
	var original := GameState.save.reduce_effects
	var troop: TroopData = GameState.catalog.troops[&"ihara"]
	for reduced: bool in [false, true]:
		GameState.save.reduce_effects = reduced
		var card: TroopCard = auto_free(TroopCard.new())
		add_child(card)
		card.setup_troop(troop, troop.base_stats, 1, 0, 7)
		card.clickable = true
		card.mouse_entered.emit()
		var tween: Tween = card.get("_foil_tween")
		assert_bool(tween != null).is_equal(not reduced)
		if tween:
			tween.custom_step(0.35)
			var mat: ShaderMaterial = card.get("_art").material
			assert_float(mat.get_shader_parameter("sweep")).is_greater(0.0)
	GameState.save.reduce_effects = original
