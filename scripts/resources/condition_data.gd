class_name ConditionData
extends Resource
## A check on the battle state. To add one, add a type here and a branch in BattleSim._check.

enum Type {
	ALLY_FAMILY_ALIVE,  ## Another living ally of `family`.
	TARGET_FAMILY,  ## The effect's target is of `family`.
	SOURCE_FAMILY,  ## The unit that set off the trigger is of `family`.
	UNIT_ELEMENT,  ## The unit itself (the owner or caster) is of `element`.
	UNIT_FAMILY,  ## The unit itself (the owner or caster) is of `family`.
	DOMAIN_ACTIVE,  ## Any battlefield domain is currently active.
	ALLY_DOMAIN_ACTIVE,  ## A battlefield domain deployed by the actor's side is active.
	BEAST_ALIVE,  ## The unit itself (the owner or caster) has a living beast.
}

@export var type: Type
@export var family: StringName
@export var element: StringName
