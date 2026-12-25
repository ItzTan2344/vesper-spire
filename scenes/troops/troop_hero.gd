class_name TroopHero
extends HBoxContainer
## The head of the Troops side panel: the picked troop under a gilded arch, with its name, tags,
## stats, favorite and compare buttons beside it.

const ARCH := Vector2(196, 224)
## Room for the full names in the panel.
const STAT_NAMES := ["HP", "ATK", "DEF", "SPD", "Crit", "Crit DMG", "Effect", "Resist"]
const REVEAL_TIME := 0.28

var _arch: ArchPortrait


func _init(troop: TroopData, compare: Callable) -> void:
	name = "HeroShowcase"
	custom_minimum_size.y = ARCH.y
	add_theme_constant_override("separation", 12)
	_arch = ArchPortrait.new(troop)
	_arch.name = "HeroPortrait"
	_arch.custom_minimum_size = ARCH
	add_child(_arch)
	var save := GameState.save
	var slot := save.team.find(troop.id)
	if slot >= 0:
		var place := Screen.gold_tag("In team · %s" % Screen.SLOT_NAMES[slot])
		place.add_theme_font_size_override("font_size", 14)
		place.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
		place.grow_horizontal = GROW_DIRECTION_BOTH
		place.grow_vertical = GROW_DIRECTION_BEGIN
		_arch.add_child(place)

	var facts := VBoxContainer.new()
	facts.size_flags_horizontal = SIZE_EXPAND_FILL
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_theme_constant_override("separation", 5)
	add_child(facts)
	var title := Screen.heading(Screen.short_name(troop), 28)
	title.tooltip_text = troop.display_name
	title.mouse_filter = MOUSE_FILTER_PASS
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	facts.add_child(title)
	facts.add_child(_rarity_line(troop))
	(
		facts
		. add_child(
			_tags(
				[
					[troop.element, String(troop.element).capitalize()],
					[troop.family, Screen.family_name(troop.family)],
				]
			)
		)
	)
	facts.add_child(_stats(troop.id))
	facts.add_child(_buttons(troop.id, compare))


## The picture rises into its arch. For a troop that was just picked.
func reveal() -> void:
	if not GameState.animated():
		return
	_arch.offset_transform_enabled = true
	_arch.offset_transform_scale = Vector2.ONE * 0.92
	_arch.modulate.a = 0.0
	var tween := _arch.create_tween().set_parallel()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_arch, "offset_transform_scale", Vector2.ONE, REVEAL_TIME)
	tween.tween_property(_arch, "modulate:a", 1.0, REVEAL_TIME * 0.6).set_trans(Tween.TRANS_SINE)


## Gold flakes from the arch, after an upgrade.
func celebrate() -> void:
	Sparks.burst(_arch, ARCH / 2, Sparks.GILT, 36, 360.0)


static func _rarity_line(troop: TroopData) -> HBoxContainer:
	var color := Palette.rarity(troop.rarity)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 5)
	var gems := HBoxContainer.new()
	gems.name = "HeroGems"
	gems.add_theme_constant_override("separation", 1)
	for _i in int(Palette.RARITY_GEMS.get(troop.rarity, 1)):
		gems.add_child(GameIcon.make(&"rarity_gem", 14, color))
	line.add_child(gems)
	line.add_child(Screen.label(String(troop.rarity).capitalize(), 16, color))
	line.add_child(_tags([[Screen.ROLE_ICONS[troop.role], String(troop.role).capitalize()]]))
	return line


## Icons with their names, from `[icon, text]` pairs.
static func _tags(tags: Array) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 5)
	for tag: Array in tags:
		line.add_child(GameIcon.make(tag[0], 16))
		var caption := Screen.label(tag[1], 16)
		line.add_child(caption)
	return line


static func _stats(id: StringName) -> GridContainer:
	var stats := GridContainer.new()
	stats.name = "Stats"
	stats.columns = 4
	stats.add_theme_constant_override("h_separation", 0)
	stats.add_theme_constant_override("v_separation", 4)
	var values := Screen.stat_values(StageFlow.owned_stats(GameState.save, id, GameState.catalog))
	for i in values.size():
		var cell := Screen.stat_cell(STAT_NAMES[i], values[i])
		cell.tooltip_text = Screen.STAT_ROWS[i][1]
		stats.add_child(cell)
	return stats


static func _buttons(id: StringName, compare: Callable) -> HBoxContainer:
	var save := GameState.save
	var owned: PlayerSave.OwnedTroop = save.troops[id]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var favorite := Screen.button(
		"",
		func() -> void:
			owned.favorite = not owned.favorite
			GameState.commit()
	)
	favorite.name = "Favorite"
	favorite.custom_minimum_size = Vector2(44, 38)
	favorite.tooltip_text = "Remove favorite" if owned.favorite else "Add to favorites"
	Screen.center_icon(favorite, &"hp", 18, Palette.ELITE if owned.favorite else Palette.MUTED)
	row.add_child(favorite)
	var other := Screen.button("Compare", compare, save.troops.size() < 2)
	other.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(other)
	return row
