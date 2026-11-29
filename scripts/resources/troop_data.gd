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
## Portrait for the card art window (284x208). Cards fall back to a monogram without it.
@export var art: Texture2D
@export var base_stats: StatBlock
@export var skill_1: SkillData
@export var skill_2: SkillData
@export var basic: SkillData
@export var passive: SkillData
