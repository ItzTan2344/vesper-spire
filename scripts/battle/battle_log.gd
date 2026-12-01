class_name BattleLog
extends RefCounted
## Turns BattleSim events into plain combat-log lines for the battle screen.
## Pure: reads the sim, changes nothing.


## One line for `event`, or "" for events the log skips (turn starts, expiries).
static func line(sim: BattleSim, event: BattleEvent) -> String:
	match event.type:
		BattleEvent.Type.ROUND_START:
			return "— Round %d —" % event.round_num
		BattleEvent.Type.TURN_SKIPPED:
			return "%s is stunned and loses the turn." % _name(sim, event.actor)
		BattleEvent.Type.SKILL_USED:
			return "%s uses %s." % [_name(sim, event.actor), _skill_name(sim, event)]
		BattleEvent.Type.PASSIVE_TRIGGERED:
			return "%s: %s triggers." % [_name(sim, event.actor), _skill_name(sim, event)]
		BattleEvent.Type.DAMAGE:
			if event.status == EffectData.Status.BURN:
				return "%s burns for %d." % [_name(sim, event.target), event.amount]
			var tags := ""
			if event.crit:
				tags += " Critical!"
			if event.element_mult > 1.0:
				tags += " Strong."
			elif event.element_mult < 1.0:
				tags += " Weak."
			return "%s takes %d.%s" % [_name(sim, event.target), event.amount, tags]
		BattleEvent.Type.HEAL:
			return "%s heals %d." % [_name(sim, event.target), event.amount]
		BattleEvent.Type.DODGE:
			return "%s dodges." % _name(sim, event.target)
		BattleEvent.Type.STATUS_APPLIED:
			return (
				"%s gets %s (%d)."
				% [_name(sim, event.target), SkillText.status_name(event.status), event.amount]
			)
		BattleEvent.Type.STATUS_RESISTED:
			return (
				"%s resists %s." % [_name(sim, event.target), SkillText.status_name(event.status)]
			)
		BattleEvent.Type.DEATH:
			return "%s falls!" % _name(sim, event.target)
		BattleEvent.Type.BATTLE_END:
			return "Victory." if event.winner == BattleSim.ATTACKER else "Defeat."
	return ""


## The unit a line is about: the actor for casts, passives and stuns, the target otherwise.
## -1 for round and battle-end lines.
static func subject(event: BattleEvent) -> int:
	match event.type:
		BattleEvent.Type.ROUND_START, BattleEvent.Type.BATTLE_END:
			return -1
		BattleEvent.Type.SKILL_USED, BattleEvent.Type.PASSIVE_TRIGGERED:
			return event.actor
		BattleEvent.Type.TURN_SKIPPED, BattleEvent.Type.TURN_START:
			return event.actor
	return event.target


## "Name" for the player's units, "Foe Name" for the enemy's.
static func _name(sim: BattleSim, id: int) -> String:
	var unit := sim.units[id]
	var prefix := "" if unit.side == BattleSim.ATTACKER else "Foe "
	return prefix + unit.troop.display_name


static func _skill_name(sim: BattleSim, event: BattleEvent) -> String:
	var unit := sim.units[event.actor]
	var troop := unit.troop
	if event.type == BattleEvent.Type.SKILL_USED and event.basic:
		return troop.basic.display_name
	var candidates: Array = [troop.skill_1, troop.skill_2, troop.passive]
	if sim.omen:
		candidates.append(sim.omen.passive)
	if unit.affix:
		candidates.append(unit.affix.passive)
	for skill: SkillData in candidates:
		if skill and skill.id == event.skill_id:
			if sim.omen and skill == sim.omen.passive:
				return "Omen " + sim.omen.display_name
			if unit.affix and skill == unit.affix.passive:
				return unit.affix.display_name
			return skill.display_name
	return String(event.skill_id)
