class_name SpireData
extends Resource
## Tuning for the Spire, the endless tower. Live values: res://data/spire.tres.

## Clearing this campaign stage opens the Spire.
@export var unlock_stage: StageData

@export_group("Floors")
## Enemy level on floor 1, and the levels each floor adds.
@export var base_level: int
@export var level_per_floor: int
## Every Nth floor is a boss floor: legendary enemies, extra levels and elites.
@export var boss_every: int
@export var boss_level_bonus: int
## Floors that share one chapter's arena before the backdrop moves to the next chapter.
@export var floors_per_arena: int
## Legendary troops in a boss floor's formation.
@export var boss_legends: int
## Elite affixes on a boss floor, and on other floors from `elite_from_floor` (one elite).
@export var boss_elites: int
@export var elite_from_floor: int
## A random campaign omen on floors from `omen_from_floor`, every `omen_every` floors.
@export var omen_from_floor: int
@export var omen_every: int

@export_group("Rewards")
## Gold and XP potions: base + per_floor × floor.
@export var gold_base: int
@export var gold_per_floor: int
@export var potions_per_floor_step: int
## Crystals the first time a floor is cleared, and the extra for a boss floor.
@export var first_clear_crystals: int
@export var boss_first_crystals: int
## Every Nth floor cleared for the first time also gives a universal shard.
@export var shard_every: int

@export_group("Ascent")
## An Ascent run offers a boon after every Nth floor cleared, from this many choices.
@export var boon_every: int
@export var boon_choices: int
## Extra enemy levels on the Dark Stair, the optional harder way up that earns its own boon.
@export var dark_level_bonus: int
## Relative offer weights of common, rare and epic boons.
@export var boon_weight_common: int
@export var boon_weight_rare: int
@export var boon_weight_epic: int
## Once per week, the first Ascent run to clear this floor pays this many crystals.
@export var weekly_floor: int
@export var weekly_crystals: int

@export_group("Trial")
## The weekly Colossus Trial: one Legendary boss at `trial_level` with `trial_hp_mult` × its
## HP. The score is the damage dealt before the round cap. No rewards (Updates/040).
@export var trial_level: int
@export var trial_hp_mult: float
