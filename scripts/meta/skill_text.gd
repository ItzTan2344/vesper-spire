class_name SkillText
extends RefCounted
## Plain-English skill descriptions, generated from the skill's data so they never go stale.

const TRIGGERS := {
	SkillData.Trigger.BATTLE_START: "At battle start",
	SkillData.Trigger.TURN_START: "At the start of its turn",
	SkillData.Trigger.ALLY_DEATH: "When an ally dies",
	SkillData.Trigger.ON_KILL: "When it kills an enemy",
	SkillData.Trigger.ON_HIT: "When it is hit",
	SkillData.Trigger.FAMILY_ALLY_SKILL: "When an ally uses a skill",
}
const ROWS := ["front", "middle", "back"]

## Status -> [name, what it does]. Mirrors the rules in BattleSim and BattleUnit.
const STATUS_INFO := {
	EffectData.Status.BURN:
	[
		"Burn",
		"Takes damage at the start of each of its turns, set by the caster's ATK when applied.",
	],
	EffectData.Status.STUN: ["Stun", "Skips its turns while stunned."],
	EffectData.Status.ATK_UP: ["ATK Up", "Raises ATK by a percentage."],
	EffectData.Status.ATK_DOWN: ["ATK Down", "Lowers ATK by a percentage."],
	EffectData.Status.DEF_UP: ["DEF Up", "Raises DEF by a percentage."],
	EffectData.Status.DEF_DOWN: ["DEF Down", "Lowers DEF by a percentage."],
	EffectData.Status.SPD_UP: ["SPD Up", "Raises SPD by a percentage, so it acts sooner."],
	EffectData.Status.SPD_DOWN: ["SPD Down", "Lowers SPD by a percentage, so it acts later."],
}
## How every status behaves, shown under the status list.
const STATUS_RULES := (
	"Statuses on enemies land with the skill's chance + the caster's Effectiveness"
	+ " - the target's Resistance. Durations count the affected troop's own turns."
	+ " Applying a status it already has replaces the old one."
)
const BONUS_TEXT := {
	FamilyBonus.Type.ATK_PCT: "+%d%% ATK",
	FamilyBonus.Type.LIFESTEAL: "%d%% lifesteal",
	FamilyBonus.Type.SPD_FLAT: "+%d SPD",
	FamilyBonus.Type.DODGE: "%d%% dodge",
	FamilyBonus.Type.COOLDOWN_REDUCTION: "skill cooldowns −%d",
	FamilyBonus.Type.DEF_PCT: "+%d%% DEF",
	FamilyBonus.Type.HP_PCT: "+%d%% HP",
	FamilyBonus.Type.CRIT_RATE: "+%d%% Crit Rate",
	FamilyBonus.Type.CRIT_DMG: "+%d%% Crit DMG",
	FamilyBonus.Type.EFFECTIVENESS: "+%d%% Effectiveness",
	FamilyBonus.Type.RESISTANCE: "+%d%% Resistance",
}


## "ATK Up", "Burn"...
static func status_name(status: int) -> String:
	return STATUS_INFO[status][0]


## "+10% ATK", "+15 SPD", "−20% ATK"...
static func family_bonus(bonus: FamilyBonus) -> String:
	var text: String = (
		BONUS_TEXT[bonus.type] % roundi(bonus.value * (100 if bonus.is_percent() else 1))
	)
	return text.replace("+-", "−")


## "Water units: +15 SPD. When it kills an enemy. Self: +30% ATK for 99 turns."
static func omen(p_omen: OmenData) -> String:
	var who := _unit_kind(p_omen.condition) if p_omen.condition else "Every unit"
	return _rule(p_omen, who, "Every unit. ")


## "Elite: +40% HP, +20% DEF." or "Elite. When it is hit. ..."
static func affix(p_affix: AffixData) -> String:
	return _rule(p_affix, "Elite", "Elite. ")


## "Allies: +15% ATK. Enemies: −15% DEF."
static func domain(p_domain: DomainData) -> String:
	var parts := PackedStringArray()
	if not p_domain.ally_bonuses.is_empty():
		var bonuses := PackedStringArray()
		for bonus in p_domain.ally_bonuses:
			bonuses.append(family_bonus(bonus))
		parts.append("Allies: %s." % ", ".join(bonuses))
	if not p_domain.enemy_bonuses.is_empty():
		var bonuses := PackedStringArray()
		for bonus in p_domain.enemy_bonuses:
			bonuses.append(family_bonus(bonus))
		parts.append("Enemies: %s." % ", ".join(bonuses))
	if p_domain.ally_passive:
		parts.append("Allies: %s" % describe(p_domain.ally_passive))
	if p_domain.enemy_passive:
		parts.append("Enemies: %s" % describe(p_domain.enemy_passive))
	return " ".join(parts)


static func _rule(rule: AffixData, who: String, passive_prefix: String) -> String:
	var parts := PackedStringArray()
	if not rule.bonuses.is_empty():
		var bonuses := PackedStringArray()
		for bonus in rule.bonuses:
			bonuses.append(family_bonus(bonus))
		parts.append("%s: %s." % [who, ", ".join(bonuses)])
	if rule.passive:
		parts.append(passive_prefix + describe(rule.passive))
	return " ".join(parts)


## "Water units", "Iron Oath units".
static func _unit_kind(condition: ConditionData) -> String:
	if condition.type == ConditionData.Type.UNIT_ELEMENT:
		return "%s units" % String(condition.element).capitalize()
	return "%s units" % String(condition.family).capitalize()


static func describe(skill: SkillData) -> String:
	if skill.beasts:
		var names := skill.beasts.map(func(beast: BeastData) -> String: return beast.display_name)
		return (
			(
				"Calls %s to fight beside it. The first is random, then they alternate."
				+ " Held while its beast lives."
			)
			% " or ".join(PackedStringArray(names))
		)
	var parts := PackedStringArray()
	for effect in skill.effects:
		parts.append(_effect(effect))
	var target := _target(skill)
	var text := "%s: %s." % [target[0].to_upper() + target.substr(1), ", ".join(parts)]
	if skill.trigger != SkillData.Trigger.NONE:
		var when: String = TRIGGERS[skill.trigger]
		if skill.trigger_condition:
			when += " (%s)" % _condition(skill.trigger_condition)
		text = "%s. %s" % [when, text]
	if skill.domain:
		var rounds := (
			"%d round%s" % [skill.domain.duration, "" if skill.domain.duration == 1 else "s"]
		)
		text += (
			" Claims Territory: %s (%s — %s)"
			% [skill.domain.display_name, rounds, domain(skill.domain)]
		)
	return text


static func _target(skill: SkillData) -> String:
	match skill.target_type:
		SkillData.TargetType.ALL_ENEMIES:
			return "all enemies"
		SkillData.TargetType.RANDOM_ENEMIES:
			return "%d random enemies" % skill.target_count
		SkillData.TargetType.LOWEST_HP_ENEMY:
			return "the weakest enemy"
		SkillData.TargetType.ROW:
			return "the %s enemy row" % ROWS[skill.target_row]
		SkillData.TargetType.SELF:
			return "self"
		SkillData.TargetType.LOWEST_HP_ALLY:
			return "the weakest ally"
		SkillData.TargetType.ALL_ALLIES:
			return "all allies"
		SkillData.TargetType.TRIGGER_SOURCE:
			return "the unit that set it off"
	return "the front enemy"


static func _effect(effect: EffectData) -> String:
	var text := ""
	match effect.type:
		EffectData.Type.DAMAGE:
			text = "deal %s ATK damage" % _pct(effect.multiplier)
		EffectData.Type.HEAL:
			text = "heal %s ATK" % _pct(effect.multiplier)
		EffectData.Type.APPLY_STATUS:
			text = _status(effect)
	if effect.bonus_condition:
		text += (
			" (×%s if %s)"
			% [str(snappedf(effect.bonus_mult, 0.01)), _condition(effect.bonus_condition)]
		)
	if effect.condition:
		text += " (only if %s)" % _condition(effect.condition)
	return text


static func _status(effect: EffectData) -> String:
	var turns := "%d turn%s" % [effect.duration, "" if effect.duration == 1 else "s"]
	var text := ""
	match effect.status:
		EffectData.Status.BURN:
			text = "Burn for %s ATK per turn, %s" % [_pct(effect.multiplier), turns]
		EffectData.Status.STUN:
			text = "Stun for %s" % turns
		_:
			var sign_char := "-" if EffectData.status_sign(effect.status) < 0 else "+"
			var stat: String = EffectData.STAT_EFFECTS[effect.status][0].to_upper()
			text = "%s%s %s for %s" % [sign_char, _pct(effect.multiplier), stat, turns]
	if effect.chance < 1.0:
		text = "%s chance: %s" % [_pct(effect.chance), text]
	return text


static func _condition(condition: ConditionData) -> String:
	var family := String(condition.family).capitalize()
	match condition.type:
		ConditionData.Type.ALLY_FAMILY_ALIVE:
			return "another %s ally is alive" % family
		ConditionData.Type.TARGET_FAMILY:
			return "the target is %s" % family
		ConditionData.Type.UNIT_ELEMENT:
			return "it is %s" % String(condition.element).capitalize()
		ConditionData.Type.UNIT_FAMILY:
			return "it is %s" % family
		ConditionData.Type.DOMAIN_ACTIVE:
			return "a Territory is active"
		ConditionData.Type.ALLY_DOMAIN_ACTIVE:
			return "an ally Territory is active"
		ConditionData.Type.BEAST_ALIVE:
			return "its beast is alive"
	return "the source is %s" % family


static func _pct(value: float) -> String:
	return "%d%%" % roundi(value * 100)
