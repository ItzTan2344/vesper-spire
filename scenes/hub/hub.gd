extends Screen
## Main menu as a gilded card table (`HubTable`): the next enemies across from you, your team as
## your hand, and a tarot deck for every other room. Places on the table are written for the
## 1280x720 base window.

const TEAM := "res://scenes/team/team.tscn"
const TROOPS := "res://scenes/troops/troops.tscn"
const BATTLE := "res://scenes/battle/battle.tscn"
## The window y that sits at the middle of `content` at 1280x720. Taller windows center the table.
const MIDDLE_Y := 396.0
const FOE_SCALE := 0.86
const DECK_SIZE := Vector2(150, 178)
const DECK_CARD := Vector2(90, 116)
## Deck name -> [side of the table (0 left, 1 right), y].
const DECKS := {
	"Summon": [0, 92],
	"Troops": [0, 292],
	"Index": [0, 492],
	"The Spire": [1, 92],
	"Rival Duels": [1, 292],
	"Missions": [1, 492],
}
## What a deck says when it has something ready. %d is the notice's count.
const READY := {
	"Summon": "%d ready",
	"Troops": "%d can upgrade",
	"Index": "%d new",
	"The Spire": "New Colossus",
	"Rival Duels": "%d to duel",
	"Missions": "%d to collect",
}
const DEAL_TIME := 0.3
## Seconds between one card leaving the dealer and the next.
const DEAL_GAP := 0.04
const BOB_HEIGHT := 3.0
const RING_TURN := 0.02
const HOP_EVERY := 4.5
const HOP_TIME := 0.4
const HOP_HEIGHT := 8.0
const GLINT_TIME := 0.7
## How far the two cards under a deck lean out, at rest and under the pointer, in degrees.
const DECK_LEAN := [Vector2(-7, 4), Vector2(-17, 15)]

var _table: Control
var _idle: Control
var _felt: HubTable
## Cards in dealing order, and how far off each one starts.
var _dealt: Array[Control] = []
var _dealt_from: Array[float] = []
## Decks with something ready.
var _ready_decks: Array[Button] = []
## Seconds since the Hub opened. A refresh keeps it, so cards are dealt once per visit.
var _clock := 0.0


func _ready() -> void:
	super()
	_felt = HubTable.new()
	add_child(_felt)
	move_child(_felt, _backdrop.get_index() + 1)
	_backdrop.hide()
	var settings := button("", GameState.change_screen.bind(SideMenu.LINKS[-1][1]))
	settings.name = "Settings"
	settings.tooltip_text = "Settings"
	settings.accessibility_name = "Settings"
	settings.custom_minimum_size = Vector2(46, 42)
	settings.size_flags_vertical = SIZE_SHRINK_CENTER
	var cog := GameIcon.make(&"cog", 22, Palette.TEXT)
	cog.position = Vector2(12, 10)
	settings.add_child(cog)
	top_bar.add_child(settings)
	var quit := button("Quit", get_tree().quit)
	quit.size_flags_vertical = SIZE_SHRINK_CENTER
	top_bar.add_child(quit)
	set_process(not GameState.save.reduce_effects)
	var screens := SideMenu.LINKS.map(func(link: Array) -> String: return link[1])
	GameState.warm_up([BATTLE] + screens)


func _process(delta: float) -> void:
	_clock += delta
	_felt.move(_clock * RING_TURN, _clock)
	for i in _dealt.size():
		var dealt := clampf((_clock - i * DEAL_GAP) / DEAL_TIME, 0.0, 1.0)
		var away := pow(1.0 - dealt, 3)
		var bob := sin(_clock * 1.6 + i * 1.3) * BOB_HEIGHT
		_dealt[i].offset_transform_position.y = lerpf(bob, _dealt_from[i], away)
		_dealt[i].modulate.a = 1.0 - away
	for i in _ready_decks.size():
		var since := fposmod(_clock - 1.0 - i * 0.6, HOP_EVERY)
		var hop := sin(minf(since / HOP_TIME, 1.0) * PI) * HOP_HEIGHT
		_ready_decks[i].offset_transform_position.y = -hop
		var glint: Control = _ready_decks[i].get_meta(&"glint")
		glint.position.x = lerpf(-30, DECK_CARD.x + 50, minf(since / GLINT_TIME, 1.0))


func _title() -> String:
	return "Vesper Spire"


func _has_menu() -> bool:
	return false


func refresh() -> void:
	clear(content)
	_dealt.clear()
	_dealt_from.clear()
	_ready_decks.clear()
	var save := GameState.save
	var next_stage := StageFlow.first_uncleared(save, GameState.catalog)
	if _idle:
		# Collect refreshes the Hub from inside its own press, so it can't be freed at once.
		top_bar.remove_child(_idle)
		_idle.queue_free()
	_idle = _idle_row(save)
	top_bar.add_child(_idle)
	top_bar.move_child(_idle, 1)

	_table = Control.new()
	_table.name = "Table"
	_table.size_flags_vertical = SIZE_EXPAND_FILL
	_table.mouse_filter = MOUSE_FILTER_IGNORE
	content.add_child(_table)

	if next_stage:
		_deal_foes(next_stage)
	_place(_center(save, next_stage), Vector2(-340, 268), Vector2(680, 190))
	_deal_hand(save)
	var notices := Notices.for_save(save, GameState.catalog)
	for link: Array in SideMenu.LINKS:
		if DECKS.has(link[0]):
			var spot: Array = DECKS[link[0]]
			var deck := _deck(link, notices.get(link[0], {}), save)
			_place(deck, Vector2(-DECK_SIZE.x if spot[0] else 0.0, spot[1]), DECK_SIZE, 0, spot[0])
	_focus_first.call_deferred()


func _focus_first() -> void:
	var first: Button = _table.find_child("QuickFight", true, false)
	if not first:
		first = _table.find_child("Stages", true, false)
	if first.is_inside_tree():
		first.grab_focus()


## Puts `node` on the table. x counts from the left edge, middle or right edge (`side` 0, 0.5, 1).
func _place(node: Control, at: Vector2, area: Vector2, degrees := 0.0, side := 0.5) -> void:
	node.set_anchor(SIDE_LEFT, side)
	node.set_anchor(SIDE_RIGHT, side)
	node.set_anchor(SIDE_TOP, 0.5)
	node.set_anchor(SIDE_BOTTOM, 0.5)
	node.offset_left = at.x
	node.offset_top = at.y - MIDDLE_Y
	node.offset_right = at.x + area.x
	node.offset_bottom = at.y - MIDDLE_Y + area.y
	node.rotation_degrees = degrees
	node.pivot_offset = area / 2
	_table.add_child(node)


## The next enemies as their battle cards, at the stage's level.
func _deal_foes(stage: StageData) -> void:
	var balance := GameState.catalog.balance
	var team := StageFlow.player_team(GameState.save, GameState.catalog)
	var foes := StageFlow.enemy_team(stage, balance)
	var slots := range(foes.size()).filter(func(i: int) -> bool: return foes[i] != null)
	var middle := (slots.size() - 1) / 2.0
	for i in slots.size():
		var enemy := stage.enemies[slots[i]]
		var foe := foes[slots[i]]
		var card := TroopCard.new()
		card.name = "Foe%d" % slots[i]
		card.setup_troop(foe, foe.base_stats, stage.level, 0, 0)
		card.clickable = true
		card.pressed.connect(_scout.bind(stage))
		card.tooltip_text = "%s  /  %s" % [SLOT_NAMES[slots[i]], enemy.display_name]
		var versus := StageFlow.matchup(team, enemy, balance)
		for ally: TroopData in versus.strong:
			card.tooltip_text += "\nStrong against this foe: " + ally.display_name
		for ally: TroopData in versus.threatened:
			card.tooltip_text += "\nThreatens: " + ally.display_name
		var turn := i - middle
		var at := Vector2(turn * 140 - TroopCard.SIZE.x / 2, 70 + absf(turn) * 8)
		_place(card, at, TroopCard.SIZE, turn * -3)
		_lift(card, FOE_SCALE)
		_add_sheen(card)
		_deal(card, -240.0)


## Has `card` slide in from `from` pixels below its place (above if negative), then bob.
func _deal(card: Control, from: float) -> void:
	card.offset_transform_enabled = true
	_dealt.append(card)
	_dealt_from.append(from)


## Your four slots, fanned from Back on the left to Front on the right.
func _deal_hand(save: PlayerSave) -> void:
	for slot in PlayerSave.TEAM_SIZE:
		var id: StringName = save.team[slot]
		var card: Control
		if id:
			var troop_card := owned_card(id)
			troop_card.set_team_slot(slot)
			troop_card.clickable = true
			troop_card.tooltip_text = (
				"%s  /  Click to inspect or upgrade %s"
				% [SLOT_NAMES[slot], GameState.catalog.troops[id].display_name]
			)
			troop_card.pressed.connect(_open_troop.bind(id))
			card = troop_card
			_add_sheen(card)
		else:
			card = empty_slot("Add troop", SLOT_NAMES[slot], GameState.change_screen.bind(TEAM))
			card.tooltip_text = SLOT_HINTS[slot]
		var turn := 1.5 - slot
		var outer := absf(turn) > 1
		var at := Vector2(turn * 182 - TroopCard.SIZE.x / 2, 488 if outer else 468)
		_place(card, at, TroopCard.SIZE, signf(turn) * (8 if outer else 3))
		_lift(card)
		_deal(card, 260.0)


## Grows a card or deck a little while the pointer is on it.
static func _lift(card: Control, rest := 1.0) -> void:
	card.scale = Vector2.ONE * rest
	var grow := func(to: float) -> void:
		card.create_tween().tween_property(card, "scale", Vector2.ONE * to, 0.1)
	card.mouse_entered.connect(grow.bind(rest * 1.05))
	card.mouse_exited.connect(grow.bind(rest))


## A band of foil light that sweeps across `card` when the pointer arrives.
static func _add_sheen(card: TroopCard) -> void:
	var face := Control.new()
	face.mouse_filter = MOUSE_FILTER_IGNORE
	face.clip_contents = true
	card.add_child(face)
	var band := ColorRect.new()
	band.mouse_filter = MOUSE_FILTER_IGNORE
	band.color = Color(Palette.GOLD_LIT, 0.35)
	band.size = Vector2(34, 320)
	band.position = Vector2(-90, -40)
	band.rotation = 0.35
	face.add_child(band)
	card.mouse_entered.connect(
		func() -> void:
			if not GameState.save.reduce_effects:
				band.position.x = -40
				band.create_tween().tween_property(band, "position:x", 290.0, 0.45)
	)


func _center(save: PlayerSave, stage: StageData) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "NextFight"
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	var actions := _row(14)
	var stages := button("All stages", GameState.change_screen.bind(SideMenu.LINKS[0][1]))
	stages.name = "Stages"
	stages.size_flags_vertical = SIZE_SHRINK_CENTER
	actions.add_child(stages)
	if stage:
		var parts := stage.display_name.split(" ", false, 1)
		box.add_child(_centered(heading(parts[-1], 40, Palette.TEXT)))
		var facts := _row(6)
		facts.add_child(
			label(
				(
					"%s %s, enemy level %d."
					% ["Boss" if stage.is_boss else "Campaign", parts[0], stage.level]
				)
			)
		)
		box.add_child(facts)
		if StageFlow.has_team(save):
			var chance := StageFlow.win_chance(save, stage, GameState.catalog)
			facts.add_child(
				label(
					"Win chance about %d%%" % (roundi(chance * 20) * 5),
					18,
					odds_color(chance).lightened(0.4)
				)
			)
			var fight := accent_button("Fight", _fight_next.bind(stage))
			fight.name = "QuickFight"
			fight.custom_minimum_size = Vector2(170, 64)
			fight.add_theme_font_override("font", Palette.DISPLAY_FONT)
			fight.add_theme_font_size_override("font_size", 32)
			fight.tooltip_text = "Fight %s right away" % stage.display_name
			actions.add_child(fight)
		var suggest := button("Suggest team", TeamSuggestion.offer.bind(self, stage))
		suggest.size_flags_vertical = SIZE_SHRINK_CENTER
		actions.add_child(suggest)
	else:
		box.add_child(_centered(heading("Campaign clear", 40, Palette.TEXT)))
		box.add_child(_centered(label("Repeat stages to grow stronger.")))
	box.add_child(actions)

	var team_row := _row(8)
	var deployed := PlayerSave.TEAM_SIZE - save.team.count(&"")
	var edit := button(
		"Edit team  %d/%d" % [deployed, PlayerSave.TEAM_SIZE], GameState.change_screen.bind(TEAM)
	)
	edit.name = "Team"
	edit.add_theme_font_size_override("font_size", 15)
	edit.custom_minimum_size.y = 30
	team_row.add_child(edit)
	for chip in _active_synergy_chips(save):
		team_row.add_child(chip)
	box.add_child(team_row)
	return box


static func _row(separation: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", separation)
	return row


static func _centered(text: Label) -> Label:
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return text


## A face-down stack of cards with the screen's name and one line about it.
func _deck(link: Array, notice: Dictionary, save: PlayerSave) -> Button:
	var deck := button(link[0], GameState.change_screen.bind(link[1]))
	deck.name = link[0]
	deck.size = DECK_SIZE
	deck.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	deck.add_theme_font_override("font", Palette.DISPLAY_FONT)
	deck.add_theme_font_size_override("font_size", 24)
	var bare := StyleBoxEmpty.new()
	bare.content_margin_top = DECK_CARD.y + 10
	bare.content_margin_bottom = 24
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		deck.add_theme_stylebox_override(state, bare)
	var left := (DECK_SIZE.x - DECK_CARD.x) / 2
	var pile: Array[CardBack] = []
	for depth in 3:
		var back := CardBack.make(StringName(link[0]), DECK_CARD)
		back.position.x = left
		back.pivot_offset = DECK_CARD * Vector2(0.5, 0.9)
		deck.add_child(back)
		pile.append(back)
	var lean := func(by: Vector2, time: float) -> void:
		var tween := deck.create_tween().set_parallel().set_trans(Tween.TRANS_BACK)
		tween.set_ease(Tween.EASE_OUT)
		for i in 2:
			tween.tween_property(pile[i], "rotation_degrees", by[i], time)
	for i in 2:
		pile[i].rotation_degrees = DECK_LEAN[0][i]
	deck.mouse_entered.connect(lean.bind(DECK_LEAN[1], 0.25))
	deck.mouse_exited.connect(lean.bind(DECK_LEAN[0], 0.2))
	deck.set_meta(&"pile", Vector2(DECK_SIZE.x / 2, DECK_CARD.y / 2))
	var status := _centered(label(_deck_status(link[0], notice, save), 16, Palette.MUTED))
	status.name = "Status"
	status.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	if notice:
		status.add_theme_color_override("font_color", Palette.GOLD)
		deck.tooltip_text = SideMenu.ready_text(notice)
		_add_glint(deck, Vector2(left, 0))
	deck.add_child(status)
	deck.pivot_offset = DECK_SIZE / 2
	_lift(deck)
	return deck


## A slanted band of light that crosses the deck's top card. It rests out of sight.
func _add_glint(deck: Button, at: Vector2) -> void:
	var face := Control.new()
	face.mouse_filter = MOUSE_FILTER_IGNORE
	face.clip_contents = true
	face.position = at
	face.size = DECK_CARD
	deck.add_child(face)
	var glint := ColorRect.new()
	glint.mouse_filter = MOUSE_FILTER_IGNORE
	glint.color = Color(Palette.GOLD, 0.4)
	glint.position = Vector2(-30, -10)
	glint.size = Vector2(16, 140)
	glint.rotation = 0.3
	face.add_child(glint)
	deck.set_meta(&"glint", glint)
	deck.offset_transform_enabled = true
	_ready_decks.append(deck)


func _deck_status(deck: String, notice: Dictionary, save: PlayerSave) -> String:
	var catalog := GameState.catalog
	var text := "Nothing new"
	if notice:
		var ready: String = READY[deck]
		return ready % notice.count if "%d" in ready else ready
	match deck:
		"Summon":
			text = "%d Crystals each" % catalog.banner.cost
		"Troops":
			text = "%d owned" % save.troops.size()
		"The Spire":
			text = "Best floor %d" % save.spire_best
			if not Spire.is_unlocked(save, catalog):
				text = "Clear %s" % catalog.spire.unlock_stage.display_name.get_slice(" ", 0)
		"Rival Duels":
			var needed := catalog.balance.duel_unlock_cleared - save.cleared.size()
			text = "Clear %d more" % needed if needed > 0 else "Done for today"
		"Missions":
			var missions := Missions.for_day(save, catalog, save.daily_day)
			var done := missions.filter(
				func(m: MissionData) -> bool: return Missions.is_done(save, m)
			)
			text = "%d of %d done" % [done.size(), missions.size()]
	return text


func _active_synergy_chips(save: PlayerSave) -> Array[Control]:
	var counts := {}
	for id: StringName in save.team:
		if id:
			var fam: StringName = GameState.catalog.troops[id].family
			counts[fam] = counts.get(fam, 0) + 1
	var chips: Array[Control] = []
	for family: FamilyData in GameState.catalog.balance.families:
		var count: int = counts.get(family.id, 0)
		var bonuses := family.active_bonuses(count)
		if not bonuses.is_empty():
			var chip := chip_panel(family.id, "%s (%d)" % [family.display_name, count], 14)
			var lines := bonuses.map(
				func(b: FamilyBonus) -> String: return SkillText.family_bonus(b)
			)
			chip.tooltip_text = "%s bonus:\n%s" % [family.display_name, "\n".join(lines)]
			chips.append(chip)
	return chips


## The idle cache in the top bar: time left, what has piled up and a Collect button.
func _idle_row(save: PlayerSave) -> HBoxContainer:
	var balance := GameState.catalog.balance
	var cap := balance.idle_cap_hours * 3600
	var row := HBoxContainer.new()
	row.name = "IdleCard"
	row.draw.connect(
		func() -> void:
			row.draw_rect(Rect2(Vector2.ZERO, row.size).grow(5), Color(Palette.INK, 0.6))
	)
	row.add_theme_constant_override("separation", 6)
	var potions := Idle.potions_per_hour(save, balance)
	row.tooltip_text = (
		"Fills while you are away: %d Gold and %d potion%s an hour, up to %d hours."
		% [
			Idle.gold_per_hour(save, balance),
			potions,
			"" if potions == 1 else "s",
			balance.idle_cap_hours
		]
	)
	row.add_child(GameIcon.make(&"hourglass", 18, Palette.GOLD))
	var caption := label("", 16)
	row.add_child(caption)
	var amounts: Array[Label] = []
	for currency: StringName in [&"gold", &"xp_potions"]:
		row.add_child(GameIcon.make(currency, 16))
		var amount := label("", 16)
		amounts.append(amount)
		row.add_child(amount)
	var collect := button("Collect", _collect_idle)
	collect.name = "CollectIdle"
	collect.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(collect)
	var timer := Timer.new()
	timer.name = "CacheClock"
	timer.wait_time = 1.0
	timer.autostart = true
	row.add_child(timer)
	var tick := func() -> void:
		var now := Clock.now()
		var reward := Idle.pending(save, balance, now)
		var seconds: int = reward.seconds
		caption.text = (
			"Idle cache is full"
			if seconds >= cap
			else "Idle cache fills in %s" % Idle.format_duration(cap - seconds + 59)
		)
		amounts[0].text = _format_amount(reward.gold)
		amounts[1].text = str(reward.xp_potions)
		collect.disabled = not Idle.can_claim(save, balance, now)
	timer.timeout.connect(tick)
	tick.call()
	return row


func _collect_idle() -> void:
	if not Idle.claim(GameState.save, GameState.catalog.balance, Clock.now()).is_empty():
		GameState.commit()


func _open_troop(id: StringName) -> void:
	GameState.pending_troop_id = id
	GameState.change_screen(TROOPS)


func _scout(stage: StageData) -> void:
	GameState.pending_stage_preview = stage
	GameState.change_screen(SideMenu.LINKS[0][1])


func _fight_next(stage: StageData) -> void:
	GameState.pending_stage = stage
	GameState.change_screen(BATTLE)
