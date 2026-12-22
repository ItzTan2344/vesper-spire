"""Safely edit an existing stage .tres file with full validation (no Godot boot needed).

Applies level, enemy swaps, reference team, omen, affixes, or reward changes and rewrites
the .tres with clean ext_resource ids validated against res://data/.

Usage:
  python "tools/stages/edit_stage.py" stage_2_08 --level 59 --dry-run
  python "tools/stages/edit_stage.py" stage_2_08 --swap verdant_stag=gale_lancer
  python "tools/stages/edit_stage.py" stage_3_07 --ref iron_warden,hexwright_corvin,verdant_mystic,verdant_dryad
"""

import argparse
from pathlib import Path
import re
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from scaffold_stage import DATA, ROOT, build_stage_tres  # noqa: E402

EXT_RE = re.compile(r'\[ext_resource\s+type="([^"]+)"\s+path="([^"]+)"\s+id="([^"]+)"\]')
EXT_REF_RE = re.compile(r'ExtResource\("([^"]+)"\)')


def _stem_from_path(res_path):
    return Path(res_path.replace("res://", "")).stem


def parse_stage_tres(path):
    text = path.read_text(encoding="utf-8")
    ext_map = {rid: res_path for _, res_path, rid in EXT_RE.findall(text)}
    body = text.split("[resource]", 1)[1]
    fields = {}
    for raw in body.splitlines():
        line = raw.strip()
        if not line or "=" not in line:
            continue
        key, val = [part.strip() for part in line.split("=", 1)]
        fields[key] = val

    def resolve_one(val):
        match = EXT_REF_RE.search(val or "")
        return _stem_from_path(ext_map[match.group(1)]) if match else ""

    def resolve_array(val):
        if not val or "[" not in val:
            return []
        inner = val[val.rfind("[") + 1 : val.rfind("]")]
        out = []
        for item in inner.split(","):
            tok = item.strip()
            if not tok:
                continue
            if tok == "null":
                out.append("none")
            else:
                out.append(resolve_one(tok))
        return out

    return {
        "id": fields["id"].strip('&"'),
        "display_name": fields["display_name"].strip('"'),
        "level": int(fields["level"]),
        "enemies": resolve_array(fields.get("enemies", "")),
        "is_boss": fields.get("is_boss") == "true",
        "boss_troop": resolve_one(fields.get("boss_troop", "")),
        "omen": resolve_one(fields.get("omen", "")),
        "affixes": resolve_array(fields.get("affixes", "")),
        "gold": int(fields.get("gold", "0")),
        "crystals": int(fields.get("crystals", "5")),
        "first_clear_crystals": int(fields.get("first_clear_crystals", "100")),
        "xp_potions": int(fields.get("xp_potions", "1")),
        "gear_drops": resolve_array(fields.get("gear_drops", "")),
        "troop_shards": int(fields.get("troop_shards", "0")),
        "universal_shards": int(fields.get("universal_shards", "0")),
        "reference_team": resolve_array(fields.get("reference_team", "")),
    }


def render(data):
    return build_stage_tres(
        data["id"],
        data["display_name"],
        data["level"],
        data["enemies"],
        data["reference_team"],
        data["gear_drops"],
        data["gold"],
        is_boss=data["is_boss"],
        boss_troop=data["boss_troop"],
        omen=data["omen"],
        affixes=data["affixes"] or None,
        xp_potions=data["xp_potions"],
        crystals=data["crystals"],
        first_clear_crystals=data["first_clear_crystals"],
        troop_shards=data["troop_shards"],
        universal_shards=data["universal_shards"],
    )


def update_stage(stage_id, **changes):
    path = DATA / "stages" / f"{stage_id}.tres"
    content = render({**parse_stage_tres(path), **changes})
    path.write_text(content, encoding="utf-8")


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("stage", help="stage id, e.g. stage_2_08")
    parser.add_argument("--name", help="override display_name")
    parser.add_argument("--level", type=int, help="override stage level")
    parser.add_argument("--swap", action="append", default=[], metavar="OLD=NEW", help="replace an enemy; repeatable")
    parser.add_argument("--enemies", help="replace all 4 enemies (comma-separated)")
    parser.add_argument("--ref", help="replace reference_team (4 comma-separated ids, or '-' for null)")
    parser.add_argument("--boss", help="override boss_troop (must be in enemies)")
    parser.add_argument("--omen", help="set omen id, or 'none' to clear")
    parser.add_argument("--affixes", help="set 4 comma-separated affix ids/'none', or 'none' to clear")
    parser.add_argument("--gold", type=int, help="override gold reward")
    parser.add_argument("--xp-potions", type=int, help="override xp_potions reward")
    parser.add_argument("--gear", help="replace gear_drops (comma-separated gear ids)")
    parser.add_argument("--dry-run", action="store_true", help="print result instead of writing")
    args = parser.parse_args()

    path = DATA / "stages" / f"{args.stage}.tres"
    if not path.exists():
        raise SystemExit(f"Stage file not found: {path.relative_to(ROOT)}")
    data = parse_stage_tres(path)

    if args.name:
        data["display_name"] = args.name
    if args.level is not None:
        if args.level < 1:
            raise SystemExit("--level must be positive")
        data["level"] = args.level
    if args.enemies:
        data["enemies"] = [x.strip() for x in args.enemies.split(",") if x.strip()]
    for pair in args.swap:
        if "=" not in pair:
            raise SystemExit(f"Bad --swap (expected OLD=NEW): {pair}")
        old, new = [x.strip() for x in pair.split("=", 1)]
        if old not in data["enemies"]:
            raise SystemExit(f"{old} is not in {args.stage} enemies ({', '.join(data['enemies'])})")
        idx = data["enemies"].index(old)
        data["enemies"][idx] = new
        if data["boss_troop"] == old:
            data["boss_troop"] = new
    if args.ref:
        data["reference_team"] = [x.strip() for x in args.ref.split(",") if x.strip()]
    if args.boss:
        data["is_boss"] = True
        data["boss_troop"] = args.boss
    if args.omen is not None:
        data["omen"] = "" if args.omen in ("", "none", "-") else args.omen
    if args.affixes is not None:
        if args.affixes in ("", "none", "-"):
            data["affixes"] = []
        else:
            data["affixes"] = [x.strip() for x in args.affixes.split(",")]
    if args.gold is not None:
        data["gold"] = args.gold
    if args.xp_potions is not None:
        data["xp_potions"] = args.xp_potions
    if args.gear:
        data["gear_drops"] = [x.strip() for x in args.gear.split(",") if x.strip()]

    content = render(data)
    if args.dry_run:
        print(f"# {path.relative_to(ROOT)}\n{content}")
        return 0
    path.write_text(content, encoding="utf-8")
    print(f"Updated {path.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
