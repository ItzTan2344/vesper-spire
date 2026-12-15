extends SceneTree
## Headless UI layout & integrity auditor for tools/ui_audit.py.
## Loads game screens at one or more viewport sizes without opening a window and checks
## viewport bounds, button overlaps, minimum-size squeezes, and visible layout geometry.
## Args after --: <screens_csv> <sizes_csv> <dump_flag:0|1>

const SCREENS := {
	"hub": "res://scenes/hub/hub.tscn",
	"stages": "res://scenes/stages/stages.tscn",
	"summon": "res://scenes/summon/summon.tscn",
	"team": "res://scenes/team/team.tscn",
	"troops": "res://scenes/troops/troops.tscn",
	"index": "res://scenes/index/index.tscn",
	"missions": "res://scenes/missions/missions.tscn",
	"settings": "res://scenes/settings/settings.tscn",
	"spire": "res://scenes/spire/spire.tscn",
	"duel": "res://scenes/duel/duel.tscn",
	"battle": "res://scenes/battle/battle.tscn",
}
const SAVE_PATH := "user://ui_audit.json"
const EPS := 2.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var screens_arg: String = args[0] if args.size() > 0 else "all"
	var sizes_arg: String = args[1] if args.size() > 1 else "1280x720,1706x720,1280x960"
	var do_dump: bool = args.size() > 2 and args[2] == "1"

	var targets := _resolve_screens(screens_arg)
	var sizes := _parse_sizes(sizes_arg)
	if targets.is_empty() or sizes.is_empty():
		print("AUDIT ERROR: invalid screens or sizes argument")
		quit(2)
		return

	_seed_save()
	var results: Array[Dictionary] = []
	var total_issues := 0

	for entry: Dictionary in targets:
		var path: String = entry["path"]
		var label: String = entry["name"]
		var packed := ResourceLoader.load(path) as PackedScene
		if packed == null:
			(
				results
				. append(
					{
						"screen": label,
						"path": path,
						"size": "",
						"issues":
						[{"kind": "load", "node": path, "detail": "failed to load scene"}],
					}
				)
			)
			total_issues += 1
			continue

		var screen: Node = packed.instantiate()
		if label == "battle":
			screen.set("battle_seed", 7)
		root.add_child(screen)
		await process_frame
		if label == "battle":
			var pause_btn := screen.get_node_or_null("%PauseButton") as BaseButton
			if pause_btn:
				pause_btn.button_pressed = true
		await process_frame

		for vp_size: Vector2i in sizes:
			root.size = vp_size
			await process_frame
			await process_frame
			var issues := _audit_screen(screen, Vector2(vp_size))
			total_issues += issues.size()
			var record := {
				"screen": label,
				"path": path,
				"size": "%dx%d" % [vp_size.x, vp_size.y],
				"issues": issues,
			}
			if do_dump:
				record["controls"] = _dump_controls(screen)
			results.append(record)

		screen.queue_free()
		await process_frame
		await process_frame

	DirAccess.remove_absolute(SAVE_PATH)
	print("JSON:" + JSON.stringify({"results": results, "issue_count": total_issues}))
	quit(100 if total_issues > 0 else 0)


func _seed_save() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = SAVE_PATH
	gs.new_game()
	var save: PlayerSave = gs.save
	var catalog: Catalog = gs.catalog
	var added := 0
	for id: StringName in catalog.troops:
		Upgrades.add_troop(save, id, catalog.balance)
		added += 1
		if added >= 12:
			break
	save.crystals = 3000
	save.gold = 25000
	save.xp_potions = 50
	for gear_id: StringName in catalog.gear:
		save.add_gear(gear_id)
	for i in mini(4, catalog.stages.size()):
		save.cleared[catalog.stages[i].id] = true
	if catalog.spire and catalog.spire.unlock_stage:
		save.cleared[catalog.spire.unlock_stage.id] = true
		save.spire_best = 10
	gs.commit()


func _resolve_screens(spec: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if spec == "all":
		for key: String in SCREENS:
			out.append({"name": key, "path": SCREENS[key]})
		return out
	for raw: String in spec.split(","):
		var token := raw.strip_edges()
		if token.is_empty():
			continue
		if SCREENS.has(token):
			out.append({"name": token, "path": SCREENS[token]})
		elif token.begins_with("res://") and token.ends_with(".tscn"):
			out.append({"name": token.get_file().get_basename(), "path": token})
		else:
			return []
	return out


func _parse_sizes(spec: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for raw: String in spec.split(","):
		var parts := raw.strip_edges().to_lower().split("x")
		if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
			return []
		var w := int(parts[0])
		var h := int(parts[1])
		if w < 320 or h < 240:
			return []
		out.append(Vector2i(w, h))
	return out


func _audit_screen(screen: Node, view: Vector2) -> Array[Dictionary]:
	var issues: Array[Dictionary] = []
	var view_rect := Rect2(Vector2.ZERO, view)
	var buttons_by_parent := {}

	var stack: Array[Array] = [[screen, false]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node: Node = item[0]
		var in_scroll: bool = item[1]
		if node is Window and node != root:
			continue
		if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
			continue
		var child_in_scroll := in_scroll or (node is ScrollContainer)
		if node is Control and node != screen:
			var ctrl := node as Control
			var rect := ctrl.get_global_rect()
			if not in_scroll and rect.size.x > 0.0 and rect.size.y > 0.0:
				_check_bounds(ctrl, rect, view_rect, screen, issues)
				_check_min_size(ctrl, rect, screen, issues)
			if ctrl is BaseButton and not (ctrl as BaseButton).disabled and not in_scroll:
				var p := ctrl.get_parent()
				if p and not (p is TabBar):
					if not buttons_by_parent.has(p):
						buttons_by_parent[p] = []
					buttons_by_parent[p].append(ctrl)
		for child in node.get_children():
			stack.append([child, child_in_scroll])

	for parent: Node in buttons_by_parent:
		var btns: Array = buttons_by_parent[parent]
		for i in btns.size():
			var a: Control = btns[i]
			var ra := a.get_global_rect()
			for j in range(i + 1, btns.size()):
				var b: Control = btns[j]
				var rb := b.get_global_rect()
				var inter := ra.intersection(rb)
				if inter.size.x > 4.0 and inter.size.y > 4.0:
					(
						issues
						. append(
							{
								"kind": "button_overlap",
								"node": str(screen.get_path_to(a)),
								"detail":
								(
									"overlaps %s by %.0fx%.0f"
									% [str(screen.get_path_to(b)), inter.size.x, inter.size.y]
								),
							}
						)
					)
	return issues


func _check_bounds(
	ctrl: Control, rect: Rect2, view_rect: Rect2, screen: Node, issues: Array[Dictionary]
) -> void:
	if not (ctrl is BaseButton or ctrl is ScrollContainer or ctrl is PanelContainer):
		return
	if rect.position.x < -EPS or rect.position.y < -EPS:
		(
			issues
			. append(
				{
					"kind": "out_of_bounds",
					"node": str(screen.get_path_to(ctrl)),
					"detail":
					"top-left (%.1f, %.1f) outside viewport" % [rect.position.x, rect.position.y],
				}
			)
		)
	elif rect.end.x > view_rect.end.x + EPS or rect.end.y > view_rect.end.y + EPS:
		(
			issues
			. append(
				{
					"kind": "out_of_bounds",
					"node": str(screen.get_path_to(ctrl)),
					"detail":
					(
						"bottom-right (%.1f, %.1f) exceeds viewport (%.0f, %.0f)"
						% [rect.end.x, rect.end.y, view_rect.end.x, view_rect.end.y]
					),
				}
			)
		)


func _check_min_size(ctrl: Control, rect: Rect2, screen: Node, issues: Array[Dictionary]) -> void:
	if not (ctrl is BaseButton):
		return
	var min_s := ctrl.get_combined_minimum_size()
	if rect.size.x + EPS < min_s.x or rect.size.y + EPS < min_s.y:
		(
			issues
			. append(
				{
					"kind": "squeezed",
					"node": str(screen.get_path_to(ctrl)),
					"detail":
					"size %.0fx%.0f < min %.0fx%.0f" % [rect.size.x, rect.size.y, min_s.x, min_s.y],
				}
			)
		)


func _dump_controls(screen: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var stack: Array[Node] = [screen]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Window and node != root:
			continue
		if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
			continue
		if node is Control:
			var ctrl := node as Control
			var r := ctrl.get_global_rect()
			var entry := {
				"path": str(screen.get_path_to(ctrl)),
				"class": ctrl.get_class(),
				"rect":
				[roundi(r.position.x), roundi(r.position.y), roundi(r.size.x), roundi(r.size.y)],
			}
			if ctrl is Button:
				entry["text"] = (ctrl as Button).text
				entry["disabled"] = (ctrl as Button).disabled
			elif ctrl is Label:
				entry["text"] = (ctrl as Label).text
			out.append(entry)
		var children := node.get_children()
		for i in range(children.size() - 1, -1, -1):
			stack.append(children[i])
	return out
