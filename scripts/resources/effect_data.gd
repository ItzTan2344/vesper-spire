class_name EffectData
extends Resource
## One thing a skill or passive does to each of its targets.

enum Type { DAMAGE, HEAL, APPLY_STATUS }
enum Status { BURN, STUN, ATK_UP, ATK_DOWN, DEF_UP, DEF_DOWN, SPD_UP, SPD_DOWN }

## Stat statuses: Status -> [the BattleUnit stat it changes, +1 raises / -1 lowers].
## BattleUnit, SkillText and the battle screen all read this, so a new stat status is one row.
const STAT_EFFECTS := {
	Status.ATK_UP: [&"atk", 1],
	Status.ATK_DOWN: [&"atk", -1],
	Status.DEF_UP: [&"def", 1],
	Status.DEF_DOWN: [&"def", -1],
	Status.SPD_UP: [&"spd", 1],
	Status.SPD_DOWN: [&"spd", -1],
}

@export var type: Type = Type.DAMAGE
## DAMAGE, HEAL and BURN: multiplier on the caster's ATK.
## Stat statuses: the stat change as a fraction (0.3 = +30% for UP, -30% for DOWN).
@export var multiplier: float = 1.0

@export_group("Status")
@export var status: Status
## Turns of the affected troop. Ticks at the end of each of its turns.
@export var duration: int
## Base chance to land on an enemy, before Effectiveness and Resistance.
@export var chance: float = 1.0

@export_group("Conditions")
## The effect only happens when this holds.
@export var condition: ConditionData
## When this holds, `multiplier` is multiplied by `bonus_mult`.
@export var bonus_condition: ConditionData
@export var bonus_mult: float = 1.0


## +1 for a buff, -1 for a debuff, 0 for statuses that change no stat (Burn, Stun).
static func status_sign(p_status: int) -> int:
	return STAT_EFFECTS[p_status][1] if STAT_EFFECTS.has(p_status) else 0
