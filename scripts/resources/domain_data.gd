class_name DomainData
extends Resource
## A temporary battlefield domain deployed by a skill. Only one domain is active at a time;
## deploying a new domain overwrites the previous one. Stacks alongside Stage Omens.

@export var id: StringName
@export var display_name: String
## Rounds the domain stays active, counting the round it is deployed. Ticks at round end.
@export var duration: int = 2
## Battlefield tint color used for the cast banner, floor ward and sky glow.
@export var color: Color = Color("4ce0d2")
## Live stat bonuses applied to the deploying side while this domain is active.
@export var ally_bonuses: Array[FamilyBonus] = []
## Live stat modifiers applied to the opposing side while this domain is active.
@export var enemy_bonuses: Array[FamilyBonus] = []
## Optional passive granted to every unit on the deploying side while active.
@export var ally_passive: SkillData
## Optional passive granted to every unit on the opposing side while active.
@export var enemy_passive: SkillData
