"""Headless game inspector: query catalog data, trace deterministic battles, or inspect scenes.

  python tools/game_inspect.py catalog                               # counts summary
  python tools/game_inspect.py catalog --kind troops                 # list all troops + base stats
  python tools/game_inspect.py catalog --kind stages --id stage_10   # one stage
  python tools/game_inspect.py battle --stage stage_10 --seed 7 --trace
  python tools/game_inspect.py battle --team iron_warden,mist_initiate,verdant_acolyte,cinder_ghoul --enemies ...
  python tools/game_inspect.py scene res://scenes/hub/hub.tscn --size 1280x720

Runs 100% headless (`--headless --audio-driver Dummy`). Supports `--json` on all subcommands.
"""

import argparse
import json
import os
import sys
import tempfile

sys.dont_write_bytecode = True
from playtest import DEFAULT_ENGINE, godot_command, run_godot  # noqa: E402


def _invoke(godot, user_args):
    with tempfile.TemporaryDirectory(prefix="godot-inspect-") as tmp:
        env = dict(os.environ, APPDATA=tmp, XDG_DATA_HOME=tmp)
        command = godot_command(godot, "-s", "res://tools/game_inspect_run.gd", "--", *user_args)
        code, log, errors = run_godot(command, env, 180, "JSON:")
    if "INSPECT ERROR:" in log:
        for line in log.splitlines():
            if "INSPECT ERROR:" in line:
                print(line)
        return None, errors, 2
    raw = next((line[5:] for line in log.splitlines() if line.startswith("JSON:")), None)
    if raw is None or code != 0 or errors:
        for err in errors:
            print("ERROR:", err)
        return None, errors, 100
    return json.loads(raw), errors, 0


def _print_catalog(data):
    if "items" not in data:
        for k, v in data.items():
            print(f"{k:<14} {v}")
        return
    items = data["items"]
    if not items:
        print("(no matching items)")
        return
    kind = data["kind"]
    if kind == "troops":
        print(f"{'ID':<20} {'Rarity':<10} {'Family':<16} {'Role':<10} {'Elem':<6} {'HP':>5} {'ATK':>4} {'DEF':>4} {'SPD':>4}")
        for r in items:
            print(f"{r['id']:<20} {r['rarity']:<10} {r['family']:<16} {r['role']:<10} "
                  f"{r['element']:<6} {r['hp']:>5} {r['atk']:>4} {r['def']:>4} {r['spd']:>4}")
    elif kind == "stages":
        print(f"{'ID':<12} {'Lv':>3} {'Boss':<4} {'Name':<24} {'Enemies'}")
        for r in items:
            print(f"{r['id']:<12} {r['level']:>3} {'yes' if r['is_boss'] else 'no':<4} "
                  f"{r['name']:<24} {','.join(r['enemies'])}")
    else:
        for r in items:
            print("  " + "  ".join(f"{k}={v}" for k, v in r.items()))


def _print_battle(data):
    stage = f" ({data['stage']})" if data["stage"] else ""
    print(f"Battle{stage} Lv{data['level']} seed={data['seed']}: "
          f"{data['winner']} won in {data['rounds']} round(s) ({data['events']} events)")
    print(f"{'ID':>2} {'Side':<8} {'Slot':>4} {'Troop':<20} {'HP':>11} {'Dealt':>7} {'Taken':>7} {'Heal':>6} {'Kills':>5}")
    for u in data["units"]:
        hp_str = f"{u['hp']}/{u['max_hp']}" if u["alive"] else f"DEAD/{u['max_hp']}"
        print(f"{u['id']:>2} {u['side']:<8} {u['slot']:>4} {u['troop']:<20} {hp_str:>11} "
              f"{u['damage_dealt']:>7} {u['damage_taken']:>7} {u['healed']:>6} {u['kills']:>5}")
    if "trace" in data:
        print("\nTrace:")
        for ev in data["trace"]:
            parts = [f"r{ev['round']}", ev["type"]]
            if ev["actor"] >= 0:
                parts.append(f"actor={ev['actor']}")
            if ev["target"] >= 0:
                parts.append(f"target={ev['target']}")
            if ev["skill"]:
                parts.append(f"skill={ev['skill']}")
            if ev["amount"]:
                parts.append(f"amt={ev['amount']}" + ("!" if ev["crit"] else ""))
            print("  " + " ".join(parts))


def _print_scene(data):
    print(f"Scene {data['scene']} @ {data['size']} ({len(data['nodes'])} nodes)")
    for n in data["nodes"]:
        if n.get("visible") is False:
            continue
        rect = f" {n['rect']}" if "rect" in n else ""
        text = f" {n['text']!r}" if n.get("text") else ""
        print(f"  {n['class']:<18} {n['path']}{rect}{text}")


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--godot", default=os.environ.get("GODOT_PATH", DEFAULT_ENGINE))
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_cat = sub.add_parser("catalog", help="inspect catalog data")
    p_cat.add_argument("--kind", default="summary",
                       choices=["summary", "troops", "stages", "gear", "boons", "missions"])
    p_cat.add_argument("--id", default="", help="filter to a single item id")
    p_cat.add_argument("--json", action="store_true")

    p_bat = sub.add_parser("battle", help="run a deterministic headless battle and inspect results")
    p_bat.add_argument("--stage", default="-", help="stage id (uses its enemies, omen, affixes, level)")
    p_bat.add_argument("--team", default="-", help="comma-separated attacker troop ids")
    p_bat.add_argument("--enemies", default="-", help="comma-separated defender troop ids")
    p_bat.add_argument("--level", type=int, default=0, help="team level (0 = stage level or 1)")
    p_bat.add_argument("--seed", type=int, default=7)
    p_bat.add_argument("--trace", action="store_true", help="include full event trace")
    p_bat.add_argument("--json", action="store_true")

    p_scn = sub.add_parser("scene", help="inspect a scene's live node tree and rects headlessly")
    p_scn.add_argument("path", help="res:// path to .tscn")
    p_scn.add_argument("--size", default="1280x720")
    p_scn.add_argument("--json", action="store_true")

    args = parser.parse_args()
    if args.cmd == "catalog":
        user_args = ["catalog", args.kind, args.id]
    elif args.cmd == "battle":
        user_args = ["battle", args.stage, args.team, args.enemies,
                     str(args.level), str(args.seed), "1" if args.trace else "0"]
    else:
        user_args = ["scene", args.path, args.size]

    data, _errors, rc = _invoke(args.godot, user_args)
    if rc != 0:
        return rc
    if args.json:
        print(json.dumps(data, indent=2))
        return 0
    if args.cmd == "catalog":
        _print_catalog(data)
    elif args.cmd == "battle":
        _print_battle(data)
    else:
        _print_scene(data)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
