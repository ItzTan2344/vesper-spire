class_name BattleEvent
extends RefCounted
## One entry in a BattleSim event log. Fields a type doesn't use keep their defaults.

enum Type {
	ROUND_START,
	TURN_START,
	TURN_SKIPPED,  ## actor is stunned.
	SKILL_USED,  ## basic = true for the basic attack, false for skill_1 / skill_2.
	PASSIVE_TRIGGERED,  ## actor's passive skill_id fired. target = the trigger's source, if any.
	DAMAGE,  ## amount = HP removed. status = BURN for burn ticks, else -1.
	HEAL,
	DODGE,
	STATUS_APPLIED,  ## amount = duration.
	STATUS_RESISTED,
	STATUS_EXPIRED,
	DOMAIN_DEPLOYED,  ## actor = caster, skill_id = domain.id, amount = duration, status = 1 if clash.
	DOMAIN_EXPIRED,  ## skill_id = domain.id.
	DEATH,  ## target fell. actor = its master, if it is a beast that left because the master fell.
	BATTLE_END,
	ORDER_GIVEN,  ## The player's order skill_id. target = the chosen enemy, if any.
	BEAST_SUMMONED,  ## actor = master, target = the new beast's unit id.
}

var type: Type
var round_num: int
var actor := -1
var target := -1
var targets: Array[int] = []
var skill_id := &""
var basic := false
var amount := 0
var crit := false
var element_mult := 1.0
var status := -1
var winner := -1


func _init(p_type: Type, p_round_num: int) -> void:
	type = p_type
	round_num = p_round_num


func _to_string() -> String:
	return (
		"%s r%d actor=%d target=%d targets=%s skill=%s amount=%d crit=%s elem=%.2f status=%d winner=%d"
		% [
			Type.keys()[type],
			round_num,
			actor,
			target,
			targets,
			skill_id,
			amount,
			crit,
			element_mult,
			status,
			winner,
		]
	)
