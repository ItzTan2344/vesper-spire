# 078: Sound and music

- **Date:** 2026-12-24
- **Status:** approved (2026-12-24)
- **Asked by the user:** work on the game's audio, because the sound effects hurt to listen to.

## The problem
The 14 old effects were up to about 30 dB apart in average level. `crit` peaked above full scale (+2 dB), `click`, `resist` and `status` were 10-30 ms ticks, and every skill shared one sound. There was no music.

## Decisions
- **User:** effects and music, soft magical effects, moonlit orchestral music. Battle sounds (abilities, projectiles) matter most. The music choice is left to me.
- **Mine:**
  - A skill's sound follows what is on screen: a cast per element, an extra layer for storm, barrage, column and execute skills, and an impact per element on the first hit. Skills on allies share one ward sound.
  - Rare moments are louder than frequent ones. Loudness targets are in `SOUNDS` in `tools/audio/build_sfx.py`.
  - Tonal effects use only a few notes from the battle music's key, so they never clash with each other.
  - Basic attacks and hits have three takes each. The same sound can't restart within 50 ms.
  - At 2x and 3x, cast sounds skip part of their swell so the release still matches the projectile.
  - Menus, battles and boss battles (`is_boss`) have a track each. Menu music carries on between screens and returns with the results.
  - Music dips slightly under loud effects. A limiter stops clipping.
  - Settings and the battle menu have Volume, Music and Effects sliders. Old saves start with the new ones at 100%.
  - The music is CC BY 3.0, so its credit in `CREDITS.md` must stay, and a public release needs it too.

- **Added after approval, at the user's request:** a Credits section in Settings that opens a scrollable list of the artists, with links and licence notices.

## Changes
- `scenes/settings/credits_dialog.gd`: the in-game credits. Keep it in step with `CREDITS.md`.
- `tools/audio/`: the sound recipes and their CC0 source recordings.
- `assets/sfx/` rebuilt (42 files), `assets/music/` added (3 loops, about 6 MB).
- `Sfx`: takes, repeat gap, start offset, `play_music`. `default_bus_layout.tres`: Music bus, ducking, limiter.
- `battle.gd`, `battle_fx.gd`, `battle_results.gd`, `missions.gd`, `screen.gd`: sound hooks.
- `PlayerSave.music_volume` and `sfx_volume`, `SettingRows.volumes`.
- Tests: music switching, repeat gap, every runtime-built sound name exists, music loops, volumes survive a save.
- Checked by recording real battles at 1x and 3x and measuring them. The user then approved them by ear.
