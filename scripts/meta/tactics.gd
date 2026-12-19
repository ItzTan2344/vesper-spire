class_name Tactics
extends RefCounted
## Battle tactics: how the player's troops pick the enemy for single-target attacks. The enemy
## always uses Vanguard. The rule itself is in `Targeting`; this is the list and its wording.

const IDS: Array[StringName] = [&"", &"execute", &"raid"]
const NAMES := {&"": "Vanguard", &"execute": "Execute", &"raid": "Raid"}
const SUMMARIES := {
	&"": "Hit the front row first. Tough foes shield the rest.",
	&"execute": "Hit the enemy with the lowest HP percentage.",
	&"raid": "Hit the rearmost row first. Pick off the back line while the front still stands.",
}


static func display_name(id: StringName) -> String:
	return NAMES.get(id, NAMES[&""])


static func summary(id: StringName, balance: BalanceData) -> String:
	var text: String = SUMMARIES.get(id, SUMMARIES[&""])
	if id == &"execute" and balance.tactic_execute_mult < 1.0:
		var penalty := roundi(100 * (1.0 - balance.tactic_execute_mult))
		text += " Single-target attacks deal %d%% less damage." % penalty
	return text
