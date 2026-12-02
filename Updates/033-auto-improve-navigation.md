# 033: Roster, gear and battle navigation

- **Date:** 2026-12-02
- **Status:** in progress
- **Asked by the user:** Follow `loop/loop-v2.md` and choose improvements to Vesper Spire.

## Decisions

- Use the new `auto-improve` branch from `a557252`. Keep the five iterations in this update, as in earlier loop runs.
- Keep the work within existing screens and rules. Use headless game sessions with disposable saves for interaction tests.
- Baseline `python tools/verify.py` passed on `a557252` with 329 headless cases, import, lint, formatting, content validation and navigation smoke.

## Changes

### Iteration 1 · Search while building a team

- The Team screen lists every owned troop in every slot picker. The full roster makes finding one troop slow.
- Users can now find a troop by name in all four formation pickers.
- Users can now sort formation candidates by level.
- Users can now shortlist troops for one formation slot.
- Picked name search because it gets players directly to a known troop. Default: one case-insensitive search for all slots, with the current occupant, empty choice and swap actions still available. [Fire Emblem Heroes' Team search help](https://faq.fire-emblem-heroes.com/hc/en-us/articles/9586216217369-I-can-t-find-a-Hero-I-obtained-What-should-I-do)
- The headless scene test enters a spaced, mixed-case name and moves the match to Front. The muted rendered capture loaded the Team screen with the full roster and confirmed the search fits above the formation.
- Full gate passed with 330 test cases.

### Iteration 2 · Gear fitting preview

- Selecting a piece on Troops immediately moved it, and its individual bonuses did not show the effect of forming or breaking a set.
- Users can now see their actual stat changes and confirm before moving or removing gear.
- Users can now filter equipment by set.
- Users can now inspect which troops are wearing copies of a piece from the Gear Index.
- Picked the fitting preview because it answers the question at the point of equip. Default: compare the recipient's current and proposed stats, including set bonuses, and identify the previous wearer when gear would transfer. [RAID's Fitting Room](https://raid-support.plarium.com/hc/en-us/articles/14525012605852-Guide-Gear-Presets)
- Extended the gear scene test to cover a set bonus, cancel, transfer and removal. A muted rendered run opened the preview, showed the HP, ATK and DEF changes and confirmed the transfer.
- Full gate passed with 330 test cases.

### Iteration 3 · Jump to a Tower floor

- The Tower capture showed only adjacent arrows and a return to the frontier. Inspecting floor 5 from floor 25 takes 20 steps.
- Users can now jump directly to an unlocked Tower floor.
- Users can now browse Tower boss floors by milestone.
- Users can now preview two Tower floors side by side.
- Picked direct floor entry because it works equally well for farming and inspecting old fights. Default: accept floors 1 through the next uncleared floor, preserve the selected Tower floor while inspecting Ascent and keep Ascent tied to its current run floor. [Final Fantasy XIV's unlocked Deep Dungeon entry points](https://na.finalfantasyxiv.com/lodestone/playguide/contentsguide/deepdungeon/)
- The scene test submits a locked floor and an oversized input, then jumps to a cleared floor and switches modes. A muted rendered run jumped from Floor 25 to the Floor 15 boss preview. Input checks the range before parsing to avoid Godot's integer overflow diagnostic.
- Full gate passed with 331 test cases.

### Iteration 4 · Filter the Combat Log by round

- The rendered log starts at the newest events. Searching for a round found its heading but left no way to isolate the actions in it.
- Users can now inspect the events of one round and search within it.
- Users can now export visible combat log lines.
- Users can now read a list of skill casts across the fight.
- Picked the round filter for investigating when a fight turned. Default: list only rounds playback has reached, show pre-round events under Setup when present, and combine the chosen round with the existing search. A new fight starts on All rounds. [Warcraft Logs' encounter-phase filter](https://tw.warcraftlogs.com/v2-api-docs/warcraft/reportcomponentfilter.doc.html)
- The battle scene test checks that Round 2 is absent before playback reaches it, available after Skip, filtered together with text and cleared on retry. The muted render showed the Round 2 actions and kept the search and round controls side by side.
- Full gate passed with 331 test cases.
