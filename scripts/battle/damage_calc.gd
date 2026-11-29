class_name DamageCalc
extends RefCounted
## Damage = ATK × skill_mult × element_mult × crit_mult × DEF_factor, run as a pipeline.
## To add a term, write a step method and append it to `steps`.


class Hit:
	extends RefCounted
	var attacker: BattleUnit
	var target: BattleUnit
	var multiplier: float
	var value: float
	var crit := false
	var element_mult := 1.0
	var amount := 0


var steps: Array[Callable] = []

var _balance: BalanceData
var _rng: RandomNumberGenerator


func _init(balance: BalanceData, rng: RandomNumberGenerator) -> void:
	_balance = balance
	_rng = rng
	steps = [_skill_mult, _element, _crit, _defense]


func compute(attacker: BattleUnit, target: BattleUnit, multiplier: float) -> Hit:
	var hit := Hit.new()
	hit.attacker = attacker
	hit.target = target
	hit.multiplier = multiplier
	hit.value = attacker.get_atk()
	for step in steps:
		step.call(hit)
	hit.amount = maxi(_balance.min_damage, roundi(hit.value))
	return hit


func _skill_mult(hit: Hit) -> void:
	hit.value *= hit.multiplier


func _element(hit: Hit) -> void:
	hit.element_mult = _balance.element_mult(hit.attacker.troop.element, hit.target.troop.element)
	hit.value *= hit.element_mult


func _crit(hit: Hit) -> void:
	hit.crit = _rng.randf() < hit.attacker.crit_rate
	if hit.crit:
		hit.value *= hit.attacker.crit_dmg


func _defense(hit: Hit) -> void:
	hit.value *= _balance.def_k / (_balance.def_k + hit.target.get_def())
