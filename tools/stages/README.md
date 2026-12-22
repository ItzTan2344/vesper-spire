# Stage tools (`tools/stages/`)

Headless CLI tools for creating, editing, simulating, and balancing campaign stages and chapters.
Every Godot runner runs headless (`--headless --audio-driver Dummy`) in a disposable user-data directory (never touches real saves).
Run `python tools/verify.py --fast` once in a fresh checkout to import the project before using the Godot-based commands.
Independent stages, accounts and candidate teams run on up to two Godot worker threads. On Windows these tools share the [engine limits](../README.md#background-resource-limits) with verification and capture.
Results retain their original order. A search can stop scoring a swap once even winning or losing
every remaining fight cannot put it in band. Reported matches still use the full requested seed count.
`find_ref.py` retains its initial `--screen` filter. Use `--screen 200 --seeds 200` to evaluate every candidate on all 200 seeds.
Chapter creation checks all resources and destination conflicts before writing the first file.

## Start here: `tune.py solve`

Design the lineups, then let the solver do the balancing. Don't steer levels, swaps and reference teams by hand.

```powershell
python tools/stages/tune.py solve --chapter 5                      # run in the background, takes minutes
python tools/stages/tune.py apply                                  # write the solved stages
python tools/stages/tune.py solve --chapter 5 --from stage_5_07    # after redesigning 5-7, keep 5-1 to 5-6
```

- It plays the pacing gate's own 24 accounts and seeds through the chapter. For each stage it picks a level. If no level works it tries single enemy swaps, up to three in a row. Then it finds an in-band reference team. The accounts that cleared the chosen version go on to the next stage.
- It never replaces the boss, and never edits data. `apply` writes levels, enemies and reference teams up to the first unsolved stage. Rewards, names, omens and affixes stay yours.
- Replacement enemies come from the families already in the chapter. Pass `--pool` with family or troop ids to choose them yourself.
- Levels rise by at most 5 per stage, 15 on the finale and 40 on the chapter's first stage. `--max-step` changes the 5, and the finale gets three times that.
- Its targets are tighter than the gates: 2.4–4.5 mean repeats on normal stages, 4.5–8.0 on bosses, and 2 points inside each reference band. Solved stages keep a margin for later balance changes.
- Live progress is in `.godot/agent-cache/solve.log`. Accounts at the chapter entrance are saved, so later runs skip the earlier chapters.
- `apply` refuses while a solve is running or was cut short. Don't start `verify.py` during a solve either: an import needs both engine slots and will wait for it.
- `FAIL PACE` means no lineup it tried paces well. `FAIL REF` means no non-Legendary team lands in band. `STALLS` with many teams at their star level cap means players lack shards, so raise `universal_shards` rather than changing enemies. Redesign that stage and rerun with `--from`.
- After applying, still run `tune.py audit --chapter N` and `tune.py pacing`. They are the real gates.

## Repeated simulations

- `python tools/stages/sim.py stage_01 stage_10 stage_3_07 --seeds 200 --json` runs several stages in one Godot launch. Shared options apply to every stage. JSON returns an ordered array for multiple stages and the original object for one. Invalid input fails the batch.
- `sim.py`, `find_ref.py` and each `tune.py` mode keep the last successful result under `.godot/agent-cache/`. Use `--fresh` to bypass reads and writes. Failed gates run again on the next call.
- When changing only level, lineup, search or seed options for the same stage and account count, the tuner reuses simulated accounts prepared at the entrance to that stage. It still evaluates the new battles. Editing source, data or imported files invalidates the saved results. Use `--sweep` for multiple levels in one run.

## Tool Overview

| Tool | What it does | Mode | Exit codes |
|---|---|---|---|
| `tune.py solve` / `apply` (+ `solve_run.gd`) | **Balances a whole chapter in one run:** level, enemy swaps and reference team per stage, in play order. | Headless Godot | `0` solved, `100` unsolved stage, `2` bad input |
| `tune.py` (+ `tune_run.gd`) | Balances stages against **both** difficulty gates: reference band (`audit` / `<stage_id>`) and fresh-account repeat clears (`pacing`). Supports `--json`. | Headless Godot | `0` ok, `100` gate failed, `2` bad input |
| `sim.py` (+ `sim_run.gd`) | Fast single-stage simulator: reference win rate, custom `--team` / `--ref`, enemy `--swap`, `--search`, and `--json`. | Headless Godot | `0` ok, `2` bad input |
| `find_ref.py` (+ `find_ref_run.gd`) | Screens non-Legendary single-slot swaps (`0..seeds-1`) to find clean in-band reference teams. Supports `--level`, `--swap`, `--pool`, `--json`. | Headless Godot | `0` ok, `2` bad input |
| `scaffold_stage.py` | Generates `StageData` `.tres` files or 10-stage chapter skeletons. | Pure Python (instant) | `0` ok, `1` validation error, `2` CLI syntax error |
| `edit_stage.py` | Edits an existing stage `.tres` and validates the generated fields and resource references before writing. | Pure Python (instant) | `0` ok, `1` validation error, `2` CLI syntax error |

---

## Difficulty Gates (What Every Stage Must Pass)

1. **Reference band** (`tests/content/stage_balance_test.gd`, seeds `0..199`):
   - Normal stages: **70–85%** win rate at stage level.
   - Boss stages (4, 7, 10): **50–65%** win rate at stage level.
   - Reference teams **cannot** include Legendary troops.
2. **Pacing** (`tests/content/pacing_test.gd`, 24 fresh accounts):
   - Every stage (except `stage_01`): **1.5–9.0** mean repeat clears.
   - Every chapter: **3.0–8.0** overall mean repeat clears, **boss mean >= normal mean**, **0 stalls**.
3. **Content invariants** (`tests/content/content_test.gd`):
   - 10 stages per chapter; bosses on slots 4, 7, 10 with `boss_troop` present in `enemies`.
   - Strictly ascending levels across all chapters. Current finales are Lv30, Lv64, Lv87 and Lv155, as recorded in `FINAL_LEVELS`.
   - Non-empty `gear_drops`, four enemy slots and four reference team slots. The first stage uses three starters and one empty slot per side. Reference teams exclude Legendaries.
   - Omens belong to Chapter 2 and Elite affixes to Chapter 3. Tier 4 gear drops from Chapter 2 bosses and from every stage from Chapter 3 on.

---

## Agent Workflows

### A. Tuning Existing Stages / Chapters

Use `solve` for a chapter or a run of stages. Use the steps below to adjust a single stage by hand.

1. **Audit all reference bands in one boot:**
   ```powershell
   python "tools/stages/tune.py" audit
   python "tools/stages/tune.py" audit --chapter 2 --json
   ```
2. **Check pacing (~10–30 s):**
   ```powershell
   python "tools/stages/tune.py" pacing
   python "tools/stages/tune.py" pacing --through-chapter 2   # faster when tuning Ch 1-2
   ```
3. **Tune stage LEVELS first for pacing:**
   - Level shifts player farming without moving the reference band much (since the reference team fights at the stage level too).
   - Use `--sweep` to test candidate levels, then apply with `edit_stage.py`:
   ```powershell
   python "tools/stages/tune.py" stage_2_08 --sweep 56,58,60
   python "tools/stages/edit_stage.py" stage_2_08 --level 58 --dry-run
   ```
   - Stages chain through farming (farming stage `N` sets player power entering `N+1`). Tune in order and rerun `tune.py pacing`.
   - `first-try` win % is a fast heuristic (aim **10–25%** normal, **0–15%** boss); `tune.py pacing` is the real gate.
4. **Tune ENEMY LINEUPS or REFERENCE TEAMS for the reference band:**
   ```powershell
   # Search single-enemy swaps that keep the reference band (closest to first-try aim first):
   python "tools/stages/tune.py" stage_2_08 --search --pool ash_choir,gale_riders
   python "tools/stages/edit_stage.py" stage_2_08 --swap verdant_stag=gale_lancer --dry-run

   # Find an in-band non-Legendary reference team and preview one of the returned lineups:
   python "tools/stages/find_ref.py" stage_3_07 --top 5 --json
   python "tools/stages/edit_stage.py" stage_3_07 --ref iron_warden,hexwright_corvin,verdant_acolyte,verdant_dryad --dry-run
   ```
5. Remove `--dry-run` to apply a previewed edit. Run `python tools/verify.py` before committing.

### B. Creating a New Stage or Chapter End-to-End

1. **Preview and scaffold:**
   ```powershell
   # Single stage:
   python "tools/stages/scaffold_stage.py" stage `
     --id stage_5_01 --name "5-1 Ashen Crossing" --level 156 `
     --enemies iron_warden,gale_lancer,ash_canticle,tide_corsair `
     --ref iron_warden,hexwright_corvin,verdant_dryad,prefect_lumen `
     --gear weapon_t4 --dry-run

   # Full 10-stage chapter (optionally pass --bosses b4,b7,b10 to replace the default bosses):
   python "tools/stages/scaffold_stage.py" chapter `
     --number 5 --name "Chapter 5: The Sunken Crown" `
     --start-level 156 --end-level 174 --dry-run
   ```
   Remove `--dry-run` to write files (pass `--force` to overwrite).
   Bosses from Chapter 2 on must be **new** boss-only Legendaries. A summonable troop used as a boss drops out of the summon pool and fails the content tests. Create the three troops first and pass them with `--bosses`.
2. **Set the chapter's rules in** [content_test.gd](../../tests/content/content_test.gd): `FINAL_LEVELS`, the roster count if troops were added, and any chapter mechanic. The catalog finds `chapter_N.tres` by itself.
3. **Check the content rules before balancing (~10 s).** They cover boss rules, troop names, level order and gear, and are cheap to fix now:
   ```powershell
   python tools/verify.py --fast
   python tools/check.py --skip-import --tests res://tests/content/content_test.gd
   ```
4. **Design all ten lineups** with `edit_stage.py --enemies`. Late-game accounts field four starred Legendaries, so in Chapter 4 normal stages needed one or two Legendaries: all-Common and Rare lineups were cleared first try. In a Chapter 5 trial the opposite held. Players were already at the Lv 80 cap, one Legendary was the most a normal stage could carry, and one finale boss stalled most accounts even beside Commons. When every swap in `solve.log` shows a pace near 30, the boss is the wall: weaken or replace it and rerun `--from` that stage.
5. **Balance:** `tune.py solve --chapter N`, `tune.py apply`, then set `FINAL_LEVELS` to the new finale level.
6. **Confirm:** `tune.py audit --chapter N`, `tune.py pacing`, then `python tools/verify.py`.

---

## Quick CLI Reference

- **`tune.py`**:
  - `tune.py solve --chapter N [--from STAGE] [--pool P] [--max-step 5]`
  - `tune.py apply`
  - `tune.py audit [--chapter N] [--seeds 200] [--json]`
  - `tune.py pacing [--through-chapter N] [--accounts 24] [--json]`
  - `tune.py <stage_id> [--swap OLD=NEW ...] [--level N] [--ref a,b,c,d] [--sweep L1,L2,...] [--search --pool P] [--top 15] [--seeds N] [--proxy-seeds N] [--accounts N] [--json]`
  - Note: `--sweep` and `--search` cannot be combined.
- **`sim.py`**:
  - `sim.py <stage_id> [--team a,b,c,d] [--ref a,b,c,d] [--level N] [--swap OLD=NEW ...] [--search] [--seeds 200] [--json]`
- **`find_ref.py`**:
  - `find_ref.py <stage_id> [--top 5] [--screen 40] [--seeds 200] [--level N] [--swap OLD=NEW ...] [--pool P] [--json]`
- **`edit_stage.py`**:
  - `edit_stage.py <stage_id> [--name S] [--level N] [--swap OLD=NEW ...] [--enemies a,b,c,d] [--ref a,b,c,d] [--boss ID] [--omen ID|none] [--affixes a,b,c,d|none] [--gold N] [--xp-potions N] [--gear g1,g2] [--dry-run]`
- **`scaffold_stage.py`**:
  - `scaffold_stage.py stage --id ID --name S --level N --enemies a,b,c,d --ref a,b,c,d [--gear ID] [--gold N] [--boss ID] [--omen ID] [--affixes a,b,c,d] [--dry-run] [--force]`
  - `scaffold_stage.py chapter --number N --name S --start-level L1 --end-level L2 [--base-gold G] [--enemies ...] [--ref ...] [--bosses b4,b7,b10] [--gear ID] [--dry-run] [--force]`
