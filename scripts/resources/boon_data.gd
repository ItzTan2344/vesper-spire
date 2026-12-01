class_name BoonData
extends Resource
## A blessing picked during a Spire Ascent. Its bonuses apply to your whole team until the run
## ends. They reuse the family bonus types (`members` is ignored).

@export var id: StringName
@export var display_name: String
@export var description: String
@export var bonuses: Array[FamilyBonus] = []
