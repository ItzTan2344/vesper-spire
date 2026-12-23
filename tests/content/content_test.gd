extends GdUnitTestSuite
## Checks the M5 content in res://data against the rules in Updates/000-original-plan.md.

const CHAPTER := "res://data/stages/chapter_1.tres"
const BOSS_STAGES := [4, 7, 10]
## Each chapter's last stage level, in play order.
const FINAL_LEVELS: Array[int] = [30, 64, 87, 155]


func test_all_content_resources_load() -> void:
	_check_resources("res://data/")


func _check_resources(dir: String) -> void:
	for entry: String in ResourceLoader.list_directory(dir):
		var path := dir + entry
		if entry.ends_with("/"):
			_check_resources(path)
		elif entry.ends_with(".tres"):
			assert_object(ResourceLoader.load(path)).override_failure_message(path).is_not_null()


func test_content_ids_resolve() -> void:
	var catalog := Catalog.load_default()
	var balance := catalog.balance
	var family_ids := balance.families.map(func(family: FamilyData) -> StringName: return family.id)
	var rarity_ids := catalog.banner.rates.keys()
	assert_bool(rarity_ids.has(catalog.banner.pity_rarity)).is_true()
	for rarity: StringName in rarity_ids:
		var members := catalog.banner.pool.filter(
			func(t: TroopData) -> bool: return t.rarity == rarity
		)
		assert_array(members).is_not_empty()
	for troop: TroopData in catalog.troops.values():
		assert_bool(rarity_ids.has(troop.rarity)).is_true()
		for skill: SkillData in [troop.basic, troop.skill_1, troop.skill_2, troop.passive]:
			_check_condition_family(skill.trigger_condition, family_ids)
			for effect in skill.effects:
				_check_condition_family(effect.condition, family_ids)
				_check_condition_family(effect.bonus_condition, family_ids)
	for element: StringName in balance.element_chart:
		for opponent: StringName in balance.element_chart[element]:
			assert_bool(balance.element_chart.has(opponent)).is_true()
	_check_troop_refs(balance.starter_team, catalog)
	_check_troop_refs(catalog.banner.pool, catalog)
	var stage_ids := {}
	for stage in catalog.stages:
		assert_bool(stage.id != &"" and not stage_ids.has(stage.id)).is_true()
		stage_ids[stage.id] = true
		_check_troop_refs(stage.enemies, catalog)
		_check_troop_refs(stage.reference_team, catalog)
		if stage.boss_troop:
			assert_object(catalog.troops.get(stage.boss_troop.id)).is_same(stage.boss_troop)
		for piece in stage.gear_drops:
			assert_object(catalog.gear.get(piece.id)).is_same(piece)
		if stage.omen:
			_check_condition_family(stage.omen.condition, family_ids)
			if stage.omen.passive:
				_check_condition_family(stage.omen.passive.trigger_condition, family_ids)


func _check_condition_family(condition: ConditionData, family_ids: Array) -> void:
	if (
		condition != null
		and (
			condition.type
			not in [
				ConditionData.Type.UNIT_ELEMENT,
				ConditionData.Type.DOMAIN_ACTIVE,
				ConditionData.Type.ALLY_DOMAIN_ACTIVE,
				ConditionData.Type.BEAST_ALIVE,
			]
		)
	):
		assert_bool(family_ids.has(condition.family)).is_true()


func _check_troop_refs(troops: Array[TroopData], catalog: Catalog) -> void:
	for troop in troops:
		if troop:
			assert_object(catalog.troops.get(troop.id)).is_same(troop)


## 7 per family (5 for Prism and Anima), plus Chapter 2–3 bosses.
func test_roster_has_5_troops_per_family_with_full_kits() -> void:
	var troops := Catalog.load_dir("res://data/troops/")
	assert_int(troops.size()).is_equal(82)
	# Chapter 1 bosses are each family's fifth troop; later chapters add extra bosses.
	var extra_bosses := {}
	for chapter in Catalog.load_default().chapters.slice(1):
		for stage in chapter.stages:
			if stage.boss_troop:
				extra_bosses[stage.boss_troop.family] = (
					extra_bosses.get(stage.boss_troop.family, 0) + 1
				)
	var balance: BalanceData = load("res://data/balance.tres")
	assert_int(balance.families.size()).is_equal(11)
	var ids := {}
	for family in balance.families:
		var members := troops.filter(func(t: TroopData) -> bool: return t.family == family.id)
		var base_count := 5 if family.id in [&"prism_wardens", &"anima"] else 7
		assert_int(members.size()).is_equal(base_count + extra_bosses.get(family.id, 0))
	for troop: TroopData in troops:
		ids[troop.id] = true
		assert_object(troop.skill_1).is_not_null()
		assert_object(troop.skill_2).is_not_null()
		assert_object(troop.basic).is_not_null()
		assert_object(troop.passive).is_not_null()
		assert_int(troop.passive.trigger).is_not_equal(SkillData.Trigger.NONE)
		assert_bool(balance.element_chart.has(troop.element)).is_true()
	assert_int(ids.size()).is_equal(82)


## Element counts stay within 1 of each other (later bosses fill in the elements).
func test_every_element_has_about_equal_troops() -> void:
	var counts := {}
	for troop: TroopData in Catalog.load_dir("res://data/troops/"):
		counts[troop.element] = counts.get(troop.element, 0) + 1
	assert_int(counts.size()).is_equal(5)
	assert_int(counts.values().max() - counts.values().min()).is_less_equal(1)


func test_every_family_has_palette_color_and_icon() -> void:
	for family: FamilyData in Catalog.load_default().balance.families:
		(
			assert_bool(Palette.FAMILIES.has(family.id))
			. override_failure_message(str(family.id))
			. is_true()
		)
		(
			assert_bool(GameIcon.KINDS.has(family.id))
			. override_failure_message(str(family.id))
			. is_true()
		)


func test_gear_is_4_tiers_by_3_slots() -> void:
	var gear := Catalog.load_dir("res://data/gear/")
	assert_int(gear.size()).is_equal(12)
	var seen := {}
	for piece: GearData in gear:
		seen["%s_%d" % [piece.slot, piece.tier]] = true
	assert_int(seen.size()).is_equal(12)


func test_every_chapter_has_10_stages_with_bosses_on_4_7_10() -> void:
	var catalog := Catalog.load_default()
	assert_int(catalog.chapters.size()).is_equal(FINAL_LEVELS.size())
	var last_level := 0
	for c in catalog.chapters.size():
		assert_str(String(catalog.chapters[c].id)).is_equal("chapter_%d" % (c + 1))
		last_level = _check_chapter(catalog.chapters[c], last_level, FINAL_LEVELS[c])
	assert_int(catalog.spire.floors_per_arena).is_greater(0)


## Levels keep rising across chapters. Returns the chapter's last level.
func _check_chapter(chapter: ChapterData, last_level: int, final_level: int) -> int:
	assert_int(chapter.stages.size()).is_equal(10)
	for i in chapter.stages.size():
		var stage := chapter.stages[i]
		var is_boss_stage := (i + 1) in BOSS_STAGES
		assert_bool(stage.is_boss).is_equal(is_boss_stage)
		assert_bool(stage.boss_troop != null).is_equal(is_boss_stage)
		if is_boss_stage:
			assert_array(stage.enemies).contains([stage.boss_troop])
		assert_int(stage.level).is_greater(last_level)
		last_level = stage.level
		assert_int(stage.enemies.size()).is_equal(4)
		assert_int(stage.reference_team.size()).is_equal(4)
		assert_array(stage.gear_drops).is_not_empty()
	assert_int(chapter.stages[-1].level).is_equal(final_level)
	return last_level


## Omens are Chapter 2's identity and elite affixes Chapter 3's.
func test_omens_only_in_chapter_2_and_affixes_only_in_chapter_3() -> void:
	var catalog := Catalog.load_default()
	for c in catalog.chapters.size():
		for stage in catalog.chapters[c].stages:
			var message := str(stage.id)
			var elites := stage.affixes.filter(func(a: AffixData) -> bool: return a != null)
			assert_int(stage.affixes.size()).override_failure_message(message).is_less_equal(4)
			if c == 1:
				assert_object(stage.omen).override_failure_message(message).is_not_null()
				assert_str(SkillText.omen(stage.omen)).is_not_empty()
			else:
				assert_object(stage.omen).override_failure_message(message).is_null()
			if c == 2:
				assert_array(elites).override_failure_message(message).is_not_empty()
				for affix: AffixData in elites:
					assert_str(SkillText.affix(affix)).is_not_empty()
			else:
				assert_array(elites).override_failure_message(message).is_empty()


## Tier 4 drops from Chapter 2 bosses and from every stage from Chapter 3 on.
func test_tier_4_gear_drops_from_chapter_2_bosses_and_chapter_3_on() -> void:
	var catalog := Catalog.load_default()
	for c in catalog.chapters.size():
		for stage in catalog.chapters[c].stages:
			var tier_4 := stage.gear_drops.any(func(p: GearData) -> bool: return p.tier == 4)
			if c >= 2:
				assert_bool(tier_4).override_failure_message(str(stage.id)).is_true()
			elif tier_4:
				assert_bool(stage.is_boss and c == 1).is_true()


func test_reference_teams_have_no_legendaries() -> void:
	for stage in Catalog.load_default().stages:
		for troop in stage.reference_team:
			if troop:
				assert_str(troop.rarity).is_not_equal(&"legendary")


func test_stage_1_reference_team_is_the_3_commons() -> void:
	var stage: StageData = load(CHAPTER).stages[0]
	var members := stage.reference_team.filter(func(t: TroopData) -> bool: return t != null)
	assert_int(members.size()).is_equal(3)
	var families := {}
	for troop: TroopData in members:
		assert_str(troop.rarity).is_equal(&"common")
		families[troop.family] = true
	assert_int(families.size()).is_equal(3)


func test_troop_names_follow_the_archetype_rule() -> void:
	var catalog := Catalog.load_default()
	var tags := {}
	for family: FamilyData in catalog.balance.families:
		assert_bool(family.name_tag != "" and not family.name_tag.contains(" ")).is_true()
		tags[family.id] = family.name_tag
	for troop: TroopData in catalog.troops.values():
		var words := troop.display_name.split(" ", false)
		(
			assert_bool(words.size() <= 3 and words[0] == tags[troop.family])
			. override_failure_message(troop.display_name)
			. is_true()
		)


func test_every_troop_has_a_known_role() -> void:
	for troop: TroopData in Catalog.load_default().troops.values():
		(
			assert_bool(TroopData.ROLES.has(troop.role))
			. override_failure_message(troop.display_name)
			. is_true()
		)


func test_every_skill_has_a_description() -> void:
	for troop: TroopData in Catalog.load_default().troops.values():
		for skill: SkillData in [troop.skill_1, troop.skill_2, troop.passive]:
			assert_str(SkillText.describe(skill)).is_not_empty()
	var ihara: TroopData = Catalog.load_default().troops[&"ihara"]
	assert_str(SkillText.describe(ihara.skill_2)).is_equal(
		"The front enemy: deal 200% ATK damage, 50% chance: Stun for 1 turn."
	)
	assert_str(SkillText.describe(ihara.skill_1)).is_equal("All allies: +25% ATK for 2 turns.")


func test_every_troop_has_card_art_and_a_frame() -> void:
	var portraits := {}
	var troops := Catalog.load_default().troops.values()
	troops.append_array(Catalog.load_dir("res://data/beasts/"))
	for troop: TroopData in troops:
		assert_object(troop.art).override_failure_message(str(troop.id)).is_not_null()
		assert_bool(portraits.has(troop.art)).override_failure_message(str(troop.id)).is_false()
		portraits[troop.art] = true
		# Higher-resolution illustrations must still fit the 142 × 104 card window.
		var size := troop.art.get_size()
		assert_float(size.x * 104).override_failure_message(str(troop.id)).is_equal(size.y * 142)
		var frame := "res://assets/cards/frames/%s.svg" % troop.rarity
		assert_bool(ResourceLoader.exists(frame)).override_failure_message(frame).is_true()


func test_every_gear_piece_drops_somewhere() -> void:
	var catalog := Catalog.load_default()
	for id: StringName in catalog.gear:
		var sources := catalog.gear_sources(id)
		assert_array(sources).is_not_empty()
		for stage in sources:
			(
				assert_bool(stage.gear_drops.any(func(p: GearData) -> bool: return p.id == id))
				. is_true()
			)


func test_every_status_and_family_bonus_has_index_text() -> void:
	assert_int(SkillText.STATUS_INFO.size()).is_equal(EffectData.Status.size())
	for family: FamilyData in Catalog.load_default().balance.families:
		for bonus in family.bonuses:
			assert_str(SkillText.family_bonus(bonus)).is_not_empty()
	var bonus := FamilyBonus.new()
	bonus.type = FamilyBonus.Type.ATK_PCT
	bonus.value = 0.1
	assert_str(SkillText.family_bonus(bonus)).is_equal("+10% ATK")


func test_every_summoner_calls_two_beasts_of_its_element() -> void:
	var called := {}
	for troop: TroopData in Catalog.load_default().troops.values():
		if not troop.summons_beasts():
			continue
		assert_int(troop.skill_1.beasts.size()).is_equal(2)
		for beast in troop.skill_1.beasts:
			called[beast.id] = true
			assert_str(beast.element).is_equal(troop.element)
			assert_str(beast.display_name).starts_with("Anima Beast ")
			assert_str(SkillText.describe(beast.basic)).is_not_empty()
	assert_int(called.size()).is_equal(10)
