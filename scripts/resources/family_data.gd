class_name FamilyData
extends Resource
## A troop family and its team bonuses. Bonuses at different member counts add up.

@export var id: StringName
@export var display_name: String
## Archetype word every member's name starts with (Updates/000-original-plan.md §3.2), e.g. "Veil".
@export var name_tag: String
@export var bonuses: Array[FamilyBonus] = []


## The bonuses a team with `count` members of this family gets. The only place that rule lives.
func active_bonuses(count: int) -> Array[FamilyBonus]:
	return bonuses.filter(func(bonus: FamilyBonus) -> bool: return count >= bonus.members)
