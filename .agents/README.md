# Godot skills for agents

21 of the 59 [GodotPrompter](https://github.com/jame581/GodotPrompter) skills (v1.18.1, MIT, [licence](LICENSE)): the ones that fit this game. They are here so agents other than Claude Code can use them. Each skill is a Markdown guide to one Godot topic: `skills/<name>/SKILL.md`, usually with extra detail in a `references/` folder.

## How to use

- **Claude Code:** don't read this copy. Use the plugin: `Skill: "godot-prompter:<name>"`.
- **Agents that scan `.agents/skills/`** (Codex, Antigravity): the skills should show up by themselves. Invoke them by name, without the `godot-prompter:` prefix.
- **Any other agent:** open the matching `skills/<name>/SKILL.md` and follow it. Read a `references/` file only when the skill points to it.

**Building a new Godot system:** load the matching skill first. **Changing a system the project already has:** follow the project's code; no skill needed.

## Which skill

| Task | Skill |
|---|---|
| Open design decisions, medium-to-big tasks only | `godot-grill` |
| Screens, themes, layouts, window sizes | `godot-ui`, `responsive-ui` |
| Battle HUD, health bars, damage numbers | `hud-system` |
| Motion and effects | `tween-animation`, `particles-vfx`, `shader-basics` |
| Custom drawing, canvas layers | `2d-essentials` |
| Sound | `audio-system` |
| Keyboard, mouse, gamepad | `input-handling` |
| Content `.tres` classes, saves | `resource-pattern`, `save-load` |
| Scene structure | `scene-organization` |
| GDScript idioms | `gdscript-patterns`, `gdscript-advanced` |
| Background loading and work | `multithreading` |
| Tests, bugs, speed, review | `godot-testing`, `godot-debugging`, `godot-optimization`, `godot-code-review` |
| Windows release build | `export-pipeline` |

## Project rules win

[AGENTS.md](../AGENTS.md) and `Updates/` override anything a skill says. In particular:

- Don't spawn subagents, even if a skill suggests it, unless the user asks.
- Record designs and plans in the current `Updates/` file, not `docs/plans/` or `DESIGN.md`.
- Skills may name other skills or agents that aren't in this folder. Ignore those mentions.

## Updating

Don't edit files in `skills/`: an update replaces them. Copy the same skill folders and `LICENSE` from the new release, then change the version above. If the game grows into a new area, such as localization, add that skill from the [upstream repo](https://github.com/jame581/GodotPrompter/tree/master/skills) and list it in the table.
