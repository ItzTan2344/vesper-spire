extends RefCounted
## Shared setup and UI lookups for scene tests. Preload it as `H`.


## Points GameState at a throwaway save at `path` and starts a new game there.
static func use_test_save(path: String) -> void:
	GameState.save_path = path
	GameState.new_game()


## Deletes the test save and puts GameState back on the real save (or a blank one).
static func restore_save(path: String) -> void:
	DirAccess.remove_absolute(path)
	GameState.save_path = GameState.SAVE_PATH
	if not GameState.load_game():
		GameState.save = PlayerSave.new()


static func buttons(node: Node) -> Array[Button]:
	var result: Array[Button] = []
	result.assign(node.find_children("*", "Button", true, false))
	return result


## The first button whose text is exactly `caption`, or null.
static func button(node: Node, caption: String) -> Button:
	for candidate in buttons(node):
		if candidate.text == caption:
			return candidate
	return null


## The first button whose text starts with `prefix`, or null.
static func button_starting(node: Node, prefix: String) -> Button:
	for candidate in buttons(node):
		if candidate.text.begins_with(prefix):
			return candidate
	return null


## Every Label's text under `node`, one per line.
static func labels(node: Node) -> String:
	var texts := PackedStringArray()
	for found: Label in node.find_children("*", "Label", true, false):
		texts.append(found.text)
	return "\n".join(texts)


## The captions of every `Screen.chip_panel` under `root`.
static func chip_texts(root: Node) -> Array[String]:
	var texts: Array[String] = []
	for chip in root.find_children("*", "PanelContainer", true, false):
		if chip.has_meta(&"label"):
			texts.append((chip.get_meta(&"label") as Label).text)
	return texts
