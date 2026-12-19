# 062: Deep game review

- **Date:** 2026-12-19
- **Status:** approved (2026-12-19)
- **Asked by the user:** Review the game deeply and report findings with proofs of concept. Then fix all nine findings with regression coverage.

## Decisions

Reviewed commit `39d1fc9` with two additional reviewers. Focused on player progress, save recovery, team management, battle simulation and playback, and weekly rotation. Used Godot 4.7.2 headless with disposable user data. Severity weighs impact and how easily a player can reach the fault. The findings below describe the original commit. The follow-up fixes are in this same update.

## Changes

Before the fixes, `python tools/verify.py` passed in 139 seconds with 436 game tests, 22 tool tests, import, content checks, navigation and input smoke tests, lint and formatting. The probe below runs separately. No rendered or export testing.

## Fixes and regression coverage

- Reject saves with no owned troops at the file boundary. Retain the existing backup path and test recovery from an empty JSON object through a second save and reload.
- Sync the daily baseline before paid summons, troop upgrades, battle resolution and Repeat. Keep the pure simulation functions independent of the live calendar.
- Clear the report when starting a fight. On retreat keep the loss, hide report tabs and omit the unfinished battle from History and Replay. Test the rematch report and a would-be victory separately.
- Sort Legendary IDs by text. Credit a previous week's attempt only toward the all-time record and refresh the boss on Retry. Test the full rotation and a stale fight with a current best already set.
- Use separate playback units with battle-start bonuses. Apply the same Territory rules during simulation and playback. Test cards and inspector at the opening, deployment and expiry.
- Keep Undo after a no-op Auto-Gear click. Show Execute's configured damage cost on Team without changing its multiplier. Test both controls.
- Let the gear preview close for a frame before reopening the picker in the existing scene test. This prevents an exclusive-window error from back-to-back simulated clicks.

## Final verification

The first full run exposed a Legendary cut-in regression. Skill banners and animation now use the same troop metadata, while cooldowns use playback bonuses. The 22 focused gear and effects tests passed without the window error. The final `python tools/verify.py` passed in 107 seconds with 441 game tests, 22 tool tests, import, content validation, both smoke checks, lint and formatting.

The isolated probe recovered all 12 troops, credited ten pulls, matched all three expected bosses, kept an old Trial out of the new weekly best, and recorded one loss with no replay. Both opening ATK readings were 230, Undo survived both clicks, the tooltip showed 18% less damage, and the retreat report had zero rows.

## High impact

### 1. An incomplete primary save can destroy a valid recovery copy

[PlayerSave.from_dict](../scripts/meta/player_save.gd#L270) supplies defaults for missing fields. [GameState](../scripts/autoload/game_state.gd#L160) accepts an empty roster because every check iterates over empty collections. Put a valid save in `probe.json.previous` and write `{}` to `probe.json`. Loading succeeds with **zero troops** instead of recovering the roster. The next [save](../scripts/autoload/game_state.gd#L112) rotates the empty primary over the good copy and deletes the recovery file. The probe printed `load true troops 0 previous troops 10` and `previous exists false`.

This requires an already incomplete but parseable primary. I did not observe normal gameplay creating one. Reject impossible player states at the file boundary before rotation, preserving supported legacy saves. Extend the interrupted-replace test with this case.

## Medium impact

### 2. The first action after midnight loses daily mission credit

Leave Summon open across midnight and pull ten before any other save. [Summon](../scenes/summon/summon.gd#L599) spends the crystals and increments the counter before [commit](../scripts/autoload/game_state.gd#L55) takes the [new baseline](../scripts/meta/missions.gd#L14). Simulating yesterday's save day produced `total_pulls=10`, `daily_base.SUMMON=10` and active `summon_one=0` on day 20806. The troops were received. Capture the new day's baseline before changing any tracked counters, including battle and level totals.

### 3. Retreat after changing teams can break the enemy report

Keep only Cinder Ghoul in slot 0. Skip stage 1 with seed 42, choose Suggest Team, accept Use team & retry, retreat, then select Enemies. [Start](../scenes/battle/battle.gd#L169) retains the old report. Retreat bypasses the [stats rebuild](../scenes/battle/battle.gd#L568). The new six-unit fight reads the old four-unit dictionary at [BattleReport.fill](../scenes/battle/battle_report.gd#L75), producing `Out of bounds get index '4'`. This is a script error, not an observed process crash. Reset the report on start and either hide it on retreat or build it from played events.

### 4. A retreat becomes a win in History

Retreat immediately on stage 1 with a fresh team and seed 7. [Retreat](../scenes/battle/battle.gd#L274) charges one loss, but [History](../scripts/meta/battle_history.gd#L44) records the precomputed winner. The probe printed `losses 1 history won true` and Replay showed **Victory!** No victory payout was observed. Skip incomplete battles or explicitly record a retreat and its playback endpoint.

### 5. Weekly bosses depend on resource load order

[Trial.boss](../scripts/meta/trial.gd#L13) sorts StringName keys directly. [Update 040](040-auto-improve-feature-run.md#L40) specifies ID order. Week 2972 should select `pale_saint` by text order. The combined probe selected `astral_hierarch`. A minimal probe printing only the same lookup returned `dean_marrowtide`, then `astral_hierarch` after adding an otherwise unused top-level `const PREINTERN = [&"ihara"]`. Identical launches can be stable. The issue is sensitivity to intern order. Compare String values as Spire does and test the rotation against a text-sorted list.

### 6. Last week's Trial can set this week's best

Pause across a weekly reset and finish, or supply last week's stage as the pending fight. With seed 7, the probe printed `stage 2971 credited 2972 best 1791`. [The result screen](../scenes/battle/battle.gd#L578) passes only points to [trial_text](../scenes/battle/battle_report.gd#L210), so Trial.record defaults to the current week. Retry also reuses the old stage. Check the encounter week before updating the weekly record, preserve eligible all-time scores and refresh stale retries.

### 7. Round one can display a future Territory bonus

Run Prism Binder against Mist Initiate. Open the inspector after the first event, before any Territory deployment. Seed 1 shows ATK **230**, seed 8 **258**. [Battle playback](../scenes/battle/battle.gd#L220) passes fully simulated units to the [inspector](../scenes/battle/unit_inspector.gd#L205). Disabling status modifiers still includes the final Territory bonus. Start from initial stats and apply deployment and expiry events during playback. This demonstrates a display error only.

## Lower impact

### 8. A second Auto-Gear click discards Undo

Add one `weapon_t3` to a fresh save. Press Auto-Gear twice without leaving Team. Cinder Ghoul retains the weapon both times. Undo goes from enabled to disabled. The [zero-change branch](../scenes/team/team.gd#L385) clears the snapshot despite [Update 040](040-auto-improve-feature-run.md#L58). Preserve the previous snapshot on a no-op.

### 9. Execute hides its single-target damage penalty

Run Mist Initiate against itself with seed 3. The first allied hit deals **313** with Vanguard and **257** with Execute, even with only one target. The [multiplier](../scripts/battle/battle_sim.gd#L220) is intentional. The [Team summary](../scripts/meta/tactics.gd#L10) describes only the targeting advantage. Show the 18% cost using [the configured multiplier](../data/balance.tres#L81).

## Reproduction

From the project root run this PowerShell block. It extracts the probe from this report and directs Godot to a temporary profile. The final case triggers the report error on the original code. The corrupt-save diagnostic for the empty object is expected after the fix. Omit `-- rematch` to skip it. Mission selection depends on the local day. Boss names, scores and random summon roster sizes may vary.

```powershell
@'
import os, pathlib, subprocess, tempfile
report = pathlib.Path("Updates/062-deep-review.md").read_text(encoding="utf-8-sig")
code = report.split("```gdscript\n", 1)[1].split("\n```", 1)[0]
engine = os.getenv("GODOT_PATH", r"D:\Game\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe")
with tempfile.TemporaryDirectory() as tmp:
    script = pathlib.Path(tmp) / "probe.gd"
    script.write_text(code, encoding="utf-8")
    subprocess.run([engine, "--headless", "--audio-driver", "Dummy", "--script", str(script),
                    "--quit-after", "120", "--", "rematch"],
                   env=dict(os.environ, APPDATA=tmp, VS_PROBE_DIR=tmp), check=True)
'@ | python -
```

```gdscript
extends SceneTree

func _initialize() -> void:
	call_deferred("probe")

func probe() -> void:
	var g = root.get_node("GameState")
	if not OS.get_user_data_dir().replace("\\","/").begins_with(OS.get_environment("VS_PROBE_DIR").replace("\\","/") + "/") or OS.get_environment("VS_PROBE_DIR").is_empty():
		quit(1)
		return
	g.new_game()
	var c: Catalog = g.catalog
	var s: PlayerSave = g.save
	var today := Clock.today()
	Missions.sync(s, today - 1)
	s.crystals = c.banner.cost * 10
	var summon = load("res://scenes/summon/summon.tscn").instantiate()
	root.add_child(summon)
	summon.pull(10)
	summon.queue_free()
	await process_frame
	print("pulls ", s.total_pulls, " base ", s.daily_base)
	for m in Missions.for_day(s, c, today):
		print(m.id, " ", Missions.progress(s,m))
	var ids := c.troops.keys().filter(func(id): return c.troops[id].rarity == &"legendary")
	ids.sort_custom(func(a,b): return String(a) < String(b))
	for w in [2972,2973,2974]:
		print(w, " expected ",ids[w % ids.size()], " actual ",Trial.boss(c,w).id)
	g.pending_stage = Trial.stage_for(c, Ascent.week_now()-1)
	var b = load("res://scenes/battle/battle.tscn").instantiate()
	b.battle_seed = 7
	root.add_child(b)
	b.skip()
	print("stage ",b.stage.trial_week," credited ",s.trial_week," best ",s.trial_best)
	b.queue_free()
	await process_frame
	g.new_game()
	g.pending_stage = c.stages[0]
	b = load("res://scenes/battle/battle.tscn").instantiate()
	b.battle_seed = 7
	root.add_child(b)
	b.retreat()
	print("losses ",g.save.battles_lost," history size ",g.save.battle_history.size())
	if not g.save.battle_history.is_empty():
		print("history won ",g.save.battle_history.back().won)
		b._on_watch_replay()
		b.skip()
		print("replay ",b.get_node("%ResultTitle").text)
	b.queue_free()
	await process_frame
	var uid = g.save.add_gear(&"weapon_t3")
	var team = load("res://scenes/team/team.tscn").instantiate()
	root.add_child(team)
	team.show_tab(2)
	print(team.find_child("Tactic_execute",true,false).tooltip_text)
	for i in 2:
		team.find_child("AutoGear", true, false).pressed.emit()
		await process_frame
		print("owner ",g.save.gear_owner(uid)," undo disabled ",team.find_child("UndoGear", true, false).disabled)
	team.queue_free()
	await process_frame
	for n in [1,8]:
		b = load("res://scenes/battle/battle.tscn").instantiate()
		b.attackers = [c.troops[&"prism_binder"]] as Array[TroopData]
		b.defenders = [c.troops[&"mist_initiate"]] as Array[TroopData]
		b.battle_seed = n
		root.add_child(b)
		b._inspector.toggle(0)
		print("seed ",n," shown ",b._shown_events," ATK ",b._inspector.find_children("*","Label",true,false)[5].text)
		b.queue_free()
		await process_frame
	for tactic in [&"", &"execute"]:
		var t: TroopData = c.troops[&"mist_initiate"]
		var sim := BattleSim.new([t],[t],3)
		sim.tactic = tactic
		for e in sim.run():
			if e.type == BattleEvent.Type.DAMAGE and e.actor == 0:
				print("tactic ",tactic," damage ",e.amount)
				break
	g.save_path = "user://probe.json"
	var f := FileAccess.open(g.save_path+".previous",FileAccess.WRITE)
	f.store_string(JSON.stringify(s.to_dict()))
	f.close()
	f = FileAccess.open(g.save_path,FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	print("load ",g.load_game()," troops ",g.save.troops.size()," previous troops ",s.troops.size())
	g.commit()
	print("previous exists ",FileAccess.file_exists(g.save_path+".previous"))
	if OS.get_cmdline_user_args().has("rematch"):
		g.new_game()
		for i in [1,2,3]:
			g.save.set_team_slot(i,&"")
		g.pending_stage = c.stages[0]
		b = load("res://scenes/battle/battle.tscn").instantiate()
		b.battle_seed = 42
		root.add_child(b)
		b.skip()
		b._on_suggest_rematch()
		var d = b.get_node("TeamSuggestion")
		d.confirmed.emit()
		d.hide()
		await process_frame
		await process_frame
		b.retreat()
		b.find_child("ReportEnemiesTab",true,false).pressed.emit()
		print("retreat report rows ", b.get_node("%ReportRows").get_child_count())
	quit()
```
