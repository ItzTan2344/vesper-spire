"""Simulate battles headless: reference team, an optional team, and enemy swaps for one stage."""

import argparse
import json
import os
import subprocess
import sys
import tempfile

from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from playtest import DEFAULT_ENGINE, REPORTS, ROOT, godot_command  # noqa: E402


def bot_win_rate(stage):
    """Bots' win rate on the stage from the last `playtest.py` run, if there is one."""
    try:
        runs = json.loads((REPORTS / "playtest.json").read_text(encoding="utf-8"))["runs"]
    except (OSError, ValueError, KeyError):
        return None
    counts = [r["battles"][stage] for r in runs if stage in r["battles"]]
    played = sum(c["played"] for c in counts)
    return (sum(c["wins"] for c in counts), played) if played else None


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stage", help="stage id, e.g. stage_10")
    parser.add_argument("--team", help="comma-separated troop ids")
    parser.add_argument("--ref", help="override reference team (comma-separated troop ids)")
    parser.add_argument("--level", type=int, default=0, help="team level (default: the stage's)")
    parser.add_argument("--swap", action="append", default=[], metavar="OLD=NEW",
                        help="replace an enemy; repeatable")
    parser.add_argument("--search", action="store_true",
                        help="try every single non-boss enemy swap that keeps the reference band")
    parser.add_argument("--seeds", type=int, default=200, help="battles per win rate")
    parser.add_argument("--json", action="store_true", help="print one JSON line instead of text")
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    args = parser.parse_args()
    if args.seeds < 1:
        parser.error("--seeds must be positive")
    with tempfile.TemporaryDirectory(prefix="godot-sim-") as tmp:
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        command = godot_command(args.godot, "-s", "res://tools/stage_tuning&creation/sim_run.gd", "--",
                                args.stage, args.team or "-", str(args.level), str(args.seeds),
                                ",".join(args.swap) or "-", "1" if args.search else "0",
                                args.ref or "-", "1" if args.json else "0")
        result = subprocess.run(command, cwd=ROOT, env=env, capture_output=True, text=True,
                                encoding="utf-8", errors="replace")
    if args.json:
        for line in (result.stdout + result.stderr).splitlines():
            if line.startswith("JSON:"):
                print(line[5:])
            elif line.startswith("SIM ERROR"):
                print(line, file=sys.stderr)
        return result.returncode
    for line in (result.stdout + result.stderr).splitlines():
        if line.strip() and not line.startswith("Godot Engine"):
            print(line)
    bots = bot_win_rate(args.stage) if result.returncode == 0 else None
    if bots:
        print(f"Bots in the last playtest.py run: {bots[0]}/{bots[1]} ({bots[0] / bots[1]:.1%}), "
              "on the content as it was then")
    return result.returncode


if __name__ == "__main__":
    raise SystemExit(main())
