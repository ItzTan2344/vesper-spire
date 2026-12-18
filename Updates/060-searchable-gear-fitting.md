# 060: Searchable gear fitting

- **Date:** 2026-12-18
- **Status:** done, awaiting user approval
- **Asked by the user:** Start the feature loop on a branch from main while two other branches work in parallel.

## Decisions

- My defaults for this small Troops screen update. Open a scrollable, searchable list for the selected gear slot. Search names, sets, stats and wearers. Offer a filter for unequipped items and show the current item on the slot button.
- Keep the existing fitting preview and confirmation for equipping, transferring and removing gear.

## Changes

- Troops uses a scrollable fitting dialog in place of its gear slot dropdowns. The list shows each item's set, tier, enhanced stats and wearer, with a separate action to remove the current item.
- The scene regression test exercises the search and availability filter on two copies of the same item, cancels a transfer, then confirms equip and unequip with the expected set bonus.
- Inspected muted renders at 1280x720 and 1024x768. The search field, gear list and Close button fit at both sizes.
- Played through equipping and removing Oathbreaker Edge on a disposable save. Full verification passed with 421 Godot tests, 22 tool tests, import, content validation, navigation and input smoke, lint and format.
