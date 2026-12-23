class_name MedalData
extends Resource
## An optional goal for winning a campaign stage. A mark of skill only, with no reward.

enum Kind { NO_LOSSES, MAX_ROUNDS, MAX_TROOPS, NO_LEGENDARIES, FAMILY, STAGE_LEVEL }

@export var id: StringName
@export var display_name: String
@export var description: String
@export var kind: Kind
## Rounds, troops or family members, by kind. Unused by the others.
@export var value: int
## True: every stage has it. False: stages take turns using it as their one challenge.
@export var every_stage: bool
