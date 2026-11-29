class_name StageReward
extends RefCounted
## What one battle gave the player. StageFlow.resolve fills it in and applies it to the save.

## Currencies that go straight into the save, in top-bar order. Each has a GameIcon kind of the
## same name and a PlayerSave field.
const CURRENCIES: Array[StringName] = [&"crystals", &"gold", &"xp_potions", &"universal_shards"]

var won := false
var first_clear := false
var gold := 0
var crystals := 0
var xp_potions := 0
var universal_shards := 0
## Boss troop shards.
var troop_shards := 0
var gear: Array[StringName] = []
## The boss troop unlocked on a first clear, or &"".
var boss := &""


## Adds another reward's counts and gear, for repeat-run totals.
func add(other: StageReward) -> void:
	for key in CURRENCIES:
		set(key, get(key) + other.get(key))
	troop_shards += other.troop_shards
	gear.append_array(other.gear)
