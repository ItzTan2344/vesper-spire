# 081: Album and clockwork

- **Date:** 2026-12-25
- **Status:** approved (2026-12-25)
- **Asked by the user:** start 081, the second half of the menu rooms begun in 080: Troops and Settings.

## Decisions
- **User:** approved the mockups with 080 (2026-12-25), and asked for spinning cog wheels in Settings.
- **Mine:**
  - **Troops** is a card album: green cloth, a framed page and brass photo corners. The cards keep their normal look instead of the mockup's plainer ones, so they match every other screen.
  - The picked troop stands under the arch from Rival Duels, with its stats in two rows beside it. "In team" is a tag at the foot of the arch.
  - Each skill has a round badge: the element for skill 1, the role for skill 2, the family for the passive.
  - The picture rises into the arch when another troop is picked, and gold flakes fly after an upgrade.
  - **Settings** is one plate in front of two trains of three meshed cogs. A tooth passes about once a second.
  - Volumes are dials: drag, scroll or use the arrow keys. The battle menu keeps its sliders, since it has less room.
  - Credits and Reset save sit side by side without their own headings.
  - Reduce effects stops the cogs, the picture's entrance and the flakes.
  - No new sounds.

## Changes
- `scenes/troops/`: `album.gd`, `troop_hero.gd`; `troops.gd` uses them.
- `scenes/settings/`: `clockwork.gd`, `volume_dial.gd`; `settings.gd` is laid out on the plate.
- Removed `art_fade.gdshader`: only the old Troops header used it.
- Tests: the dial follows the mouse and stays put in its gap, cogs stay meshed as they turn, cogs stop with Reduce effects.
- Checked by eye at 1280x720, 1706x720 and 1280x960.
