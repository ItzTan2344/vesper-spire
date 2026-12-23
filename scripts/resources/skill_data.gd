class_name SkillData
extends Resource
## A skill, basic attack or passive. A passive is a skill with a trigger.

enum TargetType {
	ENEMY,  ## Default rule: a living enemy in the frontmost occupied row.
	ALL_ENEMIES,
	RANDOM_ENEMIES,  ## target_count distinct living enemies.
	LOWEST_HP_ENEMY,
	ROW,  ## Enemies in target_row. Falls back to ENEMY if that row is empty.
	SELF,
	LOWEST_HP_ALLY,
	ALL_ALLIES,
	TRIGGER_SOURCE,  ## Passives only: the unit that set off the trigger.
}

## When a passive fires. To add one, add it here and queue it from BattleSim.
enum Trigger {
	NONE,  ## Active skill, not a passive.
	BATTLE_START,
	TURN_START,  ## The owner's own turn.
	ALLY_DEATH,
	ON_KILL,
	ON_HIT,  ## The owner takes a non-dodged hit from an enemy.
	FAMILY_ALLY_SKILL,  ## Another ally uses Skill 1 or 2. Filter the family with trigger_condition.
}

@export var id: StringName
@export var display_name: String
## Set on use and ticks down at the end of each of the user's turns, so N = usable every N turns.
@export var cooldown: int
@export var target_type: TargetType = TargetType.ENEMY
@export var target_count: int = 1
## Row index for ROW: 0 Front, 1 Middle, 2 Back.
@export var target_row: int
@export var effects: Array[EffectData] = []
## Optional battlefield domain deployed once when this skill is used, before hits resolve.
@export var domain: DomainData
## Beasts this skill can call, one at a time. The first is random, then they alternate. The skill
## is held while the caster's beast lives.
@export var beasts: Array[BeastData] = []
## Scales the beast's HP, ATK and DEF. Skill levels raise it.
@export var beast_power := 1.0

@export_group("Passive")
@export var trigger: Trigger = Trigger.NONE
## The passive only fires when this holds.
@export var trigger_condition: ConditionData
