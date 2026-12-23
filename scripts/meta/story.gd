class_name Story
extends RefCounted
## Which campaign story scenes are due, readable and seen. Pure apart from the save.


## The unseen scene to play before (or after) `stage`, or null.
static func due(
	save: PlayerSave, stage: StageData, after: bool, catalog: Catalog
) -> StorySceneData:
	if not stage:
		return null
	for scene in catalog.story:
		if scene.stage_id == stage.id and scene.after == after:
			var waiting := not is_seen(save, scene) and is_open(save, scene, catalog)
			return scene if waiting else null
	return null


## Readable once its stage is reached, or cleared for a scene set after the fight.
static func is_open(save: PlayerSave, scene: StorySceneData, catalog: Catalog) -> bool:
	if scene.after:
		return save.cleared.has(scene.stage_id)
	for index in catalog.stages.size():
		if catalog.stages[index].id == scene.stage_id:
			return StageFlow.is_unlocked(save, catalog.stages, index)
	return false


static func is_seen(save: PlayerSave, scene: StorySceneData) -> bool:
	return save.story_seen.has(String(scene.id))


## Returns false if it was already seen.
static func mark_seen(save: PlayerSave, scene: StorySceneData) -> bool:
	if is_seen(save, scene):
		return false
	save.story_seen.append(String(scene.id))
	return true
