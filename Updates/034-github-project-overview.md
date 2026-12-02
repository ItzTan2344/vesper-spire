# 034: GitHub project overview

- **Date:** 2026-12-02
- **Status:** done, awaiting user approval
- **Asked by the user:** Bring the GitHub repository information up to date with the game.

## Decisions

- Default for this documentation update: lead with the playable campaign and the Spire, and show the current game in the README screenshots. Keep the source setup pinned to the project's Godot version.

## Changes

- Refreshed the [README](../README.md) with game modes, squad-building tools, and Windows source setup. The Spire and the latest navigation changes are documented in [Update 030](030-auto-improve-spire.md) and [Update 033](033-auto-improve-navigation.md).
- Replaced the battle and roster screenshots and swapped the older results image for the Tower floor preview. Captured the screens in Godot with muted audio and a disposable save.
- The GitHub About description now covers the campaign, Tower and Ascent.
- Verified the README links, image sizes and content counts. `python tools/verify.py` passed all 331 headless tests, import, lint, formatting, content validation and navigation smoke.
