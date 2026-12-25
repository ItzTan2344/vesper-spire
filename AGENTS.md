# Agent instructions

Read the Updates index before doing anything, then the updates your task touches, newest first. `Updates/` is the source of truth for design decisions. The frozen v1 spec is in Update 000, and each newer numbered file overrides older ones. [Updates index](Updates/README.md)

## Working rules
- **Never spawn subagents, delegates or child agents in any form unless the user asks.** If a task seems to need them, explain why and wait for approval first.
- Work **one update at a time**. Every piece of work gets its own numbered file in `Updates/` (format in `Updates/README.md`), and goes in the README index. Don't start the next update until the user approves the current one.
- When another agent is using the checkout, work in a git worktree at `D:\vesper_spire-<branch>`. After its branch is merged, remove the worktree with `git worktree remove` and delete the local branch. Leave no files behind.
- If you need a design decision `Updates/` doesn't cover, don't invent one silently. Record each new decision in the current update file. How to settle it depends on size:
  - **Small tasks** (tweaks, fixes, one screen or script, small content): pick a sensible default, note it in the current update file, and tell the user afterwards. Don't ask.
  - **Small-to-medium tasks** (a contained feature inside an existing system, or a choice with limited gameplay impact): ask the user a short direct question.
  - **Medium-to-big tasks** (a new update or system, or a choice that changes gameplay, balance or scope): ask the user first.
  - Use `godot-grill` **only for medium-to-big tasks**. Never use it for small or small-to-medium ones.
- Battle and meta logic stay pure GDScript (`RefCounted`, no Node code), so it can be tested headless. Scenes only display state and play back battle event logs.
- Content (troops, skills, gear, stages, banners, balance numbers) lives in `.tres` Resources under `res://data/`. Never hard-code balance numbers in scripts.
- Keep things growable (`Updates/000-original-plan.md` §6), but don't build future features now.
- All characters and names are original. Never copy a specific anime or game.
- Only use CC0 or permissively licensed assets, and record anything that needs credit in `CREDITS.md`.

## Tools
- Godot (GUI): `D:\Game\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`
- Godot (CLI/headless): `D:\Game\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`. The Python tools use it unless `GODOT_PATH` is set.
- **Gate before every commit: `python tools/verify.py`** (~2 min, exit 0 = pass, 100 = failure). `python tools/check.py` runs only import, tests, lint and format. Prefer both to raw Godot commands.
- **Prefer headless.** If you must open a rendered window, mute it first (`--audio-driver Dummy`). Never play sound out loud on the user's machine.
- Skills: the GodotPrompter plugin (`godot-prompter@skillsmith`) is enabled at project scope in `.claude/settings.json`. Every other agent uses the copy in `.agents/skills/`: before building a **new** Godot system, load the matching skill. [Skill guide](.agents/README.md)
- Style: the official [GDScript style guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html), with static typing everywhere.

## Folder guides
Read the README of the folder you're working in before changing it.

| Folder | Guide covers |
|---|---|
| `tools/` | Every command: verify, check, validate, lint, bot playtest, smoke, visual replay, MCP. [Tool guide](tools/README.md) |
| `tools/stages/` | **Read before creating, editing or balancing stages.** Difficulty gates and the tune/sim/scaffold/edit workflow. [Stage guide](tools/stages/README.md) |
| `tests/` | Suite layout, helpers, raw gdUnit4 commands. [tests/](tests/README.md) |
| `scripts/` | Battle, meta, resource classes, autoloads. [scripts/](scripts/README.md) |
| `scenes/` | Screens and shared UI. [scenes/](scenes/README.md) |
| `data/` | Content `.tres` files and how they load. [data/](data/README.md) |
| `assets/` | Art, fonts, sound, licences. [assets/](assets/README.md) |

## Definition of done (every change)
Tests pass headless, `gdlint` is clean, and the project opens without errors.
