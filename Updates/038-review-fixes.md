# Update 038 – Fixes from the deep code review

Status: approved (2026-12-06)

Fixes for the review findings (thread "Review Game Code for Issues"):

- Ascent fights never offer Retry (it re-paid the cleared floor and could end the run).
- Rival Duels: if midnight passed before the click, the day is synced first and today's rivals are shown; no attempt is spent.
- Daily Missions draw from the full pool, so unlocking the Spire mid-day only swaps a mission in instead of re-rolling the day.
- Team suggestion compares slot order, so a better arrangement of the same four troops can be applied.
- BattleSim: a wiped side ends the fight before queued passives fire; no `HEAL` events for 0 healed; negative `HP_PCT` bonuses apply.
- Battle screen: omen/affix passives clear the last cast's recoil and tint.
- Saves: gear level keys must be plain numbers; levels above the gear cap are rejected.
- `gained.boss` is set only when the boss troop was new.

Not changed (low value, noted): stage list rebuild on every repeat win; `StageFlow.formation()` orders by base HP; validator pool-minimum checks; the short-circuit `or` in `GameState._ready()` (safe today).

Tests: Ascent Retry assertion in `spire_screen_test.gd` now expects it hidden.

## Tool check
Ran every script in `tools/` (validate refs/content/save, stage sim/tune/find_ref/scaffold/edit, boon_sim, playtest, spire_playtest, build_theme, verify). All worked. One bug: `edit_stage.py --level` accepted 0 or negative levels (scaffold already rejected them); it now exits with "--level must be positive".
