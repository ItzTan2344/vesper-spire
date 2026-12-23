class_name BattleResults
extends Control
## The screen after a battle: outcome, rewards, damage report and where to go next.
## Settles the fight's rewards and history entry when it opens.

signal opened

const TROOPS := "res://scenes/troops/troops.tscn"
const TEAM := "res://scenes/team/team.tscn"

var _last_replay := {}
var _report_stats: BattleStats
var _report_tabs: HBoxContainer
var _next_stage_button: Button
var _retry_button: Button
var _replay_button: Button
var _suggest_rematch_button: Button
var _troops_button: Button
var _team_button: Button

@onready var panel: PanelContainer = %Panel
@onready var _screen: BattleScreen = owner
@onready var _result_title: Label = %ResultTitle
@onready var _result_detail: Label = %ResultDetail
@onready var _again_button: Button = %AgainButton
@onready var _reward_row: HBoxContainer = %RewardRow
@onready var _rewards_card: PanelContainer = %RewardsCard
@onready var _reward_extras: VBoxContainer = %RewardExtras
@onready var _result_actions: HBoxContainer = %ResultActions
@onready var _report_rows: VBoxContainer = %ReportRows


func _ready() -> void:
	_again_button.pressed.connect(_on_again)
	(%ReportHeading as Label).label_settings = Palette.title_settings(20, Palette.GOLD)
	(%RewardsHeading as Label).label_settings = Palette.title_settings(20, Palette.GOLD)
	_rewards_card.add_theme_stylebox_override(
		"panel", Palette.panel_style(Color(Palette.PANEL, 0.92), Palette.LINE, 12, Palette.GOLD)
	)
	_report_tabs = BattleReport.attach_side_tabs(_report_rows, show_report_side)
	_next_stage_button = _result_btn(_result_actions, "Next Stage", _on_next_stage, 150, true)
	_suggest_rematch_button = _result_btn(
		_result_actions, "Suggest Team", _on_suggest_rematch, 144, true
	)
	_retry_button = _result_btn(_result_actions, "Retry", _on_retry, 116)
	_replay_button = _result_btn(_result_actions, "Replay", _on_watch_replay, 108)
	_result_actions.move_child(_again_button, _result_actions.get_child_count() - 1)
	_troops_button = _result_btn(
		_result_actions, "Troops", GameState.change_screen.bind(TROOPS), 110
	)
	_team_button = _result_btn(_result_actions, "Team", GameState.change_screen.bind(TEAM), 104)
	_result_btn(_result_actions, "Log", _screen.toggle_log, 80).show()


## Hides the screen and drops the last battle's report and rewards.
func reset() -> void:
	hide()
	_report_stats = null
	Screen.clear(_report_rows)
	Screen.clear(_reward_row)


func show_result(winner: int) -> void:
	_report_stats = BattleStats.new(_screen.sim.units, _screen.sim.events)
	var mvp := BattleReport.mvp_text(_screen.sim.units, _report_stats)
	show_report_side(BattleSim.ATTACKER)
	(_report_tabs.get_node("ReportAlliesTab") as Button).set_pressed_no_signal(true)
	if _screen.stage and _screen.stage.trial_week:
		var points := Trial.score(_screen.sim.units, _screen.sim.events)
		var detail := (
			"Replay · Damage dealt: %s" % Screen._format_amount(points)
			if not _screen.replay_bundle.is_empty()
			else BattleReport.trial_text(GameState.save, points, _screen.stage.trial_week)
		)
		finish(
			true,
			"Colossus Felled!" if winner == BattleSim.ATTACKER else "Trial Over",
			detail + mvp,
			false,
			points
		)
		return
	if winner == BattleSim.ATTACKER:
		finish(true, "Victory!", "Won in round %d.%s" % [_screen.sim.round_num, mvp])
		return
	var can_rematch := (
		_screen.replay_bundle.is_empty()
		and _screen.stage != null
		and _screen.stage.can_retry(false)
	)
	finish(false, "Defeat", BattleReport.defeat_text(_screen.sim, can_rematch) + mvp, can_rematch)


func finish(
	won: bool, title: String, detail: String, suggest_rematch := false, trial_score := 0
) -> void:
	Screen.clear(_reward_row)
	Screen.clear(_reward_extras)
	var is_replay := not _screen.replay_bundle.is_empty()
	var show_rewards := false
	_last_replay = {}
	_report_tabs.visible = _report_stats != null
	if _screen.stage and not is_replay:
		# An Ascent defeat clears the boons needed for replay.
		if _report_stats != null:
			_last_replay = BattleHistory.record(
				GameState.save,
				_screen.stage,
				_screen.attackers,
				_screen.defenders,
				_screen.sim,
				_screen.run_seed,
				GameState.catalog,
				Clock.now(),
				trial_score
			)
		Missions.sync(GameState.save, Clock.today())
		var gained := StageFlow.resolve_fight(
			GameState.save, _screen.stage, won, GameState.catalog, GameState.rng
		)
		var fresh: Array[MedalData] = []
		if won and _report_stats != null:
			fresh = Medals.earn(GameState.save, _screen.stage, _screen.sim, GameState.catalog)
		GameState.commit()
		if won and not _screen.stage.trial_week and not _screen.stage.draft_round:
			BattleRewards.fill(_reward_row, _reward_extras, gained)
			if Medals.for_stage(_screen.stage, GameState.catalog):
				_reward_extras.add_child(MedalView.result_chips(_screen.stage, fresh))
			show_rewards = true
	_rewards_card.visible = show_rewards
	panel.custom_minimum_size.x = 760 if show_rewards else 560
	var next_stage := _next_unlocked_stage() if (_screen.stage and won and not is_replay) else null
	_next_stage_button.visible = next_stage != null
	if next_stage:
		_next_stage_button.tooltip_text = next_stage.display_name
		_next_stage_button.text = "Next Floor" if _screen.stage.spire_floor else "Next Stage"
	_retry_button.visible = _screen.stage != null and not is_replay and _screen.stage.can_retry(won)
	_retry_button.theme_type_variation = (
		&"AccentButton"
		if _screen.stage and not is_replay and not won and not suggest_rematch
		else &""
	)
	_replay_button.visible = is_replay or not _last_replay.is_empty()
	_replay_button.text = "Watch Again" if is_replay else "Replay"
	_suggest_rematch_button.visible = suggest_rematch
	var own_team := _screen.stage != null and not is_replay and not _screen.stage.draft_round
	_troops_button.visible = own_team
	_team_button.visible = own_team
	if _screen.stage:
		_again_button.theme_type_variation = (
			&"AccentButton" if (is_replay or (won and next_stage == null)) else &""
		)
	else:
		_again_button.theme_type_variation = &"AccentButton"
	Sfx.play(&"victory" if won else &"defeat")
	(%ResultBanner as ResultBanner).show_result(title, won)
	var tint := Palette.GOLD if won else Color("e8a0a0")
	_result_title.label_settings = Palette.title_settings(64, tint)
	panel.add_theme_stylebox_override(
		"panel", Palette.panel_style(Color(Palette.PANEL, 0.97), Palette.LINE, 16, tint)
	)
	_result_detail.text = detail
	show()
	modulate.a = 0.0
	panel.pivot_offset = panel.size / 2
	panel.scale = Vector2(0.85, 0.85)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, 0.25)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	opened.emit()


func show_report_side(side: int) -> void:
	if _screen.sim == null or _report_stats == null:
		return
	Screen.clear(_report_rows)
	BattleReport.fill(_report_rows, _screen.sim.units, _report_stats, side)


func _on_again() -> void:
	if not _screen.replay_bundle.is_empty():
		BattleReplay.exit_replay()
	elif _screen.stage:
		var back := BattleReplay.return_screen_for(_screen.stage)
		StoryPlayer.around(self, _screen.stage, true, GameState.change_screen.bind(back))
	else:
		_screen.start()


func _on_watch_replay() -> void:
	if not _screen.replay_bundle.is_empty():
		_screen.start()
		return
	if _last_replay.is_empty():
		return
	var bundle := BattleHistory.build_replay(_last_replay, GameState.catalog)
	if bundle.is_empty():
		return
	GameState.replay_return_screen = BattleReplay.return_screen_for(_screen.stage)
	_screen.replay_bundle = bundle
	BattleReplay.apply_bundle(_screen, bundle)
	_screen.start()


func _next_unlocked_stage() -> StageData:
	return (
		StageFlow.next_stage(GameState.save, _screen.stage, GameState.catalog)
		if _screen.stage
		else null
	)


func _on_next_stage() -> void:
	var next := _next_unlocked_stage()
	if not next:
		return
	StoryPlayer.around(self, _screen.stage, true, StoryPlayer.start_fight.bind(self, next))


func _on_retry() -> void:
	if _screen.stage and _screen.stage.trial_week and _screen.stage.trial_week != Ascent.week_now():
		_screen.stage = Trial.stage_for(GameState.catalog)
		(%StageLabel as Label).text = _screen.stage.display_name
	if _screen.stage:
		_screen.attackers = StageFlow.player_team(GameState.save, GameState.catalog)
		_screen.defenders = StageFlow.enemy_team(_screen.stage, GameState.catalog.balance)
	_screen.start()


func _on_suggest_rematch() -> void:
	TeamSuggestion.offer(_screen, _screen.stage, Callable(), _on_retry)


func _result_btn(
	parent: HBoxContainer, text: String, cb: Callable, width: int, accent := false
) -> Button:
	var btn := Screen.accent_button(text, cb) if accent else Screen.button(text, cb)
	btn.custom_minimum_size = Vector2(width, 48)
	btn.hide()
	parent.add_child(btn)
	return btn
