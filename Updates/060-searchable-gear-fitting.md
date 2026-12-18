# 060: Collection and campaign improvements

- **Date:** 2026-12-18
- **Status:** done, awaiting user approval
- **Asked by the user:** Start the feature loop on a branch from main while two other branches work in parallel. Continue all five iterations in this update before review.

## Decisions

- My defaults for this small Troops screen update. Open a scrollable, searchable list for the selected gear slot. Search names, sets, stats and wearers. Offer a filter for unequipped items and show the current item on the slot button.
- Keep the existing fitting preview and confirmation for equipping, transferring and removing gear.

## Iteration 1 — Searchable gear fitting

- Troops uses a scrollable fitting dialog in place of its gear slot dropdowns. The list shows each item's set, tier, enhanced stats and wearer, with a separate action to remove the current item.
- The scene regression test exercises the search and availability filter on two copies of the same item, cancels a transfer, then confirms equip and unequip with the expected set bonus.
- Inspected muted renders at 1280x720 and 1024x768. The search field, gear list and Close button fit at both sizes.
- Played through equipping and removing Oathbreaker Edge on a disposable save. Full verification passed with 421 Godot tests, 22 tool tests, import, content validation, navigation and input smoke, lint and format.

## Iteration 2 — Find affordable troop upgrades

- My default for the Troops screen. Filter to troops that can level up, star up, or upgrade a skill with current resources. The filter updates after spending and combines with the existing filters.
- Verified the Level up filter using pointer and keyboard input. The regression test covers eligibility after spending the last duplicate or losing access to XP potions, plus Reset. Full verification passed with 422 Godot tests and 22 tool tests.

## Iteration 3 — Campaign recruit checklist

- My defaults for Stages. List first-clear boss recruits across chapters, including whether the source is locked and how many shards a recruited boss has toward its next duplicate. Open the existing stage preview from each row.
- The walkthrough reaches a locked recruit stage from the checklist. A scene test also covers an owned boss with shards and checks that the locked source cannot be started.
- Full verification passed with 423 Godot tests and 22 tool tests.

## Iteration 4 — Search Summon History

- My defaults for the history dialog. Filter the selected banner's retained pulls by case-insensitive troop name and by rarity. Show matching pulls in their original newest-first order and keep the existing rarity totals.
- The regression test checks combined filtering, duplicate rows, ordering, resetting the query and banner isolation.
- Opened History after a ten-pull on a disposable save. Full verification passed with 424 Godot tests and 22 tool tests.

## Iteration 5 — Return to recruit scouting

- My defaults for the final polish pass. Closing a stage preview opened from Campaign Recruits brings the checklist back at the same scroll position. Widened Summon History so long names, rarity, results and dates fit together.
- Regression coverage checks the scroll position and the normal close action when opening a stage directly. The fresh-save walkthrough also tested Escape and the Back to Recruits button.
- Inspected muted gear, campaign recruit and summon history dialogs at 1280x720 and 1024x768. Sent a keyboard event to the rendered History window and verified the search removed a nonmatching pull.
- Final full verification passed with 424 Godot tests, 22 tool tests, lint, formatting, content validation and both smoke checks.
