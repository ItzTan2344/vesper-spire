class_name BalanceData
extends Resource
## Every battle constant. The live values are in res://data/balance.tres.

## DEF_factor = def_k / (def_k + DEF).
@export var def_k: float
## If the battle reaches this many rounds, the attacker loses.
@export var round_cap: int
## Every hit deals at least this much.
@export var min_damage: int
## HP, ATK and DEF gain per level above 1: stat = base × (1 + growth × (level − 1)).
@export var growth: float
## attacker element -> {defender element -> multiplier}. Missing pairs are ×1.0.
@export var element_chart: Dictionary
## Every troop family and its bonuses.
@export var families: Array[FamilyData] = []

@export_group("Stars and levels")
@export var max_stars: int
## Duplicates needed for each star-up: index 0 is 0★ → 1★.
@export var star_costs: Array[int] = []
## Level cap = levels_per_star × (stars + 1).
@export var levels_per_star: int
## Level L → L+1 costs level_potions_base + L / level_potions_step potions (integer division)...
@export var level_potions_base: int
@export var level_potions_step: int
## ...and level_gold × L Gold.
@export var level_gold: int

@export_group("Skills")
@export var skill_max_level: int
## Each skill level above 1 adds this to the skill's damage and heal multipliers (0.1 = +10%).
@export var skill_bonus_per_level: float
## Skill level S → S+1 costs skill_gold × S Gold.
@export var skill_gold: int

@export_group("Economy")
## Boss troop shards that convert into one duplicate.
@export var boss_shards_per_dupe: int
## Wins per campaign stage each day that pay its boss and universal shards.
@export var shard_wins_per_day: int
## Crystals for a duplicate that no star-up can use any more.
@export var spare_dupe_crystals: int
## Chance a stage drops its gear again on a repeat clear.
@export var gear_repeat_chance: float

@export_group("New player")
@export var start_crystals: int
@export var start_gold: int
@export var start_potions: int
## Slot-indexed starting team. These troops are also the starting collection.
@export var starter_team: Array[TroopData] = []

@export_group("Daily missions")
## Missions offered each day, and the crystals for finishing all of them.
@export var daily_count: int
@export var daily_bonus_crystals: int

@export_group("Idle cache")
## The cache fills with this much Gold an hour, plus idle_gold_per_stage for each cleared stage.
@export var idle_gold_base: int
@export var idle_gold_per_stage: int
## XP potions an hour: idle_potions_base, plus one more for every idle_stages_per_potion cleared.
@export var idle_potions_base: int
@export var idle_stages_per_potion: int
## The cache stops filling after this many hours away.
@export var idle_cap_hours: int

@export_group("Battle tactics")
## Damage multipliers on single-target attacks while a tactic is set. Choosing a target costs
## power, so each tactic is a trade-off and not an upgrade over Vanguard.
@export var tactic_execute_mult: float
@export var tactic_raid_mult: float

@export_group("Battle orders")
## Orders the player may give in one battle. Each kind works once.
@export var orders_per_battle: int

@export_group("Gear forge")
## A gear piece can be enhanced up to this level. Each level adds gear_bonus_per_level of the
## piece's HP, ATK and DEF (0.15 = +15% of the base piece per level).
@export var gear_max_level: int
@export var gear_bonus_per_level: float
## Enhancing from level L costs gear_enhance_gold × tier × (L + 1) Gold.
@export var gear_enhance_gold: int

@export_group("Rival duels")
## Cleared stages needed before the Duels open.
@export var duel_unlock_cleared: int
## Fights allowed each day. Starting one uses an attempt, even if the player leaves it.
@export var duel_attempts: int
## Per rival, weakest first: its level compared with the player's top four troops, the Gold and
## crystals for the first win of the day, and the rating gained for it.
@export var duel_level_offsets: Array[int] = []
@export var duel_gold: Array[int] = []
@export var duel_crystals: Array[int] = []
@export var duel_rating_win: Array[int] = []
## Rating lost on a defeat (never below 0), and the rating that makes one rank.
@export var duel_rating_loss: int
@export var duel_rating_per_rank: int

@export_group("Draft Gauntlet")
## Level of every drafted troop on the player's side.
@export var draft_level: int
## Each rival's level compared with draft_level, in win order. Beating them all completes a run.
@export var draft_rival_offsets: Array[int] = []
@export var draft_max_losses: int
## Troops offered per pick, and the chance weight of each rarity (TroopData.RARITIES order).
@export var draft_choices: int
@export var draft_rarity_weights: PackedFloat32Array


## The family with this id, or null.
func family(id: StringName) -> FamilyData:
	for data in families:
		if data.id == id:
			return data
	return null


func element_mult(attacker: StringName, defender: StringName) -> float:
	return element_chart.get(attacker, {}).get(defender, 1.0)
