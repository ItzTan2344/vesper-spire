class_name StatBlock
extends Resource
## The 8 troop stats. Rates are fractions: crit_rate 0.15 = 15%, crit_dmg 1.5 = ×1.5 damage.

@export var hp: int
@export var atk: int
@export var def: int
@export var spd: int
@export var crit_rate: float
@export var crit_dmg: float = 1.0
@export var effectiveness: float
@export var resistance: float
