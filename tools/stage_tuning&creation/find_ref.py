"""Find non-Legendary reference teams that land inside a stage's target win-rate band.

Usage:
  python "tools/stage_tuning&creation/find_ref.py" stage_3_07
  python "tools/stage_tuning&creation/find_ref.py" stage_3_07 --top 5 --json
  python "tools/stage_tuning&creation/find_ref.py" stage_2_10 --level 64 --swap old=new --pool iron_oath,ash_choir
"""

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from playtest import DEFAULT_ENGINE, ROOT, godot_command  # noqa: E402


def ids(value):
    return [part.strip() for part in value.split(",") if part.strip()] if value else []


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("stage", help="stage id, e.g. stage_3_07")
    parser.add_argument("--top", type=int, default=5, help="matches to print (default 5)")
    parser.add_argument("--screen", type=int, default=40, help="fast screening seeds (default 40)")
    parser.add_argument("--seeds", type=int, default=200, help="verification seeds (default 200)")
    parser.add_argument("--level", type=int, default=0, help="override stage level")
    parser.add_argument("--swap", action="append", default=[], metavar="OLD=NEW", help="replace an enemy; repeatable")
    parser.add_argument("--pool", default="", help="limit candidates to these troop or family ids")
    parser.add_argument("--json", action="store_true", help="print one JSON line instead of text")
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    args = parser.parse_args()
    if args.top < 1 or args.screen < 1 or args.seeds < args.screen or args.level < 0:
        parser.error("requires --top >= 1, --screen >= 1, --seeds >= --screen, and --level >= 0")
    spec = {
        "stage": args.stage,
        "top": args.top,
        "screen": args.screen,
        "seeds": args.seeds,
        "level": args.level,
        "swaps": args.swap,
        "pool": ids(args.pool),
        "json": args.json,
    }
    with tempfile.TemporaryDirectory(prefix="godot-find-ref-") as tmp:
        spec_path = Path(tmp) / "spec.json"
        spec_path.write_text(json.dumps(spec), encoding="utf-8")
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        command = godot_command(
            args.godot,
            "-s",
            "res://tools/stage_tuning&creation/find_ref_run.gd",
            "--",
            str(spec_path),
        )
        result = subprocess.run(
            command, cwd=ROOT, env=env, capture_output=True, text=True, encoding="utf-8", errors="replace"
        )
    for line in (result.stdout + result.stderr).splitlines():
        if args.json:
            if line.startswith("JSON:"):
                print(line[5:])
            elif line.startswith("FIND_REF ERROR"):
                print(line, file=sys.stderr)
        elif line.strip() and not line.startswith("Godot Engine"):
            print(line)
    return result.returncode


if __name__ == "__main__":
    raise SystemExit(main())
