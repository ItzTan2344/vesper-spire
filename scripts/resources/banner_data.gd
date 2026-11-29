class_name BannerData
extends Resource
## A summon banner: cost, rarity rates, pity and the troop pool.

@export var id: StringName
@export var display_name: String
## Crystals per summon.
@export var cost: int
## rarity id -> weight. Weights don't need to add up to 1.
@export var rates: Dictionary
## Summon number that guarantees `pity_rarity`. The counter resets when it's pulled.
@export var pity: int
@export var pity_rarity: StringName
@export var pool: Array[TroopData] = []
