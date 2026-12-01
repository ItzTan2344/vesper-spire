class_name MissionData
extends Resource
## One daily mission: do `target` of something to earn its reward.

enum Kind { WIN_BATTLES, FIGHT_BATTLES, SUMMON, LEVEL_UP, SPIRE_FLOORS }

@export var id: StringName
@export var display_name: String
@export var kind: Kind
@export var target: int
@export var crystals: int
@export var gold: int
@export var xp_potions: int
