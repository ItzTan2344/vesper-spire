class_name Catalog
extends RefCounted
## All game content, looked up by id.

## Chapters are the `chapter_<n>.tres` files here, played in order of `<n>`.
const CHAPTER_DIR := "res://data/stages/"

var balance: BalanceData
## The Standard Banner.
var banner: BannerData
## Every banner, Standard first, then the rest by id.
var banners: Array[BannerData] = []
var spire: SpireData
## Every Spire Ascent boon, by id.
var boons: Array[BoonData] = []
## Every battle order, by id.
var orders: Array[OrderData] = []
## Every daily mission, by id.
var missions: Array[MissionData] = []
## Every achievement, grouped by stat, then by goal.
var achievements: Array[AchievementData] = []
## In play order.
var chapters: Array[ChapterData] = []
## Every chapter's stages in play order. Unlocks run along this list.
var stages: Array[StageData] = []
## Stage medals, shared ones first.
var medals: Array[MedalData] = []
## Campaign story scenes, in reading order.
var story: Array[StorySceneData] = []
## Troop id -> TroopData.
var troops := {}
## Gear id -> GearData.
var gear := {}
## Omen id -> OmenData.
var omens := {}
## Affix id -> AffixData.
var affixes := {}


static func load_default() -> Catalog:
	var result := Catalog.new()
	result.balance = load("res://data/balance.tres")
	result.banner = load("res://data/banners/standard.tres")
	result.spire = load("res://data/spire.tres")
	result.banners.append(result.banner)
	var others: Array[BannerData] = []
	for other: BannerData in load_dir("res://data/banners/"):
		if other.id != result.banner.id:
			others.append(other)
	others.sort_custom(
		func(a: BannerData, b: BannerData) -> bool: return String(a.id) < String(b.id)
	)
	result.banners.append_array(others)
	for chapter: ChapterData in load_dir(CHAPTER_DIR, "chapter_"):
		result.chapters.append(chapter)
		result.stages.append_array(chapter.stages)
	for medal: MedalData in load_dir("res://data/medals/"):
		result.medals.append(medal)
	for scene: StorySceneData in load_dir("res://data/story/"):
		result.story.append(scene)
	for troop: TroopData in load_dir("res://data/troops/"):
		result.troops[troop.id] = troop
	for boon: BoonData in load_dir("res://data/boons/"):
		result.boons.append(boon)
	result.boons.sort_custom(
		func(a: BoonData, b: BoonData) -> bool: return String(a.id) < String(b.id)
	)
	for order: OrderData in load_dir("res://data/orders/"):
		result.orders.append(order)
	for mission: MissionData in load_dir("res://data/missions/"):
		result.missions.append(mission)
	result.missions.sort_custom(
		func(a: MissionData, b: MissionData) -> bool: return String(a.id) < String(b.id)
	)
	for achievement: AchievementData in load_dir("res://data/achievements/"):
		result.achievements.append(achievement)
	result.achievements.sort_custom(
		func(a: AchievementData, b: AchievementData) -> bool:
			if a.stat != b.stat:
				return a.stat < b.stat
			return Achievements.goal(result, a) < Achievements.goal(result, b)
	)
	for piece: GearData in load_dir("res://data/gear/"):
		result.gear[piece.id] = piece
	for omen: OmenData in load_dir("res://data/omens/"):
		result.omens[omen.id] = omen
	for affix: AffixData in load_dir("res://data/affixes/"):
		result.affixes[affix.id] = affix
	return result


## The chapter holding `stage`, or null for a stage outside the campaign. Spire floors borrow a
## chapter's arena, changing every `SpireData.floors_per_arena` floors.
func chapter_of(stage: StageData) -> ChapterData:
	if stage.spire_floor:
		@warning_ignore("integer_division")
		return chapters[((stage.spire_floor - 1) / spire.floors_per_arena) % chapters.size()]
	for chapter in chapters:
		if stage in chapter.stages:
			return chapter
	return null


## The battle order with this id, or null.
func order(id: StringName) -> OrderData:
	for data in orders:
		if data.id == id:
			return data
	return null


## The stages that drop gear `id`, in play order.
func gear_sources(id: StringName) -> Array[StageData]:
	var result: Array[StageData] = []
	for stage in stages:
		if stage.gear_drops.any(func(piece: GearData) -> bool: return piece.id == id):
			result.append(stage)
	return result


## Every `.tres` in `path` whose file name starts with `prefix`, in natural file-name order.
static func load_dir(path: String, prefix := "") -> Array:
	var files := Array(ResourceLoader.list_directory(path)).filter(
		func(file: String) -> bool: return file.begins_with(prefix) and file.ends_with(".tres")
	)
	files.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return files.map(func(file: String) -> Resource: return load(path + file))
