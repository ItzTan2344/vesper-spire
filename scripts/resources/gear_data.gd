class_name GearData
extends Resource
## A gear piece with fixed stats.

@export var id: StringName
@export var display_name: String
## One of the slot ids, for example &"weapon", &"armor" or &"charm".
@export var slot: StringName
@export var tier: int
## Flat bonuses added to the wearer's stats.
@export var stats: StatBlock
