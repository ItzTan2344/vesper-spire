# Update 014 — Game Designer

## Iteration 1 — Team picker

Candidates:

1. Show each assigned troop’s current slot in the picker so players can predict which slot will become empty. Selected for its direct benefit during team editing.
2. Open the next fight from the Hub hint to save a navigation step. Deferred because it would skip the stage preview.
3. Show family names in the Team picker to help players assemble bonuses. Deferred until the picker can show those names alongside levels and stars without crowding the list.

**Kept.** The Team dropdown prefixes troops assigned to another slot with that slot’s name. The current selection and unassigned troops keep the existing label. The screen explains that selecting an assigned troop moves it. The existing scene test checks the original slot label, the move, and the labels after refresh.

**Verification.** Reviewed the chapter playtest report. Baseline and final `python tools/check.py` both passed all 213 tests, import, lint, and formatting. The new assertions failed on the original UI, then `python tools/playtest.py smoke` passed with the change. The patch passed Git’s apply check against Game Maker’s worktree. In a rendered 1280 × 720 preview using a separate save, the Middle B dropdown showed the full Front, Back, and Middle A labels. Selecting Cinder Ghoul moved its card into Middle B and visibly emptied Front.

**Handoff.** The change is uncommitted on the existing designer checkout. Apply `docs/auto-improve-game-designer.patch` in the integration worktree and include this iteration in Update 014. No reverts or decisions needed from the user. Stopped after one iteration because the other candidates require more UI design than their immediate benefit warrants.
