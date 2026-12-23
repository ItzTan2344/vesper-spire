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
## Relative pull weight for troops of the player's chosen focus family (1.0 = no rate-up).
@export var focus_weight: float = 2.0
## A featured banner always rates up this family and ignores the player's focus (&"" = none).
@export var featured_family: StringName = &""
## Featured banners: the featured family's share of every rarity tier, between 0 and 1.
@export var featured_share: float = 0.0
@export var pool: Array[TroopData] = []
