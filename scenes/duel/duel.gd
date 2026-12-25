extends Screen
## Rival duels: five rival teams a day, weakest first. Each hangs in the duelling hall as a banner
## with its squad, odds and rewards. A fight spends an attempt and puts out one candle.

const BATTLE := "res://scenes/battle/battle.tscn"
## Fewer simulated fights than a stage estimate, since every rival card is estimated on refresh.
const ODDS_FIGHTS := 8
const RIVAL_ART := Vector2(52, 39)
const TABS := ["Daily Rivals", "Practice", "Draft"]
const CLOTHS := [Color("1f4a5e"), Color("1d5a4a"), Color("4a2a6a"), Color("5e4a1a")]
const BOSS_CLOTH := Color("6b1220")
const BOSS_NAME := Color("ffb3a8")
## Where the hall's rail hangs on each tab.
const RAILS := [146.0, 206.0, 146.0]
## The height of what stands before the wainscot.
const FOOT_HEIGHT := 84.0

var tab := 0
## Odds labels still to fill -> their rival.
var _odds: Dictionary[Label, StageData] = {}
var _hall := DuelHall.new()
## Candles lit at the last refresh, so a duel spent since then puts its candle out.
var _burning := 0


func _ready() -> void:
	if GameState.pending_duel_tab >= 0 and GameState.pending_duel_tab < TABS.size():
		tab = GameState.pending_duel_tab
		GameState.pending_duel_tab = -1
	super()
	add_child(_hall)
	move_child(_hall, _backdrop.get_index() + 1)
	_backdrop.hide()


func show_tab(index: int) -> void:
	tab = index
	refresh()


func _title() -> String:
	return "Rival Duels"


func _backdrop_glow() -> Color:
	return Palette.ELITE


func refresh() -> void:
	clear(content)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	content.add_child(tabs)
	var group := ButtonGroup.new()
	for i in TABS.size():
		var tab_btn := button(TABS[i], show_tab.bind(i))
		tab_btn.name = "%sTab" % TABS[i].replace(" ", "")
		tab_btn.toggle_mode = true
		tab_btn.button_group = group
		tab_btn.button_pressed = i == tab
		tab_btn.custom_minimum_size.y = 40
		tabs.add_child(tab_btn)
	_hall.rail = RAILS[tab]
	if tab == 1:
		content.add_child(SkirmishPanel.new())
		return
	if tab == DraftPanel.TAB:
		var draft := DraftPanel.new()
		_hall.rail = RAILS[tab] if draft.on_cover else 0.0
		content.add_child(draft)
		return
	var save := GameState.save
	var catalog := GameState.catalog
	var balance := catalog.balance
	if not Duel.is_unlocked(save, balance):
		_hall.rail = 0.0
		content.add_child(_locked(save, balance))
		return
	var wall := MarginContainer.new()
	wall.size_flags_vertical = SIZE_EXPAND_FILL
	wall.add_theme_constant_override("margin_top", 36)
	wall.add_theme_constant_override("margin_bottom", 8)
	content.add_child(wall)
	var banners := HBoxContainer.new()
	banners.add_theme_constant_override("separation", 14)
	wall.add_child(banners)
	for stage in Duel.rivals(save, catalog, save.duel_day):
		var banner := _rival_banner(stage, save, catalog)
		banner.size_flags_horizontal = SIZE_EXPAND_FILL
		banner.size_flags_stretch_ratio = 1.2 if stage.is_boss else 1.0
		banners.add_child(banner)
	content.add_child(_header(save, balance))
	_fill_odds()


## Each estimate runs several fights, so the rivals show first and the odds follow, one per frame.
func _fill_odds() -> void:
	var waiting := _odds
	_odds = {}
	for odds: Label in waiting:
		await get_tree().process_frame
		# A refresh or a tab switch has replaced these rows.
		if not is_instance_valid(odds) or not odds.is_inside_tree():
			return
		var chance := StageFlow.win_chance(
			GameState.save, waiting[odds], GameState.catalog, ODDS_FIGHTS
		)
		odds.text = "Win about %d%%" % roundi(chance * 100)
		odds.add_theme_color_override("font_color", odds_color(chance).lightened(0.35))


func fight(stage: StageData) -> void:
	var save := GameState.save
	if Duel.sync(save, Clock.today()):
		GameState.commit()  # midnight passed: today's rivals differ, so show them first
		return
	if not Duel.begin(save, stage.duel_slot, GameState.catalog.balance):
		return
	GameState.commit()
	GameState.pending_stage = stage
	GameState.change_screen(BATTLE)


func _locked(save: PlayerSave, balance: BalanceData) -> Control:
	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.name = "Sealed"
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	var swords := GameIcon.make(&"swords", 110, Palette.LINE)
	swords.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(swords)
	var title := heading("Rival Duels are closed", 38, Palette.TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var text := label(
		(
			"Clear %d campaign stages to meet the rivals (%d so far)."
			% [balance.duel_unlock_cleared, save.cleared.size()]
		),
		18,
		Palette.MUTED
	)
	box.add_child(text)
	return center


## The plaque and candles on the wainscot: the rank, and one lit candle per duel left.
func _header(save: PlayerSave, balance: BalanceData) -> Control:
	var row := HBoxContainer.new()
	row.name = "Header"
	row.custom_minimum_size.y = FOOT_HEIGHT
	row.add_theme_constant_override("separation", 14)
	row.add_child(_plaque(save, balance))
	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(spacer)

	var left := Duel.attempts_left(save, balance)
	var candles := HBoxContainer.new()
	candles.name = "Candles"
	candles.size_flags_vertical = SIZE_SHRINK_CENTER
	candles.add_theme_constant_override("separation", 12)
	for i in balance.duel_attempts:
		var candle := Candle.new(i < left)
		candles.add_child(candle)
		if i >= left and i < _burning:
			candle.snuff()
	_burning = left
	row.add_child(candles)

	var facts := VBoxContainer.new()
	facts.custom_minimum_size.x = 200
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_theme_constant_override("separation", 0)
	row.add_child(facts)
	var attempts := label("%d of %d duels left" % [left, balance.duel_attempts], 19)
	attempts.add_theme_font_override("font", Palette.BOLD_FONT)
	attempts.mouse_filter = MOUSE_FILTER_PASS
	attempts.name = "Attempts"
	attempts.tooltip_text = (
		"Starting a duel spends an attempt, even if you leave it.\n"
		+ "New rivals and attempts arrive at local midnight."
	)
	facts.add_child(attempts)
	var seconds := Clock.seconds_to_midnight()
	facts.add_child(label("New rivals in %s" % Idle.format_duration(seconds), 16, Palette.MUTED))
	return row


func _plaque(save: PlayerSave, balance: BalanceData) -> Control:
	var plaque := PanelContainer.new()
	plaque.size_flags_vertical = SIZE_SHRINK_CENTER
	var style := EngravedStyle.new()
	style.fill = Palette.INK
	style.fill_lit = Palette.PANEL
	style.line = Palette.GOLD
	style.inner = Color(Palette.GOLD, 0.5)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	plaque.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	plaque.add_child(row)
	var rank := Duel.rank_index(save.duel_rating, balance)
	row.add_child(GameIcon.make(&"star", 30, Palette.GOLD))
	var rank_name := heading(Duel.RANKS[rank], 28)
	rank_name.name = "Rank"
	row.add_child(rank_name)
	var bar := ProgressBar.new()
	bar.name = "RankProgress"
	bar.custom_minimum_size = Vector2(180, 14)
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = balance.duel_rating_per_rank
	var last := rank == Duel.RANKS.size() - 1
	bar.value = bar.max_value if last else save.duel_rating % balance.duel_rating_per_rank
	row.add_child(bar)
	row.add_child(label("Rating %d" % save.duel_rating, 16, Palette.MUTED))
	return plaque


## The rarest troop of `team`, and of those the first one. It leads the rival's banner.
static func lead(team: Array[TroopData]) -> TroopData:
	var best: TroopData = null
	for troop in team:
		if troop and (not best or _rank(troop) > _rank(best)):
			best = troop
	return best


static func _rank(troop: TroopData) -> int:
	return TroopData.RARITIES.find(troop.rarity)


func _rival_banner(stage: StageData, save: PlayerSave, catalog: Catalog) -> Control:
	var balance := catalog.balance
	var beaten := Duel.is_beaten(save, stage.duel_slot)
	var team := StageFlow.enemy_team(stage, balance)
	var leader := lead(team)
	var cloth: Color = (
		BOSS_CLOTH if stage.is_boss else CLOTHS[(stage.duel_slot - 1) % CLOTHS.size()]
	)
	var banner := HallBanner.new(cloth)
	banner.name = "Rival%d" % stage.duel_slot
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	banner.add_child(box)

	# The seal lies beside the picture, not in it, so dimming the picture leaves the wax bright.
	var holder := MarginContainer.new()
	holder.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_child(holder)
	var picture := ArchPortrait.new(leader)
	holder.add_child(picture)
	if beaten:
		picture.modulate = Color(0.55, 0.5, 0.5)
		var seal := WaxSeal.new()
		seal.name = "BeatenSeal"
		seal.custom_minimum_size = Vector2(68, 68)
		seal.size_flags_horizontal = SIZE_SHRINK_CENTER
		seal.size_flags_vertical = SIZE_SHRINK_CENTER
		center_icon(seal, &"check", 34, Palette.GOLD_LIT)
		holder.add_child(seal)

	var title := heading(
		stage.display_name,
		26 if stage.is_boss else 22,
		BOSS_NAME if stage.is_boss else Palette.GOLD
	)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.label_settings = title.label_settings.duplicate()
	title.label_settings.line_spacing = -12
	title.custom_minimum_size.y = 50
	box.add_child(title)

	var facts := _centered_row(8)
	facts.add_child(label("Level %d" % stage.level, 16))
	if StageFlow.has_team(save) and not beaten:
		var odds := label("Win chance…", 16, Palette.TEXT)
		_odds[odds] = stage
		odds.name = "Odds"
		odds.tooltip_text = "Estimated from %d simulated fights with your team." % ODDS_FIGHTS
		odds.mouse_filter = MOUSE_FILTER_PASS
		facts.add_child(odds)
	box.add_child(facts)

	var squad := _centered_row(6)
	for enemy in team:
		if enemy == leader:
			continue
		var art := framed_portrait(enemy, RIVAL_ART)
		art.tooltip_text = (
			"%s (%s, %s)"
			% [enemy.display_name, String(enemy.element).capitalize(), family_name(enemy.family)]
		)
		squad.add_child(art)
	box.add_child(squad)

	var rewards := _centered_row(10)
	rewards.add_child(amount(&"gold", stage.gold, 15))
	rewards.add_child(amount(&"crystals", stage.crystals, 15))
	var rating := HBoxContainer.new()
	rating.tooltip_text = "Duel rating"
	rating.add_theme_constant_override("separation", 4)
	rating.add_child(GameIcon.make(&"star", 17))
	rating.add_child(label("+%d" % balance.duel_rating_win[stage.duel_slot - 1], 15))
	rewards.add_child(rating)
	box.add_child(rewards)

	var text := "Defeated" if beaten else "Duel"
	var go := accent_button(
		text, fight.bind(stage), not Duel.can_fight(save, stage.duel_slot, balance)
	)
	go.name = "Fight%d" % stage.duel_slot
	go.custom_minimum_size = Vector2(120, 42)
	go.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(go)
	return banner


static func _centered_row(gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", gap)
	return row
