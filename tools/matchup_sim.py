"""Troop and comp balance: win rates from even matchups, each played from both sides.

  python tools/matchup_sim.py solo     # each troop 1v1 against every troop of its rarity
  python tools/matchup_sim.py mixed    # each troop's mean result in random one-per-rarity teams
  python tools/matchup_sim.py comps    # mono-family one-per-rarity comps, every family vs every other

Target band is 45-55%. Rows outside it are marked. All troops fight at the same --level.
"""

import argparse
import json
import os
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

sys.dont_write_bytecode = True
from playtest import DEFAULT_ENGINE, WORKERS, godot_command, run_godot  # noqa: E402

DEFAULT_SEEDS = {"solo": 20, "mixed": 30, "comps": 1}


def run_shard(args, shard):
    with tempfile.TemporaryDirectory(prefix="godot-matchup-") as tmp:
        command = godot_command(args.godot, "-s", "res://tools/matchup_sim_run.gd", "--",
                                args.mode, str(args.level), str(args.seeds), str(shard),
                                str(args.workers))
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        code, log, errors = run_godot(command, env, 3600, "JSON:")
    line = next((s[5:] for s in log.splitlines() if s.startswith("JSON:")), None)
    if errors or line is None:
        raise RuntimeError("\n".join([s for s in log.splitlines() if "SIM ERROR" in s] + errors))
    return json.loads(line)["tally"]


def mark(rate):
    return "" if 45 <= rate <= 55 else ("  HIGH" if rate > 55 else "  LOW")


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("mode", choices=["solo", "mixed", "comps"])
    parser.add_argument("--level", type=int, default=20)
    parser.add_argument("--seeds", type=int, help="battles each way per pairing (mixed: x500 pairs)")
    parser.add_argument("--workers", type=int, default=WORKERS)
    parser.add_argument("--json", action="store_true", help="print the summed tally as JSON")
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    args = parser.parse_args()
    args.seeds = args.seeds or DEFAULT_SEEDS[args.mode]
    with ThreadPoolExecutor(args.workers) as pool:
        try:
            shards = list(pool.map(lambda s: run_shard(args, s), range(args.workers)))
        except RuntimeError as error:
            print(error)
            return 100
    tally = {}
    for shard in shards:
        for key, (wins, games) in shard.items():
            row = tally.setdefault(key, [0, 0])
            row[0] += wins
            row[1] += games
    if args.json:
        print(json.dumps(tally))
        return 0
    rate = {key: 100.0 * w / g for key, (w, g) in tally.items()}
    if args.mode == "comps":
        families = sorted({k.split(">")[0] for k in rate if ">" in k})
        print("Family vs family (row's win %):")
        print(" " * 16 + "".join(f"{f[:6]:>7}" for f in families))
        for f in families:
            cells = "".join(f"{rate[f + '>' + o]:7.0f}" if f != o else "      -" for o in families)
            print(f"{f:<16}{cells}")
        print("\nFamily overall:")
        for f in sorted(families, key=lambda f: -family_rate(tally, f)):
            print(f"  {f:<16} {family_rate(tally, f):5.1f}%{mark(family_rate(tally, f))}")
        comps = sorted((k for k in rate if ":" in k), key=lambda k: -rate[k])
        print("\nBest and worst comps:")
        for key in comps[:8] + ["..."] + comps[-8:]:
            print(f"  {key}" if key == "..." else f"  {rate[key]:5.1f}%  {key}")
        return 0
    for key in sorted(rate, key=lambda k: (k[0], -rate[k])):
        print(f"{rate[key]:5.1f}%  {key}{mark(rate[key])}")
    return 0


def family_rate(tally, family):
    rows = [v for k, v in tally.items() if k.startswith(family + ">")]
    return 100.0 * sum(w for w, _ in rows) / sum(g for _, g in rows)


if __name__ == "__main__":
    raise SystemExit(main())
