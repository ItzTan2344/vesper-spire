class_name TeamSuggestion
extends RefCounted
## The "Suggest Team" flow shared by Stages and the Spire: simulate the best owned team for a
## stage, show it next to the current one, and apply it if the player agrees.


## Opens a confirm dialog under `parent`. `on_done` runs after the dialog closes, applied or not.
static func offer(parent: Node, stage: StageData, on_done := Callable()) -> ConfirmationDialog:
	var save := GameState.save
	var catalog := GameState.catalog
	var result := TeamAdvisor.suggest(save, stage, catalog)
	var ids: Array = result.team
	var dialog := ConfirmationDialog.new()
	dialog.name = "TeamSuggestion"
	dialog.title = "Suggested team"
	dialog.min_size = Vector2i(520, 0)
	var fielded: Array = save.team.filter(func(id: StringName) -> bool: return id != &"")
	var same := ids.size() == fielded.size() and ids.all(fielded.has)
	var names := PackedStringArray()
	for id: StringName in ids:
		names.append(catalog.troops[id].display_name)
	var text := (
		"%s\n\nWin chance: %d%% (now %d%%)"
		% ["  ›  ".join(names), roundi(result.chance * 100), roundi(result.current * 100)]
	)
	if ids.is_empty():
		text = "You don't own any troops yet."
	elif same:
		text = "Your team is already the best found.\n\n" + text
	dialog.dialog_text = text
	dialog.ok_button_text = "Use this team"
	dialog.get_ok_button().disabled = ids.is_empty() or same
	dialog.confirmed.connect(
		func() -> void:
			StageFlow.place_team(save, ids, catalog)
			GameState.commit()
	)
	dialog.visibility_changed.connect(
		func() -> void:
			if not dialog.visible:
				dialog.queue_free.call_deferred()
				if on_done.is_valid():
					on_done.call_deferred()
	)
	parent.add_child(dialog)
	dialog.popup_centered()
	return dialog
