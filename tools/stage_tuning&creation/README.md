# Stage Tuning & Creation Tools (`tools/stage_tuning&creation/`)

Headless CLI tools for creating, editing, simulating, and balancing campaign stages and chapters.
Every Godot runner runs headless (`--headless --audio-driver Dummy`) in a disposable user-data directory (never touches real saves).
**PowerShell / cmd note:** Because the folder name contains `&`, always quote the script path:
`python "tools/stage_tuning&creation/<tool>.py" ...`

## Tool Overview

| Tool | What it does | Mode | Exit codes |
|---|---|---|---|
| `tune.py` (+ `tune_run.gd`) | Balances stages against **both** difficulty gates: reference band (`audit` / `<stage_id>`) and fresh-account repeat clears (`pacing`). Supports `--json`. | Headless Godot | `0` ok, `100` gate failed, `2` bad input |
| `sim.py` (+ `sim_run.gd`) | Fast single-stage simulator: reference win rate, custom `--team` / `--ref`, enemy `--swap`, `--search`, and `--json`. | Headless Godot | `0` ok, `2` bad input |
| `find_ref.py` (+ `find_ref_run.gd`) | Screens non-Legendary single-slot swaps (`0..seeds-1`) to find clean in-band reference teams. Supports `--level`, `--swap`, `--pool`, `--json`. | Headless Godot | `0` ok, `2` bad input |
| `scaffold_stage.py` | Generates valid `StageData` `.tres` or 10-stage `ChapterData` skeletons following `content_test.gd` rules. | Pure Python (instant) | `0` ok, `1` validation error |
| `edit_stage.py` | Safely edits an existing stage `.tres` (`--level`, `--swap`, `--enemies`, `--ref`, `--boss`, `--omen`, `--affixes`, rewards) with full resource validation. | Pure Python (instant) | `0` ok, `1` validation error |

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
   - Strictly ascending levels across all chapters; last stage level matches `FINAL_LEVELS` in `content_test.gd`.
   - Non-empty `gear_drops`, 4 `enemies`, 4 `reference_team` entries (no Legendaries), valid `res://` refs.

---

## Agent Workflows

### A. Tuning Existing Stages / Chapters

1. **Audit all reference bands in one boot (~2 s):**
   ```powershell
   python "tools/stage_tuning&creation/tune.py" audit
   python "tools/stage_tuning&creation/tune.py" audit --chapter 2 --json
   ```
2. **Check pacing (~10–30 s):**
   ```powershell
   python "tools/stage_tuning&creation/tune.py" pacing
   python "tools/stage_tuning&creation/tune.py" pacing --through-chapter 2   # faster when tuning Ch 1-2
   ```
3. **Tune stage LEVELS first for pacing:**
   - Level shifts player farming without moving the reference band much (since the reference team fights at the stage level too).
   - Use `--sweep` to test candidate levels, then apply with `edit_stage.py`:
   ```powershell
   python "tools/stage_tuning&creation/tune.py" stage_2_08 --sweep 56,58,60
   python "tools/stage_tuning&creation/edit_stage.py" stage_2_08 --level 58
   ```
   - Stages chain through farming (farming stage `N` sets player power entering `N+1`). Tune in order and rerun `tune.py pacing`.
   - `first-try` win % is a fast heuristic (aim **10–25%** normal, **0–15%** boss); `tune.py pacing` is the real gate.
4. **Tune ENEMY LINEUPS or REFERENCE TEAMS for the reference band:**
   ```powershell
   # Search single-enemy swaps that keep the reference band (closest to first-try aim first):
   python "tools/stage_tuning&creation/tune.py" stage_2_08 --search --pool ash_choir,gale_riders
   python "tools/stage_tuning&creation/edit_stage.py" stage_2_08 --swap verdant_stag=gale_lancer

   # Or find an in-band non-Legendary reference team (supports hypothetical --level / --swap / --pool):
   python "tools/stage_tuning&creation/find_ref.py" stage_3_07 --top 5 --json
   python "tools/stage_tuning&creation/edit_stage.py" stage_3_07 --ref iron_warden,hexwright_corvin,verdant_mystic,verdant_dryad
   ```
5. **Final gate:** Run `python tools/verify.py` (or `python tools/verify.py --fast` during iteration).

### B. Creating a New Stage or Chapter End-to-End

1. **Preview and scaffold:**
   ```powershell
   # Single stage:
   python "tools/stage_tuning&creation/scaffold_stage.py" stage `
     --id stage_4_01 --name "4-1 Ashen Crossing" --level 88 `
     --enemies iron_warden,gale_lancer,ash_canticle,tide_corsair `
     --ref iron_warden,hexwright_corvin,verdant_dryad,prefect_lumen `
     --gear weapon_t4 --dry-run

   # Full 10-stage chapter (optionally pass --bosses b4,b7,b10 for stages 4, 7, 10):
   python "tools/stage_tuning&creation/scaffold_stage.py" chapter `
     --number 4 --name "Chapter 4: The Sunken Crown" `
     --start-level 88 --end-level 106 --dry-run
   ```
   Remove `--dry-run` to write files (pass `--force` to overwrite).
2. **Register a new chapter** in:
   - `scripts/meta/catalog.gd` (`CHAPTERS` array)
   - `tests/content/content_test.gd` (`FINAL_LEVELS` array and any chapter-specific mechanic rules)
3. **Import and validate** (`python tools/verify.py --fast`), then run Workflow A (`tune.py audit --chapter N`, `tune.py pacing`, `edit_stage.py`, `find_ref.py`) until both gates pass.

---

## Quick CLI Reference

- **`tune.py`**:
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
