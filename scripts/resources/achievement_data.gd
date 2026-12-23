class_name AchievementData
extends Resource
## One lifetime achievement: reach `goal` on a tracked `stat`. A badge only, with no reward.

enum Stat {
	BATTLES_WON,
	SUMMONS,
	TROOPS_OWNED,
	STAGES_CLEARED,
	STARS,
	TOP_LEVEL,
	GEAR_OWNED,
	SPIRE_BEST,
	ASCENT_BEST,
	DUEL_RATING,
	FAMILIES_COMPLETE,
	LEGENDARIES_OWNED,
	TRIAL_RECORD,
	MEDALS,
}

@export var id: StringName
@export var display_name: String
@export var description: String
@export var stat: Stat
## 0 means "all of them" for TROOPS_OWNED, STAGES_CLEARED and MEDALS, so new content raises it.
@export var goal := 1
## A `GameIcon` kind for the badge.
@export var icon: StringName = &"star"
