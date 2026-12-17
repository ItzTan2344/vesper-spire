# 053: Faster Index screen

- **Date:** 2026-12-17
- **Status:** approved (2026-12-17)
- **Asked by the user:** The Index tab uses a lot of resources and time to load and sometimes hitches. Check it and optimize it, on a branch off `main`.

## Decisions
- **Cause (measured headless):** The Troops tab built all 56 `TroopCard`s (51 nodes each, ~2,850 nodes) in one frame and loaded all 56 portraits on the main thread (~180 ms cold). Every tab switch rebuilt the whole page, so coming back to Troops cost ~170 ms again.
- **Keep the Troops page across tab switches (agent default for small task):** `show_tab()` only hides or shows the Troops page. A full `refresh()`, which runs when the save changes, still rebuilds it so owned marks stay correct.
- **Build cards a few per frame (agent default for small task):** 9 cards (3 visible rows) per frame from `_process`, not a coroutine, so closing the screen mid-build can't resume on a freed node. Cards built later pick up the current selection.
- **Load portraits on worker threads (agent default for small task):** `TroopData.request_art()` starts a threaded load, and the lazy `art` getter collects it. The Index claims any loads left unclaimed when it rebuilds or closes, so no load task is orphaned. Headless runs skip threaded loading because the dummy renderer's texture table isn't thread-safe: it made `smoke-nav` flaky with `Parameter "t" is null`. A rendered GL check loaded all 56 portraits with no errors.
- `CARDS_PER_FRAME` is a UI pacing constant, not a balance number, so it stays in the script.

## Changes
- `scenes/index/index.gd`: cached Troops page, per-frame card building, threaded portrait requests, in-place `select()` and `show_troop()`.
- `scripts/resources/troop_data.gd`: `request_art()` and the threaded path in the `art` getter.
- `tests/scenes/meta_screens_test.gd`: the card-count test waits for the staggered build, and the tabs test checks that the page is kept across switches and rebuilt on a save change.

Measured with `python tools/bench.py scenes --screens index --runs 5` (first frame): avg 186 ms → 96 ms, worst 407 ms → 131 ms. Returning to the Troops tab: ~168 ms → ~45 ms. On a cold first visit, the remaining cards cost ~50 ms per frame over about 6 frames.
