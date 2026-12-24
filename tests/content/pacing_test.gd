extends GdUnitTestSuite

const Batch := preload("res://tools/stages/batch.gd")
const H := preload("res://tests/meta/meta_helpers.gd")
const ACCOUNTS := 24
const MAX_ATTEMPTS := 50
const FARM_ATTEMPTS := 12
## Stage wins an account plays before it stops for the day. Shards are limited per day.
const WINS_PER_DAY := 20


func test_fresh_accounts_clear_every_chapter_at_target_pace() -> void:
	var catalog := Catalog.load_default()
	var totals: Array[int] = []
	totals.resize(catalog.stages.size())
	totals.fill(0)
	var results := play_accounts(catalog, ACCOUNTS, catalog.stages.size())
	for account in ACCOUNTS:
		var clears: Array = results[account]
		for index in catalog.stages.size():
			var repeats: int = clears[index]
			(
				assert_int(repeats)
				. override_failure_message("Account %d stalled at stage %d" % [account, index + 1])
				. is_greater_equal(0)
			)
			if repeats < 0:
				return
			totals[index] += repeats

	# Each chapter is checked on its own. Stage 1-1 is skipped: there is nothing to farm before it.
	var start := 0
	for chapter in catalog.chapters:
		var boss_means: Array[float] = []
		var normal_means: Array[float] = []
		for index in range(maxi(start, 1), start + chapter.stages.size()):
			var stage := catalog.stages[index]
			var mean := float(totals[index]) / ACCOUNTS
			var message := "%s: %.2f mean repeat clears" % [stage.id, mean]
			print(message)
			assert_float(mean).override_failure_message(message).is_between(1.5, 9.0)
			if stage.is_boss:
				boss_means.append(mean)
			else:
				normal_means.append(mean)
		var all_means: Array[float] = boss_means + normal_means
		var overall := _mean(all_means)
		var summary := "%s mean: %.2f repeat clears" % [chapter.id, overall]
		print(summary)
		assert_float(overall).override_failure_message(summary).is_between(3.0, 8.0)
		assert_float(_mean(boss_means)).is_greater_equal(_mean(normal_means))
		start += chapter.stages.size()


static func _mean(values: Array[float]) -> float:
	var sum := 0.0
	for value in values:
		sum += value
	return sum / values.size()


## Each account owns its save and RNG streams. Only the completed rows are aggregated.
static func play_accounts(catalog: Catalog, count: int, stages: int) -> Array:
	return Batch.map_indices(count, _play_account.bind(catalog, stages))


static func _play_account(account: int, catalog: Catalog, stages: int) -> Array[int]:
	var save := H.new_save(catalog)
	var reward_rng := H.rng(account)
	var clears: Array[int] = []
	for index in stages:
		var repeats := clear_stage(save, catalog, index, H.rng(account * 100 + index), reward_rng)
		clears.append(repeats)
		if repeats < 0:
			break
	return clears


static func clear_stage(
	save: PlayerSave,
	catalog: Catalog,
	index: int,
	battle_rng: RandomNumberGenerator,
	reward_rng: RandomNumberGenerator,
	max_attempts := MAX_ATTEMPTS
) -> int:
	var stage := catalog.stages[index]
	var foes := StageFlow.enemy_team(stage, catalog.balance)
	var repeats := 0
	prepare_team(save, catalog, reward_rng)
	for _attempt in max_attempts:
		var team := StageFlow.player_team(save, catalog)
		if StageFlow.simulate(save, stage, catalog, battle_rng.randi(), team, foes):
			StageFlow.resolve(save, stage, true, catalog, reward_rng)
			return repeats
		if index == 0:
			continue
		var farm := catalog.stages[index - 1]
		if not repeat_clear(save, farm, catalog, battle_rng, reward_rng, team):
			break
		repeats += 1
	return -1


static func repeat_clear(
	save: PlayerSave,
	stage: StageData,
	catalog: Catalog,
	battle_rng: RandomNumberGenerator,
	reward_rng: RandomNumberGenerator,
	team: Array[TroopData]
) -> bool:
	# If a new lineup can't reliably replay the latest clear, farm an earlier stage.
	var last_cleared := catalog.stages.find(stage)
	for index in range(last_cleared, -1, -1):
		var farm := catalog.stages[index]
		var foes := StageFlow.enemy_team(farm, catalog.balance)
		for _attempt in FARM_ATTEMPTS:
			if StageFlow.simulate(save, farm, catalog, battle_rng.randi(), team, foes):
				StageFlow.resolve(save, farm, true, catalog, reward_rng)
				end_day_if_done(save, catalog)
				prepare_team(save, catalog, reward_rng)
				return true
	return false


## After WINS_PER_DAY wins, collects the finished daily missions and starts the next day.
static func end_day_if_done(save: PlayerSave, catalog: Catalog) -> void:
	if save.battles_won - save.daily_base.get("WIN_BATTLES", 0) < WINS_PER_DAY:
		return
	Missions.claim_all(save, catalog, save.daily_day)
	Missions.sync(save, save.daily_day + 1)


static func prepare_team(save: PlayerSave, catalog: Catalog, rng: RandomNumberGenerator) -> void:
	while save.crystals >= catalog.banner.cost:
		Summon.pull(save, catalog, 1, rng)

	var ids := StageFlow.place_team(save, StageFlow.ranked_troops(save, catalog), catalog)

	var balance := catalog.balance
	for id: StringName in ids:
		while Upgrades.star_up(save, id, balance):
			pass
	var leveling := true
	while leveling:
		leveling = false
		for id: StringName in ids:
			if Upgrades.level_up(save, id, balance):
				leveling = true
	for id: StringName in ids:
		for skill in 2:
			Upgrades.skill_up(save, id, skill, catalog)

	for uid: int in save.gear:
		var piece: GearData = catalog.gear[save.gear[uid]]
		if save.gear_owner(uid) in ids:
			continue
		for id: StringName in ids:
			var worn: int = save.troops[id].gear.get(piece.slot, 0)
			if not worn or catalog.gear[save.gear[worn]].tier < piece.tier:
				Upgrades.equip(save, id, uid, catalog)
				break
