# Agent instructions

Read `Updates/README.md` before doing anything, then the updates it lists. `Updates/` is the source of truth for design decisions: `000-original-plan.md` is the frozen v1 spec, and each newer numbered file overrides older ones. `PLAN.md` is retired.

## Working rules
- **Never spawn subagents, delegates or child agents in any form unless the user asks.** If a task seems to need them, explain why and wait for approval first.
- Work **one update at a time**. Every piece of work gets its own numbered file in `Updates/` (format in `Updates/README.md`), and goes in the README index. Don't start the next update until the user approves the current one.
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
- Godot (CLI/headless): `D:\Game\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`
- Tests: gdUnit4 6.2.3 (`addons/gdUnit4`), run headless from the project root (exit code 0 = pass, 100 = failures). Run `--import` first after adding new `class_name` scripts:
  ```
  & "D:\Game\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import
  & "D:\Game\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd --ignoreHeadlessMode -a res://tests
  ```
  Don't add `-d`: with it, a script parse error drops Godot into a debugger break loop that never exits.
  Test files are `tests/**/*_test.gd` and extend `GdUnitTestSuite`. Reports go to `reports/` (git-ignored).
- **Gate before every commit: `python tools/verify.py`** (~2.5 min). It runs check.py, content validation and the smoke playtest, and exits 0 on pass or 100 on any failure. `--fast` skips the test suite and smoke (~10 s). `tools/README.md` lists every tool with its options and run time.
- One-shot check: `python tools/check.py` runs the import, the full gdUnit4 suite, gdlint and the format check in a disposable user-data directory. It prints only failures (with their reports) and one summary line per step, and exits 0 when everything passes or 100 when anything fails. Prefer it to the raw commands below, whose test output runs to ~100 KB.
- Lint and format: gdtoolkit 4.5. Its exes aren't on PATH, so call it through Python:
  - `python -m gdtoolkit.linter .` (config in `gdlintrc`, which excludes `addons/` and `.godot/`)
  - `python -m gdtoolkit.formatter --check scripts tests scenes` (never format `addons/`)
- MCP: `.mcp.json` runs `@coding-solo/godot-mcp@0.1.1`, pinned, with `GODOT_PATH` set to the console exe.
- Skills: the GodotPrompter plugin (`godot-prompter@skillsmith`) is enabled at project scope in `.claude/settings.json`.
- Style: the official [GDScript style guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html), with static typing everywhere.

## Bot playtest

Run these commands from the project root after the Godot import above. The launcher gives Godot a disposable user-data directory before startup.

**Prefer headless.** Use `--headless` and the headless tools for everything you can. If you must open a rendered game window (visual playtest, screenshots, anything else), mute it first: launch with `--audio-driver Dummy` (or mute the Master bus). Never play sound out loud on the user's machine.

- `python tools/playtest.py` runs greedy, spread, minimal and seeded random accounts for seeds 0–19. Use `--first-seed 7 --seeds 1` to replay seed 7 across the four policies. Read `reports/playtest.md` for the summary and `reports/playtest.json` for stage attempts, farm battles, teams, income and spending. Exit 100 means a stall or error.
- `python tools/sim.py stage_10` simulates one stage headless: the reference team's win rate against the test band, plus the bots' win rate from the last `playtest.py` run. Add `--team a,b,c,d --level 27` to test a team, `--swap old=new` (repeatable) to try a different enemy lineup, `--search` to list every single-enemy swap that keeps the reference team in band, and `--seeds N` for the number of battles (default 200). Exit 2 means bad input.
- `python tools/tune.py` balances stages against **both** difficulty tests at once. Use it, not ad hoc scripts, when adding or retuning stages (`python tools/tune.py -h` explains every option):
  - `tune.py pacing` prints each stage's mean repeat clears with the same policy and seeds as `pacing_test.gd`, and marks failures (exit 100). It takes ~30 s.
  - `tune.py stage_2_08` prints the reference win rate, its round-cap losses, and the **first-try** win rate of pacing accounts arriving at the stage (a heuristic; aim 10–25% normal, 0–15% boss). Try variants with `--swap old=new`, `--level N`, `--ref a,b,c,d` and `--sweep 54,56,58`. `--search [--pool family_or_troop_ids]` scores every single enemy swap that keeps the band. `--json` prints one JSON line.
  - Workflow: set stage **levels** for pacing first (level barely moves the reference band, since the reference team fights at the stage level), then use lineups for the band. Stages chain through farming, so tune in order and rerun `tune.py pacing` after each change.
- `python tools/playtest.py smoke` runs the headless scene suites and walks the real Hub links, battle, results, Back and Quit. The smoke process loads sound assets silently and treats engine errors and warnings as failures.
- `python tools/playtest.py visual --first-seed 0` replays a spread account in a rendered window and prints the screenshot directory under `reports/`. It requires a working display.

## Definition of done (every change)
Tests pass headless, `gdlint` is clean, and the project opens without errors.
