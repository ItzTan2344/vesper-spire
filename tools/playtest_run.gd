extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var catalog := Catalog.load_default()
	var runs: Array[Dictionary] = []
	for strategy: String in PlaytestBot.STRATEGIES:
		for run_seed in int(args[0]):
			var bot := PlaytestBot.new(catalog, strategy, run_seed + int(args[2]))
			runs.append(bot.run(true, _checkpoint))
	var output := FileAccess.open(args[1], FileAccess.WRITE)
	if not output or not output.store_string(JSON.stringify(runs, "\t")):
		push_error("Could not write playtest results")
		quit(100)
		return
	output.close()
	quit()


func _checkpoint(account: PlayerSave) -> PlayerSave:
	var state := root.get_node("GameState")
	state.save_path = "user://playtest-checkpoint.json"
	state.save = account
	if not state.save_game() or not state.load_game():
		return null
	return state.save
