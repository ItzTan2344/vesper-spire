# 001: Summon History and visible duplicates

- **Date:** 2026-11-20
- **Status:** approved (2026-11-20)
- **Asked by the user:** playtest feedback after M9: add a per-banner summon History, and make the Duplicates counter easier to find. Second playtest round (same update, user's choice): skill descriptions, troop roles, a turn-order bar, and fixing Repeat.

## Decisions
- **Summon History** (user choices): each banner keeps its **last 100** pulls in the save (`PlayerSave.history`, banner id → entries `{n, troop, result, time}`; `HISTORY_SIZE` const). Pull numbers keep counting after old entries drop off. A **History** button on the Summon screen opens a popup, newest first: pull number, troop name in rarity color, NEW/Duplicate/+Crystals, local date/time. Legendary rows are framed. Old saves without history load fine; malformed history rejects the save like other bad data.
- **Duplicates easier to see** (my default, small task): collection cards show a **+N pill** next to the stars when a troop has unspent duplicates (gold; **green** once they pay for the next star on their own). Troops details have a **Duplicates panel**: big count, "x / y duplicates for N★" and a progress bar (boss shard progress underneath). The Max-stars case says extra duplicates turn into Crystals.

## Changes
- `scripts/meta/player_save.gd`: `history`, `add_history`, `HISTORY_SIZE`, save/load validation.
- `scripts/meta/summon.gd`: records every pull.
- `scenes/summon/summon.gd`: History button and popup.
- `scenes/battle/troop_card.gd`, `scenes/ui/screen.gd`: the +N duplicates pill.
- `scenes/troops/troops.gd`: the Duplicates panel.
- `tools/capture.gd`: gives troops some duplicates and captures the History popup.
- Tests: 4 new (history recording, cap, save round trip/malformed, popup). 168 pass.

## Review fixes
- History entries also store `offset` (local UTC offset in seconds at pull time), so times stay right across daylight-saving changes. Older entries without it use the current offset. Offsets beyond ±14 h reject the save.
- Load validates **every** history entry, then keeps the last 100 (before, only the last 100 were checked).
- The History popup title shows the actual entry count, not always 100.
- Duplicates panel: the universal-shard hint shows how many shards are needed, and how many you have when that's not enough. At max stars, boss-shard progress says "next: Crystals" instead of "next duplicate".

## Second playtest round
- **Skill descriptions** (user: an info button that drops down next to each skill): an "i" toggle on every skill row and the passive on the Troops details panel. Text is generated from the skill's data by `SkillText.describe` (no hand-written text, so it can't go stale). Open descriptions stay open when the panel refreshes.
- **Roles** (user choices): Tank, Attacker, Support, Healer, Controller, **label only** (no battle effect). `TroopData.role` + `ROLES`; assigned to all 15 troops in the `.tres` files (my picks: Drowned Maw and Thorn Matriarch Tank; Ihara and Prefect Lumen Support; Dean Marrowtide, Pale Saint, Greenbook Freshman Healer; Ember Sealweaver Controller; the rest Attacker). Shown as a chip on the Troops details panel only.
- **Turn-order bar** (user): a strip under the top bar in battle showing the next 9 turns, current one gold-framed, blue = your side, red = enemy, "R2" marks a new round. Built from the event log's TURN_START events, so it is exactly the real order, dead troops drop out, and the sim is untouched. Chip shows initials; hover shows name and base SPD.
- **Repeat** (user): the infinite option is gone, only x5 and x10 remain. When a run ends a **Repeat results** popup lists the totals as reward chips (Gold, Crystals, XP potions, universal/boss shards, Gear), with a "Stopped by a loss" note. The bottom label now only shows the short "N wins" line.

### Changes
- New `scripts/meta/skill_text.gd`; `scripts/resources/troop_data.gd`, `data/troops/*.tres` (role); `scenes/troops/troops.gd` (role chip, info toggles); `scenes/battle/battle.gd` (turn bar); `scenes/stages/stages.gd` (no ENDLESS, results popup).
- Tests: +3 (roles valid, skill text, turn bar), Repeat tests updated. 171 pass, gdlint and format clean.
- Not visually checked in the GUI yet (headless only): bar placement under the top bar and the info toggle layout need a look.
