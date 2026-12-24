class_name StageData
extends Resource
## One stage: the enemy team, its rewards and the team used to check it's beatable.

@export var id: StringName
@export var display_name: String
## Every enemy fights at this level. It's also the expected player level.
@export var level: int
## Indexed by slot: 0 Front, 1 Middle A, 2 Middle B, 3 Back. null = empty slot.
@export var enemies: Array[TroopData] = []
@export var is_boss: bool
## Given on the first clear of a boss stage.
@export var boss_troop: TroopData
## The stage's field rule, or null.
@export var omen: OmenData
## Elite affixes, slot-indexed like `enemies`. null = not elite.
@export var affixes: Array[AffixData] = []

@export_group("Rewards")
@export var gold: int
@export var crystals: int
@export var first_clear_crystals: int
@export var xp_potions: int
@export var gear_drops: Array[GearData] = []
## Shards of boss_troop per win, for the first `BalanceData.shard_wins_per_day` wins a day.
@export var troop_shards: int
@export var universal_shards: int

@export_group("Balance check")
## Slot-indexed like `enemies`, fought at `level`. Must win at least 80% of seeds.
@export var reference_team: Array[TroopData] = []

## Floor number for a Spire fight built by `Spire.stage_for`, or 0 for a campaign stage.
var spire_floor := 0
## 1-5 for a rival duel built by `Duel.rival`, or 0.
var duel_slot := 0
## 1-based round of a Draft Gauntlet fight built by `Draft.stage`, or 0. The drafted squad fights.
var draft_round := 0
## The week number of a Colossus Trial fight built by `Trial.stage_for`, or 0.
var trial_week := 0
## Every enemy's HP is multiplied by this (the Trial's oversized boss).
var hp_mult := 1.0
## True for a Spire Ascent fight, which carries the run's boons.
var ascent := false
## True for an Ascent fight on the Dark Stair (see `Ascent.has_dark_stair`).
var dark_stair := false
## Boon bonuses given to the player's troops in this fight.
var boons: Array[FamilyBonus] = []


## Whether results offer Retry. Ascent and Draft runs move on; a duel spent its attempt.
func can_retry(_won: bool) -> bool:
	return duel_slot == 0 and draft_round == 0 and not ascent
