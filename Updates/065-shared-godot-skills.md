# 065: Godot skills for every agent

- **Date:** 2026-12-22
- **Status:** approved (2026-12-22)
- **Asked by the user:** Copy the Godot skills installed for Claude Code into a new folder in the project so other agents can use them, with a README on how to use them. Then keep only the skills worth having. Then check every README and fix what is outdated or wrong.

## Decisions

- Default: the folder is `.agents/skills/`, because Codex and Antigravity look there for project skills. Godot ignores dot-folders, so nothing is imported into the game.
- The user asked to keep only the skills worth having. Default selection: 21 of the 59 GodotPrompter 1.18.1 skills, copied unmodified. The plugin's agents and session hook are left out.
- Dropped because the game doesn't use them: 3D, XR, mobile, web, C#, GDExtension, multiplayer and servers, web services, physics, player controller, camera, AI navigation, `AnimationPlayer`, localization, procedural generation, editor plugins, and guides for addons that aren't installed.
- Dropped because the project already has its own answer: project setup, renderer choice, asset import, inventory, abilities, dialogue, state machine, event bus, components, dependency injection, math basics, brainstorming, mentor mode, and the plugin's bootstrap skill.
- Default: Claude Code keeps using the plugin.

## Changes

- Added `.agents/skills/`, `.agents/LICENSE` (MIT) and the [usage guide](../.agents/README.md).
- Pointed `AGENTS.md` at the folder and credited GodotPrompter in `CREDITS.md`.
- Checked all ten project READMEs against the code and data. Fixed old troop, stage, chapter and family counts, missing features and folders, how omens and affixes load, the Tier 4 drop rule, gate times, the chapter example that reused Chapter 4, and the status options in the update template.
