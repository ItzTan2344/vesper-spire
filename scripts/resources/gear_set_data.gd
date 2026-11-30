class_name GearSetData
extends Resource
## A 2-piece / 3-piece gear set bonus. 3-piece stacks on top of 2-piece.

@export var id: StringName
@export var display_name: String
## Added when wearing at least 2 pieces of this set.
@export var bonus_2: StatBlock
## Added on top of bonus_2 when wearing all 3 pieces of this set.
@export var bonus_3: StatBlock
