class_name StorySceneData
extends Resource
## A short dialogue that plays once around a campaign stage and stays readable in the Chronicle.

@export var id: StringName
@export var display_name: String
## The campaign stage it belongs to.
@export var stage_id: StringName
## False: plays before the stage's fight. True: plays after winning it.
@export var after: bool
@export var lines: Array[StoryLineData] = []
