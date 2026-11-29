# 003: Index

- **Date:** 2026-11-25
- **Status:** approved (2026-11-25)
- **Asked by the user:** an Index section that lists every unit in the game, plus related content such as gear.

## Decisions
- **Numbering** (user): the Index is 003. The bot playtest plan moved from `003-plan.md` to `004-plan.md` and starts after this one is approved.
- **Unowned troops** (user): every troop shows in full from the start. Unowned cards are faded, the details show an Owned / Not owned yet chip, and the Troops tab has an "X / 15 collected" count.
- **Sections** (user): Troops, Gear, Families and Status effects. Stages/enemies stay on the Stages screen.
- **Troop page** (user): art card, rarity, role, element, family, base stats (Lv 1, 0★) and every skill and passive with its description always shown. No max-level stats.
- **Layout** (my default): one screen with four tab buttons. Troops reuses the Troops screen layout (card grid left, details right). Gear is a 3 × 3 grid by slot and tier, with stats, the stages that drop it and how many copies you own. Families shows each family's bonuses and its members as buttons that jump to the troop's page. Status effects lists each status and the shared rules (land chance, durations, re-applying replaces).
- **Hub** (my default): an Index tile between Team and Settings, with the check icon.
- **Status text** (my default): status names and descriptions live in `SkillText.STATUS_INFO`, next to the generated skill text. They are rules text, not balance numbers, so they aren't `.tres` data. A test makes sure every `EffectData.Status` has an entry.

## Changes
- New `scenes/index/index.tscn` + `index.gd`; Index link in `scenes/hub/hub.gd`.
- `SkillText`: `STATUS_INFO`, `STATUS_RULES` and `family_bonus()` (the bonus text moved here from `team.gd`, which now uses it).
- `Catalog.gear_sources(id)`: the chapter stages that drop a gear piece.
- `scenes/troops/troops.gd`: the stat grid became the static `stat_grid()`; `_family_name` and `_gear_stats` became public `family_name` and `gear_stats` so the Index can reuse them.
- `tools/capture.gd` screenshots the Index and its three other tabs.
- Tests: `content_test.gd` (every gear piece drops somewhere, every status and family bonus has text), `meta_screens_test.gd` (Index shows all 15 troops and the collected count, marks unowned, tabs work, family links open the troop; hub has an Index link). 177 tests pass.
