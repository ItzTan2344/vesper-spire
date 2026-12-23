class_name BattleStats
extends RefCounted
## Per-unit totals read from a finished BattleSim event log, for the results screen.
## Every dictionary maps unit id -> total and has an entry for every unit.
## A beast's damage, healing and KOs count for its master. Knocking out a beast is not a KO.

## HP removed from enemies (burn ticks count for the unit that applied the burn).
var damage: Dictionary[int, int] = {}
## HP lost, from any source.
var taken: Dictionary[int, int] = {}
## HP restored to any unit, lifesteal included.
var healing: Dictionary[int, int] = {}
## Enemies knocked out. The KO goes to whoever dealt the last hit.
var kos: Dictionary[int, int] = {}

var _sides: Dictionary[int, int] = {}
## Unit id -> who gets the credit: itself, or its master for a beast.
var _credit: Dictionary[int, int] = {}
var _units: Array[BattleUnit] = []


func _init(units: Array[BattleUnit], events: Array[BattleEvent]) -> void:
	_units = units
	for unit in units:
		_sides[unit.id] = unit.side
		_credit[unit.id] = unit.master_id if unit.is_beast() else unit.id
		damage[unit.id] = 0
		taken[unit.id] = 0
		healing[unit.id] = 0
		kos[unit.id] = 0
	var last_hit: Dictionary[int, int] = {}
	for event in events:
		match event.type:
			BattleEvent.Type.DAMAGE:
				taken[event.target] += event.amount
				last_hit[event.target] = event.actor
				if _is_enemy(event.actor, event.target):
					damage[_credit[event.actor]] += event.amount
			BattleEvent.Type.HEAL:
				if event.actor in healing:
					healing[_credit[event.actor]] += event.amount
			BattleEvent.Type.DEATH:
				var killer: int = last_hit.get(event.target, -1)
				if _is_enemy(killer, event.target) and _credit[event.target] == event.target:
					kos[_credit[killer]] += 1


## The unit on `side` with the most damage plus healing, or -1 if none did either.
## Ties go to the lower id (the earlier slot).
func mvp(side: int) -> int:
	var best := -1
	var best_score := 0
	for id in _sides:
		if _sides[id] != side:
			continue
		var score := damage[id] + healing[id]
		if score > best_score:
			best = id
			best_score = score
	return best


## One line per unit on `side`, in slot order: "Name: 120 damage · 40 healed · took 50 · 2 KOs".
## A unit that fell ends with "down"; one that did and took nothing reads "did nothing".
func report(side: int) -> PackedStringArray:
	var lines := PackedStringArray()
	for unit in _units:
		if unit.side != side or unit.is_beast():
			continue
		var id := unit.id
		var parts := PackedStringArray()
		if damage[id]:
			parts.append("%d damage" % damage[id])
		if healing[id]:
			parts.append("%d healed" % healing[id])
		if taken[id]:
			parts.append("took %d" % taken[id])
		if kos[id]:
			parts.append("%d KO%s" % [kos[id], "" if kos[id] == 1 else "s"])
		if parts.is_empty():
			parts.append("did nothing")
		if not unit.is_alive():
			parts.append("down")
		lines.append("%s: %s" % [unit.troop.display_name, " · ".join(parts)])
	return lines


## Share of `side`'s total max HP still standing, beasts aside (0.0–1.0). 0.0 for an empty side.
static func hp_left(units: Array[BattleUnit], side: int) -> float:
	var hp := 0
	var max_hp := 0
	for unit in units:
		if unit.side == side and not unit.is_beast():
			hp += maxi(unit.hp, 0)
			max_hp += unit.max_hp
	return float(hp) / max_hp if max_hp > 0 else 0.0


func _is_enemy(actor: int, target: int) -> bool:
	return actor in _sides and target in _sides and _sides[actor] != _sides[target]
