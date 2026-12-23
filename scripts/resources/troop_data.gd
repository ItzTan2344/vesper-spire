class_name TroopData
extends Resource
## A troop's static definition. Owned progress (level, stars, gear) lives in GameState.

## Weakest first.
const RARITIES: Array[StringName] = [&"common", &"rare", &"epic", &"legendary"]
const ROLES: Array[StringName] = [&"tank", &"attacker", &"support", &"healer", &"controller"]

@export var id: StringName
@export var display_name: String
@export var family: StringName
@export var element: StringName
@export var rarity: StringName
## One of ROLES. A label for now; it changes nothing in battle.
@export var role: StringName
## Path to the portrait texture for lazy loading (284x208).
@export_file("*.svg", "*.png") var art_path: String = ""
@export var base_stats: StatBlock
@export var skill_1: SkillData
@export var skill_2: SkillData
@export var basic: SkillData
@export var passive: SkillData

## Portrait for the card art window (284x208). Loaded lazily from `art_path` on first read.
var art: Texture2D:
	get:
		if not _art_loaded:
			_art_loaded = true
			if not art_path.is_empty():
				_art = load(art_path)
		return _art
	set(value):
		_art = value
		_art_loaded = true
var _art: Texture2D
var _art_loaded := false


func summons_beasts() -> bool:
	return skill_1 != null and not skill_1.beasts.is_empty()
