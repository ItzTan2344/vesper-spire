class_name AffixData
extends Resource
## A rule given to units: battle-start stat bonuses plus a passive.
## An elite affix gives it to one stage enemy; OmenData gives it to every unit.

@export var id: StringName
@export var display_name: String
## Battle-start stat bonuses. They reuse the family bonus types, so a skill's status can't
## overwrite them.
@export var bonuses: Array[FamilyBonus] = []
## A passive the unit also has, with the unit itself as its owner.
@export var passive: SkillData
