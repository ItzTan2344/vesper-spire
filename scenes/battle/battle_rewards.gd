class_name BattleRewards
extends RefCounted
## Fills the battle results' Rewards card with chips for what a stage gave.


static func fill(row: HBoxContainer, extras: VBoxContainer, gained: StageReward) -> void:
	for key in StageReward.CURRENCIES:
		if gained.get(key):
			row.add_child(Screen.chip_panel(key, "+%d" % gained[key], 18))
	if not extras:
		return
	if gained.first_clear:
		extras.add_child(Screen.chip_panel(&"star", "First clear!", 16, Palette.GOLD))
	if gained.boss:
		extras.add_child(
			Screen.chip_panel(
				&"skull",
				"New troop: %s!" % GameState.catalog.troops[gained.boss].display_name,
				16,
				Palette.GOLD
			)
		)
	if gained.troop_shards:
		extras.add_child(Screen.chip_panel(&"star", "+%d boss shards" % gained.troop_shards, 16))
	for gear_id: StringName in gained.gear:
		var piece: GearData = GameState.catalog.gear[gear_id]
		var chip := Screen.chip_panel(
			Screen.SLOT_ICONS.get(piece.slot, &"def"), "Gear: %s" % piece.display_name, 16
		)
		chip.tooltip_text = (
			"T%d %s · %s" % [piece.tier, String(piece.slot).capitalize(), Screen.gear_stats(piece)]
		)
		extras.add_child(chip)
