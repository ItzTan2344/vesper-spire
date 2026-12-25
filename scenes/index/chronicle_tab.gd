class_name IndexChronicleTab
extends RefCounted
## Builds the Index screen's Chronicle tab: every campaign story scene, readable once reached.


static func build(parent: Control) -> void:
	var save := GameState.save
	var catalog := GameState.catalog
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for chapter in catalog.chapters:
		list.add_child(Screen.heading(chapter.display_name, 24))
		var pages := GridContainer.new()
		pages.columns = 2
		pages.add_theme_constant_override("h_separation", 56)
		pages.add_theme_constant_override("v_separation", 8)
		list.add_child(pages)
		for scene in catalog.story:
			for stage in chapter.stages:
				if stage.id == scene.stage_id:
					pages.add_child(_row(parent, scene, stage, save, catalog))


static func _row(
	host: Control, scene: StorySceneData, stage: StageData, save: PlayerSave, catalog: Catalog
) -> Control:
	var open := Story.is_open(save, scene, catalog)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(
		Screen.label(
			scene.display_name if open else "???", 20, Palette.TEXT if open else Palette.MUTED
		)
	)
	var place := "%s %s" % ["After" if scene.after else "Before", stage.display_name]
	info.add_child(Screen.label(place, 14, Palette.MUTED))
	if open and not Story.is_seen(save, scene):
		var fresh := Screen.chip_panel(&"star", "New", 14, Palette.GOLD)
		fresh.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(fresh)
	var text := "Read"
	if not open:
		text = "Not cleared" if scene.after else "Not reached"
	var read := Screen.button(text, StoryPlayer.open.bind(host, scene), not open)
	read.name = "Read_%s" % scene.id
	read.custom_minimum_size = Vector2(130, 42)
	row.add_child(read)
	var card := Screen.panel(row)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return card
