class_name BattleUnit
extends RefCounted
## One troop's live state inside a BattleSim.

## Row of each formation slot (Front, Middle A, Middle B, Back). Lower rows get hit first.
const SLOT_ROWS := [0, 1, 1, 2]


## A status effect on this unit.
class ActiveStatus:
	extends RefCounted
	## Turns left. Ticks at the end of the unit's own turns.
	var duration: int
	## Burn: damage per tick. Stat statuses: the stat change as a fraction.
	var value: float
	var source_id: int
	var from_passive := false


var id: int
var side: int
var slot: int
var troop: TroopData
## The elite affix this unit carries, or null.
var affix: AffixData
var max_hp: int
var hp: int

# Base stats, before family bonuses and statuses. Read the get_*() methods for live values.
var atk: int
var def: int
var spd: int
var crit_rate: float
var crit_dmg: float
var effectiveness: float
var resistance: float

# Family bonuses, set once at battle start.
var atk_pct := 0.0
var def_pct := 0.0
var hp_pct := 0.0
var spd_flat := 0
var dodge := 0.0
var lifesteal := 0.0
var cooldown_reduction := 0

## Turns until skill_1 / skill_2 are ready. 0 = ready.
var cooldowns: Array[int] = [0, 0]
## EffectData.Status -> ActiveStatus
var statuses := {}
## Post-setup bonus snapshot so temporary domains apply and clear without drift.
var _base_bonus_snapshot := {}


func snapshot_bonuses() -> void:
	_base_bonus_snapshot = {
		&"atk_pct": atk_pct,
		&"def_pct": def_pct,
		&"spd_flat": spd_flat,
		&"dodge": dodge,
		&"lifesteal": lifesteal,
		&"cooldown_reduction": cooldown_reduction,
		&"crit_rate": crit_rate,
		&"crit_dmg": crit_dmg,
		&"effectiveness": effectiveness,
		&"resistance": resistance,
	}


## Playback must not read a Territory still active at the end of the simulation.
func playback_copy() -> BattleUnit:
	var copy := BattleUnit.new(id, side, slot, troop)
	copy.affix = affix
	copy.max_hp = max_hp
	copy.hp = max_hp
	copy._base_bonus_snapshot = _base_bonus_snapshot
	copy.restore_base_bonuses()
	return copy


func restore_base_bonuses() -> void:
	for field: StringName in _base_bonus_snapshot:
		set(field, _base_bonus_snapshot[field])


func _init(p_id: int, p_side: int, p_slot: int, p_troop: TroopData) -> void:
	id = p_id
	side = p_side
	slot = p_slot
	troop = p_troop
	# ponytail: base stats only; level, stars and gear feed in here in M6.
	var stats := troop.base_stats
	max_hp = stats.hp
	hp = stats.hp
	atk = stats.atk
	def = stats.def
	spd = stats.spd
	crit_rate = stats.crit_rate
	crit_dmg = stats.crit_dmg
	effectiveness = stats.effectiveness
	resistance = stats.resistance


func is_alive() -> bool:
	return hp > 0


func row() -> int:
	return SLOT_ROWS[slot]


func hp_ratio() -> float:
	return float(hp) / max_hp


func has_status(status: EffectData.Status) -> bool:
	return statuses.has(status)


## Live values. with_statuses = false gives the battle-start value (family bonuses only).
func get_atk(with_statuses := true) -> float:
	var mods := (
		atk_pct + _mod(EffectData.Status.ATK_UP) - _mod(EffectData.Status.ATK_DOWN)
		if with_statuses
		else atk_pct
	)
	return atk * maxf(0.0, 1.0 + mods)


func get_def(with_statuses := true) -> float:
	var mods := (
		def_pct + _mod(EffectData.Status.DEF_UP) - _mod(EffectData.Status.DEF_DOWN)
		if with_statuses
		else def_pct
	)
	return def * maxf(0.0, 1.0 + mods)


func get_spd(with_statuses := true) -> float:
	var mods := (
		_mod(EffectData.Status.SPD_UP) - _mod(EffectData.Status.SPD_DOWN) if with_statuses else 0.0
	)
	return (spd + spd_flat) * maxf(0.0, 1.0 + mods)


func _mod(status: EffectData.Status) -> float:
	return statuses[status].value if statuses.has(status) else 0.0
