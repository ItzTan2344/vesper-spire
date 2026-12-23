class_name BeastData
extends TroopData
## A summoned beast. It has no `base_stats` of its own: each share is a fraction of its master's
## battle-start stat, so the master's level, stars and gear grow the beast too.

@export var hp_share := 0.4
@export var atk_share := 0.4
@export var def_share := 0.4
@export var spd_share := 1.0
