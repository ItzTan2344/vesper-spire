class_name Catalog
extends RefCounted
## All game content, looked up by id.

const CHAPTERS: Array[String] = [
	"res://data/stages/chapter_1.tres",
	"res://data/stages/chapter_2.tres",
	"res://data/stages/chapter_3.tres",
]

var balance: BalanceData
var banner: BannerData
var spire: SpireData
## Every Spire Ascent boon, by id.
var boons: Array[BoonData] = []
## Every daily mission, by id.
var missions: Array[MissionData] = []
## In play order.
var chapters: Array[ChapterData] = []
## Every chapter's stages in play order. Unlocks run along this list.
var stages: Array[StageData] = []
## Troop id -> TroopData.
var troops := {}
## Gear id -> GearData.
var gear := {}


static func load_default() -> Catalog:
	var result := Catalog.new()
	result.balance = load("res://data/balance.tres")
	result.banner = load("res://data/banners/standard.tres")
	result.spire = load("res://data/spire.tres")
	for path in CHAPTERS:
		var chapter: ChapterData = load(path)
		result.chapters.append(chapter)
		result.stages.append_array(chapter.stages)
	for troop: TroopData in _load_dir("res://data/troops/"):
		result.troops[troop.id] = troop
	for boon: BoonData in _load_dir("res://data/boons/"):
		result.boons.append(boon)
	result.boons.sort_custom(
		func(a: BoonData, b: BoonData) -> bool: return String(a.id) < String(b.id)
	)
	for mission: MissionData in _load_dir("res://data/missions/"):
		result.missions.append(mission)
	result.missions.sort_custom(
		func(a: MissionData, b: MissionData) -> bool: return String(a.id) < String(b.id)
	)
	for piece: GearData in _load_dir("res://data/gear/"):
		result.gear[piece.id] = piece
	return result


## The chapter holding `stage`, or null for a stage outside the campaign. Spire floors borrow a
## chapter's arena, changing every five floors.
func chapter_of(stage: StageData) -> ChapterData:
	if stage.spire_floor:
		@warning_ignore("integer_division")
		return chapters[((stage.spire_floor - 1) / 5) % chapters.size()]
	for chapter in chapters:
		if stage in chapter.stages:
			return chapter
	return null


## The stages that drop gear `id`, in play order.
func gear_sources(id: StringName) -> Array[StageData]:
	var result: Array[StageData] = []
	for stage in stages:
		if stage.gear_drops.any(func(piece: GearData) -> bool: return piece.id == id):
			result.append(stage)
	return result


static func _load_dir(path: String) -> Array:
	var result := []
	for file in ResourceLoader.list_directory(path):
		if file.ends_with(".tres"):
			result.append(load(path + file))
	return result
