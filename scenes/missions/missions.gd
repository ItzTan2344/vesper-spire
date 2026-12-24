extends Screen
## Daily missions: a few goals that reset at local midnight, with rewards to collect.
## One tarot card per mission on a shelf; each claimed one opens a lock on the bonus chest below.

## The medallion icon for each mission kind. Display only.
const KIND_ICONS := {
	MissionData.Kind.WIN_BATTLES: &"swords",
	MissionData.Kind.FIGHT_BATTLES: &"atk",
	MissionData.Kind.SUMMON: &"crystals",
	MissionData.Kind.LEVEL_UP: &"xp_potions",
	MissionData.Kind.SPIRE_FLOORS: &"tower",
}
const KIND_DESTINATIONS := {
	MissionData.Kind.WIN_BATTLES: "res://scenes/stages/stages.tscn",
	MissionData.Kind.FIGHT_BATTLES: "res://scenes/stages/stages.tscn",
	MissionData.Kind.SUMMON: "res://scenes/summon/summon.tscn",
	MissionData.Kind.LEVEL_UP: "res://scenes/troops/troops.tscn",
	MissionData.Kind.SPIRE_FLOORS: "res://scenes/spire/spire.tscn",
}
const LEANS := [-1.2, 0.7, -0.6]

## Missions claimed since the last refresh. Their cards turn over instead of just lying there.
var _turning: Array[StringName] = []
var _opening := false


func _ready() -> void:
	super()
	var room := MissionRoom.new()
	add_child(room)
	move_child(room, _backdrop.get_index() + 1)
	_backdrop.hide()


func _title() -> String:
	return "Daily Missions"


func refresh() -> void:
	clear(content)
	var save := GameState.save
	var catalog := GameState.catalog
	var day := save.daily_day
	var missions := Missions.for_day(save, catalog, day)
	content.add_child(_header(Missions.claimable(save, catalog, day)))
	var cards := HBoxContainer.new()
	cards.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_child(cards)
	for i in missions.size():
		cards.add_child(_mission_card(missions[i], save, LEANS[i % LEANS.size()]))
	content.add_child(_bonus_row(missions, save, catalog, day))
	_turning.clear()
	_opening = false


func claim(mission: MissionData) -> void:
	if _refresh_if_new_day():
		return
	if Missions.claim(GameState.save, mission, GameState.catalog):
		_turning.append(mission.id)
		Sfx.play(&"reward")
		GameState.commit()


func claim_bonus() -> void:
	if _refresh_if_new_day():
		return
	var save := GameState.save
	if Missions.claim_bonus(save, GameState.catalog, save.daily_day):
		_opening = true
		Sfx.play(&"reward")
		GameState.commit()


func claim_all() -> void:
	if _refresh_if_new_day():
		return
	var save := GameState.save
	for mission in Missions.for_day(save, GameState.catalog, save.daily_day):
		if Missions.can_claim(save, mission):
			_turning.append(mission.id)
	var had_bonus := save.daily_bonus
	if Missions.claim_all(save, GameState.catalog, save.daily_day) > 0:
		_opening = save.daily_bonus and not had_bonus
		Sfx.play(&"reward")
		GameState.commit()


func _refresh_if_new_day() -> bool:
	if GameState.save.daily_day == Clock.today():
		return false
	GameState.commit()
	return true


func _header(ready: int) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 42
	var hours := ceili(Clock.seconds_to_midnight() / 3600.0)
	var reset := label("New missions in about %d h" % hours, 17, Palette.TEXT)
	reset.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(reset)
	if ready > 0:
		var all_btn := accent_button("Claim All", claim_all)
		all_btn.name = "ClaimAll"
		row.add_child(all_btn)
	return row


func _mission_card(mission: MissionData, save: PlayerSave, lean: float) -> MissionCard:
	var shown := mini(Missions.progress(save, mission), mission.target)
	var claimed := Missions.is_claimed(save, mission)
	var dest: String = KIND_DESTINATIONS.get(mission.kind, "")
	var action: Button = null
	if Missions.can_claim(save, mission):
		action = MissionCard.seal_button(claim.bind(mission))
	elif not claimed and dest:
		action = button("Go", GameState.change_screen.bind(dest))
		action.custom_minimum_size = Vector2(110, 42)
	var icon: StringName = KIND_ICONS.get(mission.kind, &"star")
	var card := MissionCard.make(mission, icon, shown, action, lean)
	if claimed:
		card.turn_over(mission.id in _turning and GameState.animated())
	return card


## One node per mission (lit when claimed) leading to the bonus chest and its claim button.
func _bonus_row(
	missions: Array[MissionData], save: PlayerSave, catalog: Catalog, day: int
) -> Control:
	var row := HBoxContainer.new()
	row.name = "Bonus"
	row.add_theme_constant_override("separation", 18)
	var is_ready := Missions.can_claim_bonus(save, catalog, day)
	var track := MissionTrack.new()
	track.name = "MissionTrack"
	var claimed_count := 0
	var ready_count := 0
	for mission in missions:
		if Missions.is_claimed(save, mission):
			claimed_count += 1
		elif Missions.can_claim(save, mission):
			ready_count += 1
	for i in missions.size():
		if i < claimed_count:
			track.states.append(MissionTrack.CLAIMED)
		elif i < claimed_count + ready_count:
			track.states.append(MissionTrack.READY)
		else:
			track.states.append(MissionTrack.TODO)
	row.add_child(track)
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 0)
	info.add_child(heading("All done bonus", 24))
	info.add_child(label("Each claimed mission opens a lock.", 16, Palette.MUTED))
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(info)
	var chest := MissionChest.new()
	chest.name = "TrackChest"
	chest.open = 1.0 if save.daily_bonus else 0.0
	if _opening and GameState.animated():
		chest.open = 0.0
		var tween := chest.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_callback(Sparks.burst.bind(chest, Vector2(63, 30), Sparks.GILT, 60, 480.0))
		tween.tween_property(chest, "open", 1.0, 0.5)
	row.add_child(chest)
	row.add_child(amount(&"crystals", catalog.balance.daily_bonus_crystals, 20))
	var text := "Claimed" if save.daily_bonus else ("Claim" if is_ready else "Locked")
	var claim_button := accent_button(text, claim_bonus) if is_ready else button(text, _noop, true)
	claim_button.name = "ClaimBonus"
	claim_button.custom_minimum_size = Vector2(140, 50)
	claim_button.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(claim_button)
	return panel(row, Palette.GOLD if is_ready else Color.TRANSPARENT)


func _noop() -> void:
	pass
