class_name FamilyBonus
extends Resource
## One family bonus that turns on at `members` troops of the family. Only family members get it.

enum Type {
	ATK_PCT,
	LIFESTEAL,
	SPD_FLAT,
	DODGE,
	COOLDOWN_REDUCTION,
	DEF_PCT,
	HP_PCT,
	CRIT_RATE,
	CRIT_DMG,
	EFFECTIVENESS,
	RESISTANCE,
}

## Type -> [the BattleUnit field it adds to, whether `value` is a fraction (0.15 = 15%)].
## Whole-number types are rounded. A new type is one row here plus its BattleUnit field.
const EFFECTS := {
	Type.ATK_PCT: [&"atk_pct", true],
	Type.LIFESTEAL: [&"lifesteal", true],
	Type.SPD_FLAT: [&"spd_flat", false],
	Type.DODGE: [&"dodge", true],
	Type.COOLDOWN_REDUCTION: [&"cooldown_reduction", false],
	Type.DEF_PCT: [&"def_pct", true],
	Type.HP_PCT: [&"hp_pct", true],
	Type.CRIT_RATE: [&"crit_rate", true],
	Type.CRIT_DMG: [&"crit_dmg", true],
	Type.EFFECTIVENESS: [&"effectiveness", true],
	Type.RESISTANCE: [&"resistance", true],
}

@export var members: int
@export var type: Type
## A fraction or a whole number; see EFFECTS.
@export var value: float


func unit_field() -> StringName:
	return EFFECTS[type][0]


func is_percent() -> bool:
	return EFFECTS[type][1]
