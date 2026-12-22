class_name ChapterData
extends Resource
## An ordered list of stages, plus the look of its battle arena.

@export var id: StringName
@export var display_name: String
@export var stages: Array[StageData] = []

@export_group("Arena")
## Scenery on the horizon. Empty uses the moon gate.
@export var arena_scenery: Texture2D
## The ground under the troops.
@export_enum("Stone dais", "Pier deck", "Stone circle", "Star-glass") var arena_floor_style := 0
## Sky gradient and the glow that tints fog and floor lines.
@export var arena_top := Color(0.07, 0.08, 0.16)
@export var arena_bottom := Color(0.03, 0.035, 0.07)
@export var arena_glow := Color("4a3a8c")
@export var arena_floor := Color(0.09, 0.08, 0.14)
## The skyline on the horizon. Height is a fraction of the screen; 0 hides it.
@export var arena_ridge := Color(0.05, 0.05, 0.1)
@export_range(0.0, 0.4) var arena_ridge_height := 0.0
## 0 gives rolling hills, 1 gives sharp spires.
@export_range(0.0, 1.0) var arena_ridge_sharpness := 0.5
## Peaks across the screen.
@export_range(1.0, 30.0) var arena_ridge_scale := 6.0
