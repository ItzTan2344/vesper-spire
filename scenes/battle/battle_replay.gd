class_name BattleReplay
extends RefCounted
## Handles BattleScreen setup, recording, and exit for both live fights and saved replays.

const INDEX := "res://scenes/index/index.tscn"


## Configures `screen` from `GameState.pending_replay` or `GameState.pending_stage`.
## Returns the replay bundle dictionary when playing a replay, or `{}` otherwise.
static func setup_from_state(screen: BattleScreen) -> Dictionary:
	if not GameState.pending_replay.is_empty():
		var entry := GameState.pending_replay
		GameState.pending_replay = {}
		var bundle := BattleHistory.build_replay(entry, GameState.catalog)
		if not bundle.is_empty():
			apply_bundle(screen, bundle)
			return bundle
	if GameState.pending_stage:
		screen.stage = GameState.pending_stage
		GameState.pending_stage = null
		screen.attackers = (
			Draft.team(GameState.save, GameState.catalog)
			if screen.stage.draft_round
			else StageFlow.player_team(GameState.save, GameState.catalog)
		)
		screen.defenders = StageFlow.enemy_team(screen.stage, GameState.catalog.balance)
		_apply_stage_chrome(screen, screen.stage, GameState.catalog.chapter_of(screen.stage), false)
	return {}


static func apply_bundle(screen: BattleScreen, bundle: Dictionary) -> void:
	screen.stage = bundle.stage
	screen.attackers = bundle.attackers
	screen.defenders = bundle.defenders
	screen.battle_seed = bundle.seed
	var prefix := "SKIRMISH  ·  " if String(bundle.get("mode", "")) == "skirmish" else "REPLAY  ·  "
	_apply_stage_chrome(screen, screen.stage, bundle.chapter, true, prefix)


static func _apply_stage_chrome(
	screen: BattleScreen, stage: StageData, chapter: ChapterData, is_replay: bool, prefix := ""
) -> void:
	screen.set_speed(GameState.save.battle_speed)
	var label: Label = screen.get_node("%StageLabel")
	label.text = prefix + stage.display_name
	if stage.omen:
		label.text += "   ·   Omen: %s" % stage.omen.display_name
		label.tooltip_text = SkillText.omen(stage.omen)
		label.mouse_filter = Control.MOUSE_FILTER_PASS
	if chapter:
		screen.apply_arena(chapter)
	if stage.is_boss:
		screen.get_child(0).material.set_shader_parameter("glow_color", Color("8c2f3a"))
	var again: Button = screen.get_node("%AgainButton")
	again.text = "Back" if is_replay else "Continue"
	if is_replay:
		screen.menu.set_leave("Exit", "Back to where you opened the replay.")


static func return_screen_for(stage: StageData) -> String:
	if stage == null:
		return INDEX
	if stage.duel_slot or stage.draft_round:
		return BattleScreen.DUEL
	if stage.spire_floor or stage.trial_week:
		return BattleScreen.SPIRE
	return BattleScreen.STAGES


static func exit_replay() -> void:
	var target := GameState.replay_return_screen if GameState.replay_return_screen else INDEX
	GameState.replay_return_screen = ""
	GameState.change_screen(target)
