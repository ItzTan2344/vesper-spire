"""Scaffold a valid stage .tres file or a full 10-stage chapter skeleton.

Follows the project's content_test.gd conventions:
  - Bosses on stages 4, 7, 10 (with boss_troop, troop_shards=5, universal_shards=1, first_clear=250)
  - Strictly ascending levels, standard Gold (+160/stage) and XP potion (1 + level // 3) curves
  - 1 universal shard per clear on every stage from Chapter 4 on
  - Valid ext_resource paths checked against res://data/

Usage:
  python "tools/stages/scaffold_stage.py" stage --id stage_4_01 --name "4-1 Ashen Crossing" --level 88 --enemies iron_warden,gale_lancer,ash_canticle,tide_corsair --ref iron_warden,hexwright_corvin,verdant_dryad,prefect_lumen --gear weapon_t4 --dry-run
  python "tools/stages/scaffold_stage.py" chapter --number 4 --name "Chapter 4: The Sunken Crown" --start-level 88 --end-level 106 --dry-run
"""

import argparse
from pathlib import Path
import sys

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "data"
BOSS_INDICES = {4, 7, 10}


def check_exists(folder, resource_id):
    path = DATA / folder / f"{resource_id}.tres"
    if not path.exists():
        raise SystemExit(f"Missing resource: res://data/{folder}/{resource_id}.tres")
    return f"res://data/{folder}/{resource_id}.tres"


def is_legendary_troop(troop_id):
    path = DATA / "troops" / f"{troop_id}.tres"
    return 'rarity = &"legendary"' in path.read_text(encoding="utf-8")


def build_stage_tres(
    stage_id,
    display_name,
    level,
    enemies,
    ref_team,
    gear_id,
    gold,
    is_boss=False,
    boss_troop="",
    omen="",
    affixes=None,
    xp_potions=None,
    crystals=5,
    first_clear_crystals=None,
    troop_shards=None,
    universal_shards=None,
):
    if level < 1:
        raise SystemExit("--level must be positive")
    if len(enemies) != 4:
        raise SystemExit("--enemies must list exactly 4 troop ids")
    if len(ref_team) != 4:
        raise SystemExit("--ref must list exactly 4 troop ids")
    if is_boss and boss_troop and boss_troop not in enemies:
        raise SystemExit(f"--boss '{boss_troop}' must also be listed in --enemies")
    affixes = affixes or []
    if affixes and len(affixes) != 4:
        raise SystemExit("--affixes must list 4 entries (use 'none' for empty slots)")
    gear_ids = [gear_id] if isinstance(gear_id, str) else list(gear_id)
    if not gear_ids:
        raise SystemExit("At least one gear drop is required")

    exts = [
        '[ext_resource type="Script" path="res://scripts/resources/stage_data.gd" id="stage"]',
        '[ext_resource type="Script" path="res://scripts/resources/troop_data.gd" id="troop"]',
        '[ext_resource type="Script" path="res://scripts/resources/gear_data.gd" id="gear"]',
    ]
    has_affix = any(a not in ("", "none", "-") for a in affixes)
    if has_affix:
        exts.append(
            '[ext_resource type="Script" path="res://scripts/resources/affix_data.gd" id="affix"]'
        )
    refs = {}

    def ref_id(folder, res_id):
        key = (folder, res_id)
        if key not in refs:
            path = check_exists(folder, res_id)
            rid = f"r{len(refs) + 1}"
            refs[key] = rid
            exts.append(f'[ext_resource type="Resource" path="{path}" id="{rid}"]')
        return f'ExtResource("{refs[key]}")'

    enemy_refs = ["null" if tid in ("", "none", "-") else ref_id("troops", tid) for tid in enemies]
    ref_refs = ["null" if tid in ("", "none", "-") else ref_id("troops", tid) for tid in ref_team]
    legendary_refs = [
        tid for tid in ref_team if tid not in ("", "none", "-") and is_legendary_troop(tid)
    ]
    if legendary_refs:
        raise SystemExit(f"--ref cannot include Legendary troops: {', '.join(legendary_refs)}")
    boss_ref = ref_id("troops", boss_troop) if is_boss and boss_troop else ""
    omen_ref = ref_id("omens", omen) if omen else ""
    affix_refs = (
        ["null" if a in ("", "none", "-") else ref_id("affixes", a) for a in affixes]
        if has_affix
        else []
    )
    gear_refs = [ref_id("gear", gid) for gid in gear_ids]

    xp_potions = (1 + level // 3) if xp_potions is None else xp_potions
    first_clear_crystals = (
        (250 if is_boss else 100) if first_clear_crystals is None else first_clear_crystals
    )
    troop_shards = (5 if is_boss else 0) if troop_shards is None else troop_shards
    universal_shards = (1 if is_boss else 0) if universal_shards is None else universal_shards
    lines = [
        '[gd_resource type="Resource" script_class="StageData" format=3]',
        "",
        *exts,
        "",
        "[resource]",
        'script = ExtResource("stage")',
        f'id = &"{stage_id}"',
        f'display_name = "{display_name}"',
        f"level = {level}",
        f'enemies = Array[ExtResource("troop")]([{", ".join(enemy_refs)}])',
    ]
    if is_boss:
        lines.append("is_boss = true")
        if boss_ref:
            lines.append(f"boss_troop = {boss_ref}")
    if omen_ref:
        lines.append(f"omen = {omen_ref}")
    if affix_refs:
        lines.append(f'affixes = Array[ExtResource("affix")]([{", ".join(affix_refs)}])')
    lines += [
        f"gold = {gold}",
        f"crystals = {crystals}",
        f"first_clear_crystals = {first_clear_crystals}",
        f"xp_potions = {xp_potions}",
        f'gear_drops = Array[ExtResource("gear")]([{", ".join(gear_refs)}])',
    ]
    if troop_shards:
        lines.append(f"troop_shards = {troop_shards}")
    if universal_shards:
        lines.append(f"universal_shards = {universal_shards}")
    lines.append(f'reference_team = Array[ExtResource("troop")]([{", ".join(ref_refs)}])')
    return "\n".join(lines) + "\n"


def build_chapter_tres(number, display_name, stage_ids):
    exts = [
        '[ext_resource type="Script" path="res://scripts/resources/chapter_data.gd" id="chapter"]',
        '[ext_resource type="Script" path="res://scripts/resources/stage_data.gd" id="stage"]',
    ]
    refs = []
    for i, sid in enumerate(stage_ids, 1):
        exts.append(
            f'[ext_resource type="Resource" path="res://data/stages/{sid}.tres" id="s{i}"]'
        )
        refs.append(f'ExtResource("s{i}")')
    return "\n".join(
        [
            '[gd_resource type="Resource" script_class="ChapterData" format=3]',
            "",
            *exts,
            "",
            "[resource]",
            'script = ExtResource("chapter")',
            f'id = &"chapter_{number}"',
            f'display_name = "{display_name}"',
            f'stages = Array[ExtResource("stage")]([{", ".join(refs)}])',
            "",
        ]
    )


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_stage = sub.add_parser("stage", help="create one stage .tres")
    p_stage.add_argument("--id", required=True, help="stage id, e.g. stage_4_01")
    p_stage.add_argument("--name", required=True, help='display name, e.g. "4-1 Ashen Crossing"')
    p_stage.add_argument("--level", type=int, required=True)
    p_stage.add_argument("--enemies", required=True, help="4 comma-separated troop ids")
    p_stage.add_argument("--ref", required=True, help="4 comma-separated non-Legendary troop ids")
    p_stage.add_argument("--gear", default="weapon_t4", help="gear id (default weapon_t4)")
    p_stage.add_argument("--gold", type=int, default=4660)
    p_stage.add_argument("--boss", default="", help="boss troop id (marks stage as boss)")
    p_stage.add_argument("--omen", default="", help="optional omen id")
    p_stage.add_argument("--affixes", default="", help="4 comma-separated affix ids or 'none'")
    p_stage.add_argument("--dry-run", action="store_true", help="print instead of writing")
    p_stage.add_argument("--force", action="store_true", help="overwrite existing file")

    p_ch = sub.add_parser("chapter", help="create a 10-stage chapter skeleton")
    p_ch.add_argument("--number", type=int, required=True, help="chapter number, e.g. 4")
    p_ch.add_argument("--name", required=True, help='chapter title, e.g. "Chapter 4: ..."')
    p_ch.add_argument("--start-level", type=int, required=True)
    p_ch.add_argument("--end-level", type=int, required=True)
    p_ch.add_argument("--base-gold", type=int, default=4660, help="gold for stage N-1 (+160/stage)")
    p_ch.add_argument("--enemies", default="iron_warden,gale_lancer,ash_canticle,tide_corsair")
    p_ch.add_argument("--ref", default="iron_warden,hexwright_corvin,verdant_dryad,prefect_lumen")
    p_ch.add_argument("--bosses", default="", help="3 comma-separated boss troop ids for stages 4, 7, 10")
    p_ch.add_argument("--gear", default="weapon_t4")
    p_ch.add_argument("--dry-run", action="store_true", help="print plan without writing")
    p_ch.add_argument("--force", action="store_true", help="overwrite existing files")

    args = parser.parse_args()
    if args.cmd == "stage":
        content = build_stage_tres(
            args.id,
            args.name,
            args.level,
            [x.strip() for x in args.enemies.split(",") if x.strip()],
            [x.strip() for x in args.ref.split(",") if x.strip()],
            args.gear,
            args.gold,
            is_boss=bool(args.boss),
            boss_troop=args.boss,
            omen=args.omen,
            affixes=[x.strip() for x in args.affixes.split(",")] if args.affixes else None,
        )
        out = DATA / "stages" / f"{args.id}.tres"
        if args.dry_run:
            print(f"# {out}\n{content}")
            return 0
        if out.exists() and not args.force:
            raise SystemExit(f"Already exists (pass --force to overwrite): {out}")
        out.write_text(content, encoding="utf-8")
        print(f"Wrote {out}")
        return 0

    if args.number < 1:
        raise SystemExit("--number must be positive")
    if args.start_level < 1:
        raise SystemExit("--start-level must be positive")
    if args.end_level - args.start_level < 9:
        raise SystemExit("--end-level must be at least --start-level + 9 (strictly ascending)")
    enemies = [x.strip() for x in args.enemies.split(",") if x.strip()]
    ref = [x.strip() for x in args.ref.split(",") if x.strip()]
    bosses = [x.strip() for x in args.bosses.split(",") if x.strip()] if args.bosses else []
    if bosses and len(bosses) != 3:
        raise SystemExit("--bosses must list exactly 3 troop ids (for stages 4, 7, 10)")
    boss_map = dict(zip((4, 7, 10), bosses)) if bosses else {}
    stage_ids = []
    outputs = {}
    for i in range(1, 11):
        sid = f"stage_{args.number}_{i:02d}"
        stage_ids.append(sid)
        level = round(args.start_level + (args.end_level - args.start_level) * (i - 1) / 9.0)
        is_boss = i in BOSS_INDICES
        stage_enemies = list(enemies)
        boss_troop = ""
        if is_boss:
            boss_troop = boss_map.get(i, stage_enemies[1])
            if boss_troop not in stage_enemies:
                stage_enemies[1] = boss_troop
        content = build_stage_tres(
            sid,
            f"{args.number}-{i} Stage {i}" + (" Boss" if is_boss else ""),
            level,
            stage_enemies,
            ref,
            args.gear,
            args.base_gold + (i - 1) * 160,
            is_boss=is_boss,
            boss_troop=boss_troop,
            # Update 064: without shards, late accounts sit at their star level cap and stall.
            universal_shards=1 if is_boss or args.number >= 4 else 0,
        )
        out = DATA / "stages" / f"{sid}.tres"
        if args.dry_run:
            print(f"[dry-run] {out.relative_to(ROOT)} (Lv {level}{' BOSS' if is_boss else ''})")
        outputs[out] = content
    ch_out = DATA / "stages" / f"chapter_{args.number}.tres"
    outputs[ch_out] = build_chapter_tres(args.number, args.name, stage_ids)
    if args.dry_run:
        print(f"[dry-run] {ch_out.relative_to(ROOT)}")
    else:
        # Validate the entire chapter before writing any stage.
        for out in outputs:
            if out.exists() and not args.force:
                raise SystemExit(f"Already exists (pass --force to overwrite): {out}")
        for out, content in outputs.items():
            out.write_text(content, encoding="utf-8")
            print(f"Wrote {out.relative_to(ROOT)}")
        print("Next: add the finale level to FINAL_LEVELS in tests/content/content_test.gd, then")
        print("follow workflow B in tools/stages/README.md (content test first, then tune.py solve).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
