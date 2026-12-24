# 077: Repeat limits and a smaller Pale Saint

- **Date:** 2026-12-24
- **Status:** approved (2026-12-24)
- **Asked by the user:** the early game gives too many resources. Repeat is far too strong, so limit it, and make Pale Saint a bit weaker for beginners.

## Why
The user's save had 265 wins with 5 stages cleared. Around 80 instant repeats of 1-4 took Pale Saint to 7 stars and level 59. Gold was fully spent, so stage gold was not the problem.

## Decisions
- **Daily shard limit (user):** the first 5 wins on a stage each day pay its boss shards and Universal shards. Further wins still pay Gold, XP potions and gear.
- **Limit details (me, default):** it applies per stage to every campaign stage that pays shards, including normal ones, so they can't be farmed around it. The first clear counts as one of the 5. It resets with the daily missions at local midnight. The Spire and Ascent are unchanged.
- **No Crystals from repeats (user):** a stage's Crystals are only paid on its first clear. The first-clear total is unchanged.
- **Gold and XP potions unchanged (user).**
- **Pale Saint ATK 330 -> 315 (user asked, me the amount):** this lowers the damage and both heals. Mean mixed win rate at level 11 goes from 53% to 48%. 300 was tried and rejected: 44%, and the 1-4 boss fight became too easy.
- **Later chapters (me, default):** with the limit, some test accounts ran out of star-ups around the chapter 2 and 3 bosses. As the stage guide advises, 2-5, 2-6, 2-8, 2-9 and every normal chapter 3 stage now pay 1 Universal shard, as chapter 4 already did. Chapter 1 pays no more than before.
- **Four stage levels (me, default):** 3-6 80 -> 81, 4-1 122 -> 125, 4-2 124 -> 126, 4-3 126 -> 128, because accounts arrived there slightly stronger.
- **The pacing gate now has days (me, default):** its accounts used to play the whole campaign in one endless day. They now end the day after 20 wins and collect finished daily missions through the real `Missions` code. The pass limits are unchanged. The playtest bots do the same.
- **Existing saves keep what they have (me, default).** Old saves start with a full daily limit.

## Changes
- `scripts/meta/stage_flow.gd`, `missions.gd`, `player_save.gd`: the limit, `shard_wins_left` and the saved `daily_shard_wins`.
- `scripts/resources/balance_data.gd`, `data/balance.tres`: `shard_wins_per_day`.
- `scenes/stages/`: the stage panel and preview show the shard wins left today, and stop listing Crystals on a cleared stage.
- `data/troops/pale_saint.tres` and the stages above.
- `tests/content/pacing_test.gd`, `tools/playtest_bot.gd`: the day cycle.
- Tests: the limit, its reset and its save round trip, Crystals on first clear only, and the panel text.
