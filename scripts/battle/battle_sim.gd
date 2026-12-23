class_name BattleSim
extends RefCounted
## Runs one whole auto battle without nodes and returns its event log.
## The same teams and seed always produce the same log.

const ATTACKER := 0
const DEFENDER := 1
const DEFAULT_BALANCE := "res://data/balance.tres"

var units: Array[BattleUnit] = []
var events: Array[BattleEvent] = []
var winner := -1
var round_num := 0
var turns := 0
var balance: BalanceData
## The stage's field rule, or null.
var omen: OmenData
## Elite affixes by defender slot (null = not elite).
var affixes: Array[AffixData] = []
## Bonuses given to every attacker (Spire Ascent boons).
var boons: Array[FamilyBonus] = []
## The attacker's targeting tactic (see `Tactics`). Set it before `run()`. The defender always
## uses the default rule.
var tactic: StringName = &""
## Orders the player gave, each {"turn": the turn it lands before, "order": OrderData, "target":
## unit id or -1}. Everything before that turn plays out the same with or without the order.
var orders: Array[Dictionary] = []
## The enemy under Focus Fire, or null, and the last round it lasts.
var focus: BattleUnit
var focus_until := 0
## Currently active battlefield domain, or null. Stacks alongside `omen`.
var active_domain: DomainData
var domain_side := -1
var domain_rounds := 0
## Domain id -> DomainData for every domain deployed in this battle (used by log & playback).
var domains := {}

var _check_survivors := true
var _record_events := true
var _rng := RandomNumberGenerator.new()
var _damage: DamageCalc
## Passives waiting for the current action to finish, as [owner, source, passive].
var _pending: Array[Array] = []
## Damage multiplier for the single-target action being played (see `_tactic_mult_for`).
var _action_mult := 1.0
var _focus_mult := 1.0


## Teams are indexed by slot: 0 Front, 1 Middle A, 2 Middle B, 3 Back. null = empty slot.
func _init(
	attackers: Array[TroopData],
	defenders: Array[TroopData],
	battle_seed: int,
	p_balance: BalanceData = null,
	p_omen: OmenData = null,
	p_affixes: Array[AffixData] = [],
	p_boons: Array[FamilyBonus] = []
) -> void:
	balance = p_balance if p_balance else load(DEFAULT_BALANCE)
	omen = p_omen
	affixes = p_affixes
	boons = p_boons
	_rng.seed = battle_seed
	_damage = DamageCalc.new(balance, _rng)
	_add_team(attackers, ATTACKER)
	_add_team(defenders, DEFENDER)
	_apply_family_bonuses()


## Outcome-only simulations can skip building the playback log.
func run(record_events: bool = true) -> Array[BattleEvent]:
	_record_events = record_events
	_check_end()
	if winner == -1:
		for unit in units:
			for passive in _passives(unit, SkillData.Trigger.BATTLE_START):
				if unit.is_alive():
					_run_passive(unit, passive, null)
		_check_end()
	while winner == -1 and round_num < balance.round_cap:
		round_num += 1
		_play_round()
	if winner == -1:
		_end(DEFENDER)  # Round cap reached: the attacker loses.
	return events


func _add_team(team: Array[TroopData], side: int) -> void:
	for slot in team.size():
		if team[slot]:
			var unit := BattleUnit.new(units.size(), side, slot, team[slot])
			if side == DEFENDER and slot < affixes.size():
				unit.affix = affixes[slot]
			units.append(unit)


func _apply_family_bonuses() -> void:
	for side in [ATTACKER, DEFENDER]:
		var families := {}
		for unit in units:
			if unit.side == side:
				families.get_or_add(unit.troop.family, []).append(unit)
		for family in balance.families:
			if not families.has(family.id):
				continue
			var members: Array = families[family.id]
			for bonus in family.active_bonuses(members.size()):
				for unit: BattleUnit in members:
					_add_bonus(unit, bonus)
	if omen:
		for unit in units:
			if not omen.condition or _check(omen.condition, unit, unit, null):
				for bonus in omen.bonuses:
					_add_bonus(unit, bonus)
	for unit in units:
		if unit.affix:
			for bonus in unit.affix.bonuses:
				_add_bonus(unit, bonus)
		if unit.side == ATTACKER:
			for bonus in boons:
				_add_bonus(unit, bonus)
	for unit in units:
		if unit.hp_pct != 0.0:
			unit.max_hp = roundi(unit.max_hp * (1.0 + unit.hp_pct))
			unit.hp = unit.max_hp
		unit.snapshot_bonuses()


static func _add_bonus(unit: BattleUnit, bonus: FamilyBonus) -> void:
	var field := bonus.unit_field()
	if bonus.is_percent():
		unit.set(field, unit.get(field) + bonus.value)
	else:
		unit.set(field, unit.get(field) + roundi(bonus.value))


func _play_round() -> void:
	if _record_events:
		_emit(BattleEvent.Type.ROUND_START)
	for unit in _turn_order():
		if winner != -1:
			return
		if unit.is_alive():
			_take_turn(unit)
	if winner == -1:
		_tick_domain()


## Living units by SPD, highest first. Ties are broken randomly.
func _turn_order() -> Array[BattleUnit]:
	var order: Array[BattleUnit] = []
	var tiebreak := {}
	var speeds := {}
	for unit in units:
		if unit.is_alive():
			order.append(unit)
			tiebreak[unit.id] = _rng.randf()
			speeds[unit.id] = unit.get_spd()
	order.sort_custom(
		func(a: BattleUnit, b: BattleUnit) -> bool:
			var a_spd: float = speeds[a.id]
			var b_spd: float = speeds[b.id]
			return a_spd > b_spd or (a_spd == b_spd and tiebreak[a.id] < tiebreak[b.id])
	)
	return order


func _take_turn(unit: BattleUnit) -> void:
	turns += 1
	for given in orders:
		if given.turn == turns:
			_apply_order(given.order, given.target)
	if _record_events:
		_emit(BattleEvent.Type.TURN_START).actor = unit.id
	if unit.has_status(EffectData.Status.BURN):
		_burn_tick(unit)
	if not unit.is_alive():
		_finish_action()
		return
	if unit.has_status(EffectData.Status.STUN):
		if _record_events:
			_emit(BattleEvent.Type.TURN_SKIPPED).actor = unit.id
		_tick_statuses(unit)
		_finish_action()
		return
	for passive in _passives(unit, SkillData.Trigger.TURN_START):
		_run_passive(unit, passive, null)
		_check_end()
		if winner != -1:
			return
	if not unit.is_alive():
		_finish_action()
		return

	var skill := _choose_skill(unit)
	if skill != null:
		var focused := _is_focused(unit, skill)
		var targets: Array[BattleUnit] = [focus]
		if not focused:
			targets = Targeting.pick(
				skill, unit, units, _rng, null, tactic if unit.side == ATTACKER else &""
			)
		if _record_events:
			var used := _emit(BattleEvent.Type.SKILL_USED)
			used.actor = unit.id
			used.skill_id = skill.id
			used.basic = skill == unit.troop.basic
			for target in targets:
				used.targets.append(target.id)
		if skill.domain:
			_deploy_domain(skill.domain, unit)
		if skill.beasts:
			_summon_beast(unit, skill)
		_action_mult = _focus_mult_now() if focused else _tactic_mult_for(unit, skill)
		for target in targets:
			_hit(unit, skill, target, null, false)
		_action_mult = 1.0
		if skill != unit.troop.basic:
			for ally in units:
				if ally != unit and ally.side == unit.side:
					_queue(ally, SkillData.Trigger.FAMILY_ALLY_SKILL, unit)

	for i in unit.cooldowns.size():
		unit.cooldowns[i] = maxi(0, unit.cooldowns[i] - 1)
	_tick_statuses(unit)
	_finish_action()


func _apply_order(order: OrderData, target: int) -> void:
	if _record_events:
		var event := _emit(BattleEvent.Type.ORDER_GIVEN)
		event.skill_id = order.id
		event.target = target
	if order.needs_target():
		focus = units[target]
		focus_until = round_num + order.focus_rounds - 1
		_focus_mult = order.focus_mult
	for unit in units:
		if unit.side != ATTACKER or not unit.is_alive():
			continue
		for i in unit.cooldowns.size():
			unit.cooldowns[i] = maxi(0, unit.cooldowns[i] - order.cooldown_cut)
		if order.skill:
			_hit(unit, order.skill, unit, null, false)


func _is_focused(unit: BattleUnit, skill: SkillData) -> bool:
	return (
		focus != null
		and focus.is_alive()
		and round_num <= focus_until
		and unit.side == ATTACKER
		and skill.target_type == SkillData.TargetType.ENEMY
	)


## `_focus_mult` while a living enemy stands in front of the focused one, else 1.
func _focus_mult_now() -> float:
	for unit in units:
		if unit.side == DEFENDER and unit.is_alive() and unit.row() < focus.row():
			return _focus_mult
	return 1.0


## `tactic_action_mult` when a tactic sent a single-target attack past the front row, else 1.
func _tactic_mult_for(unit: BattleUnit, skill: SkillData) -> float:
	if unit.side != ATTACKER or skill.target_type != SkillData.TargetType.ENEMY:
		return 1.0
	match tactic:
		&"execute":
			return balance.tactic_execute_mult
		&"raid":
			return balance.tactic_raid_mult
	return 1.0


## Skill 1 if ready, else Skill 2 if ready, else the basic attack.
func _choose_skill(unit: BattleUnit) -> SkillData:
	var skills: Array[SkillData] = [unit.troop.skill_1, unit.troop.skill_2]
	for i in skills.size():
		if skills[i] and unit.cooldowns[i] == 0:
			if skills[i].beasts and _has_beast(unit):
				continue
			if skills[i].cooldown > 0:
				unit.cooldowns[i] = maxi(1, skills[i].cooldown - unit.cooldown_reduction)
			return skills[i]
	return unit.troop.basic


func _has_beast(unit: BattleUnit) -> bool:
	return unit.beast_id != -1 and units[unit.beast_id].is_alive()


## The new beast joins `units` now and takes its first turn next round.
func _summon_beast(master: BattleUnit, skill: SkillData) -> void:
	if master.beast_index == -1:
		master.beast_index = _rng.randi_range(0, skill.beasts.size() - 1)
	else:
		master.beast_index = (master.beast_index + 1) % skill.beasts.size()
	var beast := BattleUnit.make_beast(
		units.size(), master, skill.beasts[master.beast_index], skill.beast_power
	)
	master.beast_id = beast.id
	units.append(beast)
	apply_domain_bonuses([beast], active_domain, domain_side)
	if _record_events:
		var event := _emit(BattleEvent.Type.BEAST_SUMMONED)
		event.actor = master.id
		event.target = beast.id


## Applies every effect of `skill` from `actor` to one target. Dodge cancels the whole hit.
func _hit(
	actor: BattleUnit, skill: SkillData, target: BattleUnit, source: BattleUnit, from_passive: bool
) -> void:
	if not target.is_alive():
		return
	var hostile := target.side != actor.side
	if hostile and target.dodge > 0.0 and _rng.randf() < target.dodge:
		if _record_events:
			var dodged := _emit(BattleEvent.Type.DODGE)
			dodged.actor = actor.id
			dodged.target = target.id
		return
	for effect in skill.effects:
		if not target.is_alive():
			return
		if effect.condition and not _check(effect.condition, actor, target, source):
			continue
		var mult := effect.multiplier
		if effect.bonus_condition and _check(effect.bonus_condition, actor, target, source):
			mult *= effect.bonus_mult
		match effect.type:
			EffectData.Type.DAMAGE:
				_deal_damage(actor, target, mult, from_passive)
			EffectData.Type.HEAL:
				_heal(actor, target, roundi(actor.get_atk() * mult))
			EffectData.Type.APPLY_STATUS:
				_apply_status(actor, target, effect, mult, from_passive)


func _deal_damage(actor: BattleUnit, target: BattleUnit, mult: float, from_passive: bool) -> void:
	var hit := _damage.compute(actor, target, mult * _action_mult)
	var dealt := mini(hit.amount, target.hp)
	target.hp -= dealt
	if _record_events:
		var event := _emit(BattleEvent.Type.DAMAGE)
		event.actor = actor.id
		event.target = target.id
		event.amount = dealt
		event.crit = hit.crit
		event.element_mult = hit.element_mult
	if not from_passive and target.side != actor.side:
		_queue(target, SkillData.Trigger.ON_HIT, actor)
	if not target.is_alive():
		_on_death(target, actor, from_passive)
	if actor.lifesteal > 0.0 and dealt > 0:
		_heal(actor, actor, roundi(dealt * actor.lifesteal))


func _heal(actor: BattleUnit, target: BattleUnit, amount: int) -> void:
	if not target.is_alive():
		return
	var healed := mini(amount, target.max_hp - target.hp)
	if healed <= 0:
		return
	target.hp += healed
	if _record_events:
		var event := _emit(BattleEvent.Type.HEAL)
		event.actor = actor.id
		event.target = target.id
		event.amount = healed


func _apply_status(
	actor: BattleUnit, target: BattleUnit, effect: EffectData, mult: float, from_passive: bool
) -> void:
	var event: BattleEvent
	if _record_events:
		event = _emit(BattleEvent.Type.STATUS_APPLIED)
		event.actor = actor.id
		event.target = target.id
		event.status = effect.status
	if actor.side != target.side:
		var chance := clampf(effect.chance + actor.effectiveness - target.resistance, 0.0, 1.0)
		var lands := chance >= 1.0 or (chance > 0.0 and _rng.randf() < chance)
		if not lands:
			if event:
				event.type = BattleEvent.Type.STATUS_RESISTED
			return
	var active := BattleUnit.ActiveStatus.new()
	active.duration = effect.duration
	active.source_id = actor.id
	active.from_passive = from_passive
	active.value = mult
	if effect.status == EffectData.Status.BURN:
		active.value = roundf(actor.get_atk() * mult)
	target.statuses[effect.status] = active
	if event:
		event.amount = effect.duration


func _burn_tick(unit: BattleUnit) -> void:
	var burn: BattleUnit.ActiveStatus = unit.statuses[EffectData.Status.BURN]
	var dealt := mini(maxi(balance.min_damage, roundi(burn.value)), unit.hp)
	unit.hp -= dealt
	if _record_events:
		var event := _emit(BattleEvent.Type.DAMAGE)
		event.actor = burn.source_id
		event.target = unit.id
		event.amount = dealt
		event.status = EffectData.Status.BURN
	if not unit.is_alive():
		_on_death(unit, null, burn.from_passive)


func _tick_statuses(unit: BattleUnit) -> void:
	if unit.statuses.is_empty():
		return
	var statuses := unit.statuses.keys()
	statuses.sort()
	for status: EffectData.Status in statuses:
		var active: BattleUnit.ActiveStatus = unit.statuses[status]
		active.duration -= 1
		if active.duration <= 0:
			unit.statuses.erase(status)
			if _record_events:
				var event := _emit(BattleEvent.Type.STATUS_EXPIRED)
				event.target = unit.id
				event.status = status


## `killer` is null for burn deaths. Deaths caused by passives fire no triggers.
func _on_death(dead: BattleUnit, killer: BattleUnit, from_passive: bool) -> void:
	if _record_events:
		_emit(BattleEvent.Type.DEATH).target = dead.id
	_check_survivors = true
	dead.statuses.clear()
	if _has_beast(dead):
		var beast := units[dead.beast_id]
		beast.hp = 0
		beast.statuses.clear()
		if _record_events:
			var left := _emit(BattleEvent.Type.DEATH)
			left.actor = dead.id
			left.target = beast.id
	# Beasts can be called again, so their deaths would feed these passives forever.
	if from_passive or dead.is_beast():
		return
	if killer:
		_queue(killer, SkillData.Trigger.ON_KILL, dead)
	for ally in units:
		if ally.side == dead.side and ally.is_alive():
			_queue(ally, SkillData.Trigger.ALLY_DEATH, dead)


## The unit's passive, plus any omen, active domain and affix passives for `trigger`.
func _passives(unit: BattleUnit, trigger: SkillData.Trigger) -> Array[SkillData]:
	var result: Array[SkillData] = []
	var passive := unit.troop.passive
	if passive and passive.trigger == trigger:
		result.append(passive)
	if omen and omen.passive and omen.passive.trigger == trigger:
		result.append(omen.passive)
	if active_domain:
		var domain_passive := (
			active_domain.ally_passive if unit.side == domain_side else active_domain.enemy_passive
		)
		if domain_passive and domain_passive.trigger == trigger:
			result.append(domain_passive)
	if unit.affix and unit.affix.passive and unit.affix.passive.trigger == trigger:
		result.append(unit.affix.passive)
	return result


func _deploy_domain(domain: DomainData, caster: BattleUnit) -> void:
	var clashed := (
		active_domain != null and (active_domain.id != domain.id or domain_side != caster.side)
	)
	active_domain = domain
	domain_side = caster.side
	domain_rounds = maxi(1, domain.duration)
	domains[domain.id] = domain
	apply_domain_bonuses(units, active_domain, domain_side)
	if _record_events:
		var event := _emit(BattleEvent.Type.DOMAIN_DEPLOYED)
		event.actor = caster.id
		event.skill_id = domain.id
		event.amount = domain_rounds
		event.status = 1 if clashed else 0


func _tick_domain() -> void:
	if not active_domain:
		return
	domain_rounds -= 1
	if domain_rounds <= 0:
		var expired := active_domain
		active_domain = null
		domain_side = -1
		apply_domain_bonuses(units, active_domain, domain_side)
		if _record_events:
			_emit(BattleEvent.Type.DOMAIN_EXPIRED).skill_id = expired.id


static func apply_domain_bonuses(team: Array[BattleUnit], domain: DomainData, side: int) -> void:
	for unit in team:
		unit.restore_base_bonuses()
		if domain:
			var bonuses := domain.ally_bonuses if unit.side == side else domain.enemy_bonuses
			for bonus in bonuses:
				_add_bonus(unit, bonus)


func _queue(owner: BattleUnit, trigger: SkillData.Trigger, source: BattleUnit) -> void:
	for passive in _passives(owner, trigger):
		_pending.append([owner, source, passive])


## Runs queued passives, then checks whether a side is wiped out.
func _finish_action() -> void:
	if _pending.is_empty():
		_check_end()
		return
	var pending := _pending
	_pending = []
	_check_end()  # a wiped side ends the fight before any queued passive fires
	if winner != -1:
		return
	for entry in pending:
		var owner: BattleUnit = entry[0]
		if owner.is_alive():
			_run_passive(owner, entry[2], entry[1])
	_check_end()


func _run_passive(owner: BattleUnit, passive: SkillData, source: BattleUnit) -> void:
	if passive.trigger_condition and not _check(passive.trigger_condition, owner, null, source):
		return
	var targets := Targeting.pick(passive, owner, units, _rng, source)
	if _record_events:
		var event := _emit(BattleEvent.Type.PASSIVE_TRIGGERED)
		event.actor = owner.id
		event.skill_id = passive.id
		event.target = source.id if source else -1
		for target in targets:
			event.targets.append(target.id)
	if passive.domain:
		_deploy_domain(passive.domain, owner)
	for target in targets:
		_hit(owner, passive, target, source, true)


func _check(
	condition: ConditionData, actor: BattleUnit, target: BattleUnit, source: BattleUnit
) -> bool:
	var result := false
	match condition.type:
		ConditionData.Type.ALLY_FAMILY_ALIVE:
			for unit in units:
				if (
					unit != actor
					and unit.side == actor.side
					and unit.is_alive()
					and unit.troop.family == condition.family
				):
					result = true
		ConditionData.Type.TARGET_FAMILY:
			result = target != null and target.troop.family == condition.family
		ConditionData.Type.SOURCE_FAMILY:
			result = source != null and source.troop.family == condition.family
		ConditionData.Type.UNIT_ELEMENT:
			result = actor.troop.element == condition.element
		ConditionData.Type.UNIT_FAMILY:
			result = actor.troop.family == condition.family
		ConditionData.Type.DOMAIN_ACTIVE:
			result = active_domain != null
		ConditionData.Type.ALLY_DOMAIN_ACTIVE:
			result = active_domain != null and actor != null and domain_side == actor.side
		ConditionData.Type.BEAST_ALIVE:
			result = _has_beast(actor)
	return result


func _check_end() -> void:
	if winner != -1 or not _check_survivors:
		return
	_check_survivors = false
	var alive := [false, false]
	for unit in units:
		if unit.is_alive():
			alive[unit.side] = true
	if not alive[ATTACKER]:
		_end(DEFENDER)
	elif not alive[DEFENDER]:
		_end(ATTACKER)


func _end(side: int) -> void:
	winner = side
	if _record_events:
		_emit(BattleEvent.Type.BATTLE_END).winner = side


func _emit(type: BattleEvent.Type) -> BattleEvent:
	var event := BattleEvent.new(type, round_num)
	events.append(event)
	return event
