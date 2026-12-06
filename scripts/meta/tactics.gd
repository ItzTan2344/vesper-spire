class_name Tactics
extends RefCounted
## Battle tactics: how the player's troops pick the enemy for single-target attacks. The enemy
## always uses Vanguard. The rule itself is in `Targeting`; this is the list and its wording.

const IDS: Array[StringName] = [&"", &"execute", &"raid"]
const NAMES := {&"": "Vanguard", &"execute": "Execute", &"raid": "Raid"}
const SUMMARIES := {
	&"": "Hit the front row first. Tough foes shield the rest.",
	&"execute": "Hit the enemy with the lowest HP percentage. Finish kills, ignore the shield row.",
	&"raid": "Hit the rearmost row first. Pick off the back line while the front still stands.",
}


static func display_name(id: StringName) -> String:
	return NAMES.get(id, NAMES[&""])


static func summary(id: StringName) -> String:
	return SUMMARIES.get(id, SUMMARIES[&""])
