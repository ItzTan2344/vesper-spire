"""Measure each Ascent boon's strength: win-rate gain over no boon on a set of Spire floors.

  python tools/boon_sim.py                                  # current boons, default team and floors
  python tools/boon_sim.py --set ember_heart=0.18 --set "warlords_banner=0.10;0.12"   # try values

The default team is the Spire unlock stage's reference team at each floor's enemy level. The
default floors keep its no-boon win rate near 60%; easier floors saturate near 100% and hide gains.
--set changes a boon's bonus values (in bonus order) for this run only; data files are untouched.
"""

import argparse
import json
import os
import sys
import tempfile

sys.dont_write_bytecode = True
from playtest import DEFAULT_ENGINE, godot_command, run_godot  # noqa: E402


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--team", help="comma-separated troop ids")
    parser.add_argument("--level", type=int, default=0, help="team level (default: each floor's)")
    parser.add_argument("--floors", default="40,50,60,70,80", help="comma-separated floor numbers")
    parser.add_argument("--seeds", type=int, default=100, help="battles per floor per boon")
    parser.add_argument("--set", action="append", default=[], metavar="ID=V[;V]",
                        help="trial bonus values for one boon; repeatable")
    parser.add_argument("--json", action="store_true", help="print the raw JSON line")
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    args = parser.parse_args()
    if args.seeds < 1 or args.level < 0:
        parser.error("use a positive --seeds and a nonnegative --level")
    with tempfile.TemporaryDirectory(prefix="godot-boon-") as tmp:
        command = godot_command(args.godot, "-s", "res://tools/boon_sim_run.gd", "--",
                                args.team or "-", str(args.level), args.floors, str(args.seeds),
                                ",".join(args.set) or "-")
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        code, log, errors = run_godot(command, env, 900, "JSON:")
    line = next((s[5:] for s in log.splitlines() if s.startswith("JSON:")), None)
    if errors or line is None:
        print("\n".join([s for s in log.splitlines() if "SIM ERROR" in s] + errors))
        return 2 if "SIM ERROR" in log else 100
    if args.json:
        print(line)
        return 0
    data = json.loads(line)
    level = data["level"] or "floor level"
    print(f"Team {data['team']} at {level}, floors {data['floors']}, {data['seeds']} seeds each")
    print(f"No boon: {data['baseline']:.1f}% wins")
    print(f"{'Boon':<18} {'Rarity':<7} {'Values':<14} {'Win':>6} {'Gain':>7}")
    for row in sorted(data["boons"], key=lambda r: r["win"], reverse=True):
        values = ";".join(f"{v:g}" for v in row["values"])
        gain = row["win"] - data["baseline"]
        print(f"{row['id']:<18} {row['rarity']:<7} {values:<14} {row['win']:5.1f}% {gain:+6.1f}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
