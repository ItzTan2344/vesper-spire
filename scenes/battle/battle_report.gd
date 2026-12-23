class_name BattleReport
extends RefCounted
## The results screen's per-troop breakdown: portrait, damage and healing bars on one scale,
## HP taken, KOs and an MVP badge. Fallen troops are dimmed.

const DAMAGE_COLOR := Color("ff9a5c")
const HEAL_COLOR := Color("5fd08a")
const PORTRAIT := 46


static func defeat_text(sim: BattleSim, suggest_rematch: bool) -> String:
	var survived := sim.units.any(
		func(unit: BattleUnit) -> bool: return unit.side == BattleSim.ATTACKER and unit.is_alive()
	)
	var detail := "Round limit reached." if survived else "Your team was wiped out."
	# Round up so a nearly beaten enemy team never reads as 0%.
	var enemy_hp := ceili(BattleStats.hp_left(sim.units, BattleSim.DEFENDER) * 100.0)
	detail += "\nEnemies had %d%% HP left." % enemy_hp
	if not suggest_rematch:
		return detail
	for event in sim.events:
		if event.type != BattleEvent.Type.DEATH:
			continue
		var unit := sim.units[event.target]
		if unit.side == BattleSim.ATTACKER and not unit.is_beast():
			return (
				"%s\n%s (%s) fell first in round %d."
				% [detail, unit.troop.display_name, Screen.SLOT_NAMES[unit.slot], event.round_num]
			)
	return detail


## Attaches a "Your Team" / "Enemies" toggle row above `box` and returns it.
static func attach_side_tabs(box: VBoxContainer, on_pick: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "ReportSideTabs"
	row.add_theme_constant_override("separation", 6)
	var group := ButtonGroup.new()
	var allies := Screen.button("Your Team", on_pick.bind(BattleSim.ATTACKER))
	allies.name = "ReportAlliesTab"
	allies.toggle_mode = true
	allies.button_group = group
	allies.button_pressed = true
	allies.custom_minimum_size.y = 32
	allies.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var enemies := Screen.button("Enemies", on_pick.bind(BattleSim.DEFENDER))
	enemies.name = "ReportEnemiesTab"
	enemies.toggle_mode = true
	enemies.button_group = group
	enemies.custom_minimum_size.y = 32
	enemies.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(allies)
	row.add_child(enemies)
	var parent := box.get_parent()
	var insert_at := box.get_index()
	parent.add_child(row)
	parent.move_child(row, insert_at)
	var summary := Screen.label("", 13, Palette.MUTED)
	summary.name = "ReportSideSummary"
	parent.add_child(summary)
	parent.move_child(summary, insert_at + 1)
	return row


## One row per unit on `side`, in slot order. Each row's tooltip is its BattleStats.report line.
static func fill(
	box: VBoxContainer, units: Array[BattleUnit], stats: BattleStats, side: int
) -> void:
	var total_dmg := 0
	var total_heal := 0
	var total_kos := 0
	var scale := 1
	for unit in units:
		if unit.side == side:
			total_dmg += stats.damage[unit.id]
			total_heal += stats.healing[unit.id]
			total_kos += stats.kos[unit.id]
			scale = maxi(scale, maxi(stats.damage[unit.id], stats.healing[unit.id]))
	var summary := box.get_parent().get_node_or_null("ReportSideSummary") as Label
	if summary:
		summary.text = (
			"Total: %s dmg · %s healed · %d KO%s"
			% [
				Screen._format_amount(total_dmg),
				Screen._format_amount(total_heal),
				total_kos,
				"" if total_kos == 1 else "s",
			]
		)
	var lines := stats.report(side)
	var mvp := stats.mvp(side)
	var i := 0
	for unit in units:
		if unit.side != side or unit.is_beast():
			continue
		var row := _row(unit, stats, scale, unit.id == mvp)
		row.tooltip_text = lines[i]
		box.add_child(row)
		i += 1


static func _row(unit: BattleUnit, stats: BattleStats, scale: int, is_mvp: bool) -> HBoxContainer:
	var id := unit.id
	var row := HBoxContainer.new()
	row.name = "Report%d" % id
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 10)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(PORTRAIT, PORTRAIT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := Palette.panel_style(
		Palette.PANEL, Palette.GOLD if is_mvp else Palette.rarity(unit.troop.rarity), 8
	)
	style.set_border_width_all(2)
	style.set_content_margin_all(2)
	frame.add_theme_stylebox_override("panel", style)
	frame.add_child(Screen.portrait(unit.troop))
	row.add_child(frame)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation", 3)
	row.add_child(body)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 6)
	body.add_child(head)
	var title := Screen.label(unit.troop.display_name, 16, Palette.TEXT)
	title.add_theme_font_override("font", Palette.BOLD_FONT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title)
	if is_mvp:
		head.add_child(_tag("MVP", Palette.GOLD))
	if stats.kos[id]:
		head.add_child(_tag("%d KO" % stats.kos[id], Palette.BAD))
	if stats.taken[id]:
		head.add_child(Screen.label("took %d" % stats.taken[id], 13, Palette.MUTED))
	body.add_child(_bar(stats.damage[id], scale, DAMAGE_COLOR, "dmg"))
	if stats.healing[id]:
		body.add_child(_bar(stats.healing[id], scale, HEAL_COLOR, "heal"))
	if not unit.is_alive():
		row.modulate = Color(1, 1, 1, 0.7)
		head.add_child(_tag("down", Palette.MUTED))
	return row


static func _bar(value: int, scale: int, color: Color, unit_name: String) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 8)
	var bar := ProgressBar.new()
	bar.name = unit_name.capitalize() + "Bar"
	bar.max_value = scale
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 9)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Array in [
		["background", Palette.INK, Palette.LINE], ["fill", color, color.lightened(0.25)]
	]:
		var style := Palette.panel_style(part[1], part[2], 4)
		style.set_content_margin_all(0)
		bar.add_theme_stylebox_override(part[0], style)
	line.add_child(bar)
	var amount := Screen.label("%d %s" % [value, unit_name], 13, color if value else Palette.MUTED)
	amount.custom_minimum_size.x = 76
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(amount)
	return line


static func _tag(text: String, color: Color) -> PanelContainer:
	var tag := PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := Palette.panel_style(Color(color, 0.16), color, 6)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	tag.add_theme_stylebox_override("panel", style)
	var caption := Screen.label(text, 12, color)
	caption.add_theme_font_override("font", Palette.HEAVY_FONT)
	tag.add_child(caption)
	return tag


## "\nMVP: name (damage, healing, KOs)" for the player's best troop, or "" if none.
static func mvp_text(units: Array[BattleUnit], stats: BattleStats) -> String:
	var id := stats.mvp(BattleSim.ATTACKER)
	if id == -1:
		return ""
	var parts := PackedStringArray()
	if stats.damage[id]:
		parts.append("%d damage" % stats.damage[id])
	if stats.healing[id]:
		parts.append("%d healed" % stats.healing[id])
	if stats.kos[id]:
		parts.append("%d KO%s" % [stats.kos[id], "" if stats.kos[id] == 1 else "s"])
	return "\nMVP: %s (%s)" % [units[id].troop.display_name, ", ".join(parts)]


## Records a Colossus Trial score and describes it against the week's best and the record.
static func trial_text(save: PlayerSave, points: int, encounter_week: int) -> String:
	var record_before := save.trial_record
	var week := Ascent.week_now()
	var best := Trial.record(save, points, week, encounter_week)
	var text := "Damage dealt: %s" % Screen._format_amount(points)
	if encounter_week != week:
		text += "\nTrial week ended. This score does not count toward the new week."
		if points > record_before:
			text += "\nNew all-time record!"
		return text
	if points > record_before:
		return text + "\nNew all-time record!"
	if best:
		return text + "\nNew best this week!"
	return text + "\nBest this week: %s" % Screen._format_amount(save.trial_best)
