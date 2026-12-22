"""Balance a stage against BOTH difficulty tests at once, headless.

Two checks gate every stage (see Updates/012 for why both matter):
  * reference band  - tests/content/stage_balance_test.gd (no-Legendary team at the stage level)
  * pacing          - tests/content/pacing_test.gd (fresh accounts, repeat clears per stage)

Usage
  python "tools/stages/tune.py" solve --chapter 5            # START HERE: levels, swaps and reference teams
  python "tools/stages/tune.py" apply                        # write the last solution into data/stages/
  python "tools/stages/tune.py" audit [--chapter 2]          # all reference bands in one boot
  python "tools/stages/tune.py" pacing [--through-chapter 2] # per-stage repeat clears
  python "tools/stages/tune.py" stage_2_08                   # current lineup: ref %, caps, first-try %
  python "tools/stages/tune.py" stage_2_08 --swap a=b --level 56 --ref w,x,y,z    # try a variant
  python "tools/stages/tune.py" stage_2_08 --sweep 54,56,58  # same lineup at other levels
  python "tools/stages/tune.py" stage_2_08 --search [--pool ash_choir,gale_lancer]  # every single swap
  add --json for one machine-readable line instead of the table.

How to use it (lessons from Update 012)
  1. Set stage LEVELS first for pacing: level moves player difficulty but barely moves the reference
     band, because the reference team fights at the stage level too.
  2. Then use lineups (--search) to land the reference band.
  3. Stages chain: farming on stage N sets how strong accounts are at N+1. Tune in order and rerun
     `tune.py pacing` after every change.
  "first-try" is a heuristic (win % of pacing accounts arriving at the stage); only `pacing` is the test.

Exit codes: 0 ok, 2 bad input, 100 pacing check failed.
"""

import argparse
import json
import os
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from edit_stage import parse_stage_tres, update_stage  # noqa: E402
from playtest import DEFAULT_ENGINE, godot_command, run_stage  # noqa: E402
from tool_cache import CACHE, ROOT, digest, snapshot  # noqa: E402

SOLUTION = CACHE / "solution.json"
TRACE = CACHE / "solve.log"


def ids(value):
    return [part for part in value.split(",") if part] if value else []


def apply_solution(path=SOLUTION, trace=TRACE):
    """Write the levels, enemies and reference teams of the last `solve`, solved stages only."""
    if not path.is_file():
        raise SystemExit("No solution yet. Run `tune.py solve --chapter N` first.")
    if not trace.read_text(encoding="utf-8").endswith("finished\n"):
        raise SystemExit("The last solve is still running or was stopped. Nothing written.")
    for row in json.loads(path.read_text(encoding="utf-8")):
        if row["ok"]:
            update_stage(row["stage"], level=row["level"], enemies=ids(row["enemies"]),
                         reference_team=ids(row["ref_team"]))
            print(f"Updated {row['stage']}")
        else:
            print(f"Skipped {row['stage']} and later: not solved")
            return 100
    return 0


def entry_file(godot, chapter, accounts):
    """Saved accounts at the chapter's entrance, named after everything that can change them."""
    _, files = snapshot(godot)
    later = {}
    for path in (ROOT / "data" / "stages").glob("stage_*.tres"):
        number = path.stem.split("_")[1] if path.stem.count("_") == 2 else "1"
        if int(number) >= chapter:
            files.pop(path.relative_to(ROOT).as_posix(), None)
            # Stage bosses leave the summon pool, so they change every account's pulls.
            later[path.stem] = parse_stage_tres(path)["boss_troop"]
    kept = {name: value for name, value in files.items()
            if name.startswith(("data/", "scripts/")) or name == "tests/content/pacing_test.gd"}
    entry = CACHE / f"entry-{chapter}-{digest([kept, later, accounts])[:16]}.var"
    for old in CACHE.glob(f"entry-{chapter}-*.var"):
        if old != entry:
            old.unlink(missing_ok=True)
    return entry


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("target", help='"solve", "apply", "audit", "pacing", or a stage id such as stage_2_08')
    parser.add_argument("--chapter", type=int, default=0, help="chapter to solve, or audit only chapter N (1-based)")
    parser.add_argument(
        "--through-chapter",
        type=int,
        default=0,
        help="pacing only through chapter N (1-based, faster when tuning early chapters)",
    )
    parser.add_argument("--from", dest="start", default="", metavar="STAGE", help="solve from this stage on, keeping earlier ones")
    parser.add_argument("--max-step", type=int, default=5, help="solve: largest level rise between stages (the first may rise 40)")
    parser.add_argument("--swap", action="append", default=[], metavar="OLD=NEW", help="replace an enemy; repeatable")
    parser.add_argument("--level", type=int, default=0, help="stage level for the variant")
    parser.add_argument("--ref", default="", help="comma-separated reference team for the variant")
    parser.add_argument("--sweep", default="", help="comma-separated levels to try with the variant")
    parser.add_argument("--search", action="store_true", help="score every single non-boss enemy swap")
    parser.add_argument("--pool", default="", help="limit --search and solve replacements to these troop or family ids")
    parser.add_argument("--top", type=int, default=15, help="search rows to show")
    parser.add_argument("--seeds", type=int, default=0, help="reference battles (default 200, 60 with --search)")
    parser.add_argument("--proxy-seeds", type=int, default=0, help="battles per arriving account (default 25, 8 with --search)")
    parser.add_argument("--accounts", type=int, default=0, help="pacing accounts (default 24 for pacing, 8 for a stage)")
    parser.add_argument("--json", action="store_true", help="print one JSON line instead of a table")
    parser.add_argument("--fresh", action="store_true", help="bypass local simulation caches")
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    args = parser.parse_args()
    for name in ("seeds", "proxy_seeds", "accounts", "level", "top", "chapter", "through_chapter"):
        if getattr(args, name) < 0:
            parser.error(f"--{name.replace('_', '-')} must not be negative")
    if args.target == "apply":
        return apply_solution()
    solving = args.target == "solve"
    if solving and (not args.chapter or args.max_step < 1):
        parser.error("solve needs --chapter N and a positive --max-step")
    try:
        sweep = [int(level) for level in ids(args.sweep)]
    except ValueError:
        parser.error("--sweep takes comma-separated levels")
    if sweep and args.search:
        parser.error("--sweep and --search cannot be combined")

    mode = args.target if args.target in ("pacing", "audit", "solve") else "stage"
    spec = {
        "mode": mode,
        "stage": args.target,
        "chapter": args.chapter,
        "through_chapter": args.through_chapter,
        "swaps": args.swap,
        "level": args.level,
        "ref": ids(args.ref),
        "sweep": sweep,
        "search": args.search,
        "pool": ids(args.pool),
        "top": args.top,
        "seeds": args.seeds or (60 if args.search else 200),
        "proxy_seeds": args.proxy_seeds or (8 if args.search else 25),
        "accounts": args.accounts or (24 if mode in ("pacing", "solve") else 8),
        "json": args.json,
        "from": args.start,
        "max_step": args.max_step,
        "solution": SOLUTION.as_posix(),
        "trace": TRACE.as_posix(),
    }
    if solving:
        SOLUTION.parent.mkdir(parents=True, exist_ok=True)
        SOLUTION.unlink(missing_ok=True)
        TRACE.write_text("", encoding="utf-8")
        spec["entry"] = entry_file(args.godot, args.chapter, spec["accounts"]).as_posix()
        print(f"Solving. Live progress: {TRACE}", flush=True)
    with tempfile.TemporaryDirectory(prefix="godot-tune-") as tmp:
        spec_path = Path(tmp) / "spec.json"
        spec_path.write_text(json.dumps(spec), encoding="utf-8")
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        command = godot_command(args.godot, "-s", f"res://tools/stages/{'solve' if solving else 'tune'}_run.gd", "--", str(spec_path))
        return run_stage(command, env, args.json and not solving, fresh=args.fresh or solving, spec=spec)


if __name__ == "__main__":
    raise SystemExit(main())
