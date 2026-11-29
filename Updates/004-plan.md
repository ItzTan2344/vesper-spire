# 004: Bot playtest

- **Date:** 2026-11-20
- **Status:** approved (2026-11-25)
- **Asked by the user:** a way for agents to properly playtest the whole game, headless where possible.

## Goal
Let an agent play the game from a new save to the end of the chapter without a human, and report logic bugs, balance problems and pacing problems. A second, optional mode saves screenshots so layout and art can be checked too.

## What is possible, and what isn't
- **Headless works for rules and flow.** Battle and meta logic are pure GDScript (`RefCounted`), so a bot can drive them with no window. Existing tests already cover pieces of this: `tests/meta/full_loop_test.gd`, `stage_flow_test.gd`, `tests/content/stage_balance_test.gd`, `pacing_test.gd`.
- **Headless cannot judge looks.** `--headless` uses a dummy renderer: no shaders, SVG art or animation draw, so it can't catch cut-off text, cramped layout or bad card art.
- **A real window can.** `tools/capture.gd` already launches the game and screenshots every screen; an agent reads the PNGs. This needs a GPU and a display, so it runs on the user's machine, not a headless CI box.

## Proposed parts
Each part is a separate step. Stop and get approval between parts if the user wants.

1. **Bot core** (headless, pure GDScript, `scripts/tools/` or `tools/`): a `PlaytestBot` that works on `PlayerSave` and the existing meta classes only. Per turn it can: summon, level and star troops, build a team, pick the next stage, run the battle sim, claim rewards, use Repeat. No new game rules, no balance numbers in code (all from `res://data/`).
2. **Strategies:** a few simple bots, so results aren't one lucky path: *greedy* (always strongest team, spend everything on the front line), *spread* (level evenly), *minimal* (as little spending as possible), *random* (seeded). Each takes a seed.
3. **Run and report:** one command runs N seeds x each strategy and writes `reports/playtest.json` and a short Markdown summary: stages cleared, turns/pulls/crystals used to reach each stage, first stage where each strategy gets stuck, win-rate per stage, gold/crystal/potion income vs spend, any script error or invalid state (negative currency, impossible team, unreachable stage). Exit code 0 = ran clean, 100 = a bot got stuck or hit an error, like gdUnit4.
4. **Scene smoke test** (headless, gdUnit4): open every screen from the hub, press every button through the scene runner, fail on any script error or warning. This catches broken signals and null nodes that logic tests miss.
5. **Visual mode** (windowed, optional): extend `tools/capture.gd` so the bot's run saves a screenshot at milestones (first summon, each stage's battle start and result, Troops details, Repeat results). An agent can then read them.
6. **Docs:** a short "how to playtest" section in `AGENTS.md` (command lines for the bot, the smoke test and the visual mode), and `.gitignore` for `reports/`.

## Tests
- A bot run on a fixed seed is deterministic (same result twice).
- Each strategy reaches at least stage 1; a deliberately impossible save (no troops) reports "stuck", not a crash.
- Smoke test fails on a scene with a missing node (checked by a throwaway bad scene).
- Definition of done from `AGENTS.md`: tests pass headless, `gdlint` and format clean, project opens without errors.

## Decisions (user, 2026-11-20)
1. **Strategies:** all four ship first (greedy, spread, minimal, random with a seed).
2. **Seeds:** 20 per strategy by default (a flag can raise or lower it).
3. **Edge paths:** yes. The bot also tests retry after a loss, Repeat stopping on a loss, and save and reload mid-run.
4. **Visual mode (part 5):** built after the bot core works (parts 1-4 and 6 first), as a follow-up inside 004.

## First headless run

- Start with one fresh account, one strategy and one seed. Record the seed, team, stage, attempts, and outcome so a failed run can be replayed before expanding to the 80-run default.
- Follow the progression loop in `tests/content/pacing_test.gd`. Simulate each farm battle and award its actual outcome through `StageFlow.resolve`. Review found and corrected an assumed farm win in the older full-loop test.
- Count attempts on the next uncleared stage separately from farm battles. Report both so a player who clears on the second try after ten repeats is distinguishable from one who clears on the second try immediately.
- Exercise save/reload on a disposable account. Compare gameplay state and subsequent outcomes against an uninterrupted run with the same seed.
- Reuse the existing scene test for Repeat stopping on the first loss. Extend coverage through screen controls where current tests call handlers directly. The existing `reports/` ignore rule already covers bot output.

**Attempt budget:** adopted the pacing test's 50 attempts per frontier stage when the user requested implementation. Farming uses batches of up to five actual battles, stops at the first loss, and falls back one cleared stage when a batch wins none.

## Out of scope
- Driving the real UI with mouse clicks (use the scene runner in the smoke test instead).
- Auto-tuning balance. The bot reports; the user decides changes.
- Multiplayer or LAN.

## Changes
- The user requested building and verifying the bot in this checkout and authorized closing 004 after review fixes.
- `tools/playtest_bot.gd` drives a fresh account through the chapter. Greedy ranks current HP × ATK and spends on the front line first. Spread uses rarity and level and rotates level purchases. Minimal delays summons and paid upgrades until a loss. Random shuffles the lineup with its seeded generator. All use the shipped costs, rewards, gear and battle rules.
- `tools/playtest.py` isolates the user-data directory before Godot starts. The headless runner uses GameState to write and reload a disposable checkpoint. JSON details each account and the Markdown summary combines results. The default run covers seeds 0–19.
- The scene smoke command runs gdUnit4 and a separate real navigation walk so transitions, Reset and Quit can execute normally. The optional windowed mode replays saved milestones from a spread run. Commands are in `AGENTS.md`.
- Review fixes included simulated farming in the full-loop test, shared fresh-account construction, stable numeric gear order after JSON reload, and detection of engine errors even when Godot exits zero. Headless scenes load SFX resources silently to avoid retaining active Ogg playback at exit. Dedicated audio tests still exercise playback.
- Verified deterministic reports against uninterrupted runs, currency reconciliation, an empty account, an invalid formation, the attempt ceiling, actual save-file reloads, and rejection of a throwaway scene with a missing node. Team and gear tests now use picker signals.
- Verification on 2026-11-25 covered 80 complete accounts, 16,454 battles, 23 rendered screenshots, and the normal windowed startup. Stage 10 took 687 attempts for 80 clears. Balance tuning remains a user decision.
- All 183 gdUnit4 tests passed. The smoke runner, lint, and formatter checks passed.
