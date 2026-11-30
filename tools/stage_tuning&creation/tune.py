"""Balance a stage against BOTH difficulty tests at once, headless.

Two checks gate every stage (see Updates/012 for why both matter):
  * reference band  - tests/content/stage_balance_test.gd (no-Legendary team at the stage level)
  * pacing          - tests/content/pacing_test.gd (fresh accounts, repeat clears per stage)

Usage
  python "tools/stage_tuning&creation/tune.py" audit [--chapter 2]          # all reference bands in one boot (~2 s)
  python "tools/stage_tuning&creation/tune.py" pacing [--through-chapter 2] # per-stage repeat clears (~30 s)
  python "tools/stage_tuning&creation/tune.py" stage_2_08                   # current lineup: ref %, caps, first-try %
  python "tools/stage_tuning&creation/tune.py" stage_2_08 --swap a=b --level 56 --ref w,x,y,z    # try a variant
  python "tools/stage_tuning&creation/tune.py" stage_2_08 --sweep 54,56,58  # same lineup at other levels
  python "tools/stage_tuning&creation/tune.py" stage_2_08 --search [--pool ash_choir,gale_lancer]  # every single swap
  add --json for one machine-readable line (prefixed JSON:) instead of the table.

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
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from playtest import DEFAULT_ENGINE, ROOT, godot_command  # noqa: E402


def ids(value):
    return [part for part in value.split(",") if part] if value else []


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("target", help='"audit", "pacing", or a stage id such as stage_2_08')
    parser.add_argument("--chapter", type=int, default=0, help="audit only chapter N (1-based)")
    parser.add_argument(
        "--through-chapter",
        type=int,
        default=0,
        help="pacing only through chapter N (1-based, faster when tuning early chapters)",
    )
    parser.add_argument("--swap", action="append", default=[], metavar="OLD=NEW", help="replace an enemy; repeatable")
    parser.add_argument("--level", type=int, default=0, help="stage level for the variant")
    parser.add_argument("--ref", default="", help="comma-separated reference team for the variant")
    parser.add_argument("--sweep", default="", help="comma-separated levels to try with the variant")
    parser.add_argument("--search", action="store_true", help="score every single non-boss enemy swap")
    parser.add_argument("--pool", default="", help="limit --search replacements to these troop or family ids")
    parser.add_argument("--top", type=int, default=15, help="search rows to show")
    parser.add_argument("--seeds", type=int, default=0, help="reference battles (default 200, 60 with --search)")
    parser.add_argument("--proxy-seeds", type=int, default=0, help="battles per arriving account (default 25, 8 with --search)")
    parser.add_argument("--accounts", type=int, default=0, help="pacing accounts (default 24 for pacing, 8 for a stage)")
    parser.add_argument("--json", action="store_true", help="print one JSON line instead of a table")
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    args = parser.parse_args()
    for name in ("seeds", "proxy_seeds", "accounts", "level", "top", "chapter", "through_chapter"):
        if getattr(args, name) < 0:
            parser.error(f"--{name.replace('_', '-')} must not be negative")
    try:
        sweep = [int(level) for level in ids(args.sweep)]
    except ValueError:
        parser.error("--sweep takes comma-separated levels")
    if sweep and args.search:
        parser.error("--sweep and --search cannot be combined")

    mode = args.target if args.target in ("pacing", "audit") else "stage"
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
        "accounts": args.accounts or (24 if mode == "pacing" else 8),
        "json": args.json,
    }
    with tempfile.TemporaryDirectory(prefix="godot-tune-") as tmp:
        spec_path = Path(tmp) / "spec.json"
        spec_path.write_text(json.dumps(spec), encoding="utf-8")
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        command = godot_command(args.godot, "-s", "res://tools/stage_tuning&creation/tune_run.gd", "--", str(spec_path))
        result = subprocess.run(command, cwd=ROOT, env=env, capture_output=True, text=True,
                                encoding="utf-8", errors="replace")
    for line in (result.stdout + result.stderr).splitlines():
        if args.json:
            if line.startswith("JSON:"):
                print(line[5:])
            elif line.startswith("TUNE ERROR"):
                print(line, file=sys.stderr)
        elif line.strip() and not line.startswith("Godot Engine"):
            print(line)
    return result.returncode


if __name__ == "__main__":
    raise SystemExit(main())
