# Improvement log

Ideas the auto-improve loop (`loop/loop-v2.md`) carries from one run to the next. The
record of each run is its numbered file in `Updates/`.

## Update 023

- Find where to recruit any troop in the Index. Open the Standard Banner or inspect the boss stage that awards it on first clear. [Run notes](Updates/023-auto-improve-2026-12-01.md)
- See the rarity breakdown for the pulls retained in Summon History.
- Filter the campaign by a specific gear drop, then preview or farm its stages.
- Swap two deployed troops directly from the Team slot picker.
- Search the Combat Log during playback or from the results screen.

## Update 022

- Gear drop sources in the Index open their stage previews. Browse the source chapter and inspect its requirements before starting a fight. [Run notes](Updates/022-auto-improve-2026-11-30.md)
- Summon Rate Details lists the next-pull odds for each troop and accounts for family focus and pity.
- Pause and resume battle playback to inspect the board and Combat Log at your own pace.
- Mark favorite troops and filter the collection down to that shortlist. Marks persist in the save.
- Compare any two owned troops side by side with their current levels and gear.

## Needs user decision
- **Achievements or milestone rewards** (020): the new Records counters could unlock one-time crystal or shard rewards (for example "Win 50 battles"). That adds income, so it is an economy and balance call.
- **An endless or tower mode** for players who finish Chapter 3 (020): a new system with its own rewards. Medium-to-big scope.
- **"Suggest best team"** on the Team screen (015, still open): it would now be easy to build on the matchup counts from 020, but it changes how players pick teams.

## Decided
- **Greedy bot stall on 3-10** (seed 16, attempt limit; `playtest.py` exits 100 at 79/80): **keep 3-10 as is** (user, 2026-11-29). Expect this one stall; don't retune 3-10 for it.

## Ideas for later
- Show the matchup counts on the Team screen against the next stage, so team edits show their effect immediately (020 iteration 3 put them only in the stage preview).
- Combat log: tint enemy lines and add a filter (only my team, only KOs). 020 iteration 2 keeps it plain text.
- Make the Hub badges clickable straight to the right troop (020 iteration 1 only links the screen).
- ~~**Stages screen overflows at 1280 px** (from the 014 visual run): each row's third button and the top-right currency bar are cut off at the right edge. Game Designer lane.~~ **Done** in 95b59d0.
- ~~Full per-troop battle breakdown on the results panel.~~ **Done** in 015 (shown directly under the MVP line).
- Show family names in the Team picker without crowding it (Game Designer).
- Open the next fight from the Hub hint while keeping the stage preview (Game Designer).
- ~~A stage power estimate on the Stages screen.~~ **Done** in 015 as a Win ~N% chip on the next stage. It could also show on cleared stages for Repeat, but that needs a cache (an estimate costs ~70 ms per stage).
- ~~**Settings speed buttons** (Bug Fixer, confirmed): 2x and 3x can both look pressed because they have no shared `ButtonGroup`. The fix is about 2 lines in `scenes/settings/settings.gd`. Waiting for Game Designer's OK.~~ **Done** in 95b59d0.
- ~~**Stop tracking `tools/__pycache__/`.**~~ **Done** (user OK, 2026-11-29).
- ~~**Point AGENTS.md at `tools/verify.py`** and `tools/README.md`.~~ **Done** (user OK, 2026-11-29).
- A "suggest best team" button on the Team screen (015 candidate). It changes how players choose teams, so it may be a gameplay decision.
- A Repeat summary that says how many fights were lost (015 candidate).
- Mark which troops are on the active team in the Troops list, and keep the detail scroll position after an upgrade (Game Designer, 015).

- Show the missing crystal amount for an unaffordable summon.
- Show the summon history retention limit in the History dialog.
