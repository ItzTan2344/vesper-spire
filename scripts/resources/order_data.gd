class_name OrderData
extends Resource
## A command the player gives mid-battle. It takes effect just before the next turn.

@export var id: StringName
@export var display_name: String
@export var description: String
## A GameIcon name.
@export var icon: StringName
## Every living ally casts this on itself (null = none).
@export var skill: SkillData
## Turns taken off every living ally's skill cooldowns.
@export var cooldown_cut: int
## Rounds, counting the current one, that single-target attacks go to a chosen enemy.
## Above 0 the player must pick that enemy.
@export var focus_rounds: int
## Damage multiplier on those attacks while the chosen enemy is not in the front row.
@export var focus_mult := 1.0


func needs_target() -> bool:
	return focus_rounds > 0
