class_name TeamSuggestion
extends RefCounted
## The "Suggest Team" flow shared by previews and results: simulate an owned team for a
## stage, show it next to the current one, and apply it if the player agrees.


## `on_done` runs after closing. `retry` starts a rematch after the confirmed team is saved.
static func offer(
	parent: Node, stage: StageData, on_done := Callable(), retry := Callable()
) -> ConfirmationDialog:
	var save := GameState.save
	var catalog := GameState.catalog
	var result := TeamAdvisor.suggest(save, stage, catalog)
	var ids: Array = result.team
	var dialog := ConfirmationDialog.new()
	dialog.name = "TeamSuggestion"
	var rematch := retry.is_valid()
	dialog.title = "Rematch · %s" % stage.display_name if rematch else "Suggested team"
	dialog.min_size = Vector2i(520, 0)
	var suggested: Array[StringName] = []
	suggested.assign(ids)
	suggested.resize(PlayerSave.TEAM_SIZE)
	var same := suggested == save.team
	var worse: bool = rematch and result.chance < result.current
	var names := PackedStringArray()
	for slot in ids.size():
		var name: String = catalog.troops[ids[slot]].display_name
		names.append("%s   %s" % [Screen.SLOT_NAMES[slot], name] if rematch else name)
	var text := (
		"%s\n\n%s: %d%% (now %d%%)"
		% [
			("\n" if rematch else "  ›  ").join(names),
			"Estimated win chance" if rematch else "Win chance",
			roundi(result.chance * 100),
			roundi(result.current * 100),
		]
	)
	if ids.is_empty():
		text = "You don't own any troops yet."
	elif same:
		text = "Your team is already the best found.\n\n" + text
	elif worse:
		text = "Your current team had better odds in the estimate.\n\n" + text
	elif rematch and suggested[0] != save.team[0]:
		text += (
			"\n\n%s takes Front, where enemies normally attack first."
			% [catalog.troops[suggested[0]].display_name]
		)
	dialog.dialog_text = text
	dialog.ok_button_text = "Use team & retry" if rematch else "Use this team"
	dialog.get_ok_button().disabled = ids.is_empty() or same or worse
	dialog.confirmed.connect(
		func() -> void:
			StageFlow.place_team(save, ids, catalog)
			GameState.commit()
			if rematch:
				retry.call_deferred()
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
