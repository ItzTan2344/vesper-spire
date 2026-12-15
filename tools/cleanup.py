"""Clean up agent leftovers: reports/ artifacts, __pycache__, untracked scratch scripts, orphan .uid files, and stale temp dirs.

  python tools/cleanup.py                          # dry-run preview (safe, deletes nothing)
  python tools/cleanup.py --apply                  # delete all detected leftovers
  python tools/cleanup.py --only reports --apply   # clean only reports/
  python tools/cleanup.py --only scratch,orphans --check   # exit 100 if throwaway/orphan files exist
  python tools/cleanup.py --older-than-days 7 --apply      # only delete items older than 7 days
  python tools/cleanup.py --json                   # machine-readable JSON report

Safety: dry-run by default; never deletes git-tracked files or the player's real save directory.
"""

import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time

sys.dont_write_bytecode = True
from playtest import REPORTS, ROOT  # noqa: E402

CATEGORIES = ("reports", "cache", "scratch", "orphans", "temp")
SKIP_DIRS = {".git", ".godot", "addons", "android"}
SCRATCH_NAME = re.compile(
    r"^(?:tmp_|_tmp_|_test_|scratch_|debug_|throwaway_).*"
    r"|\.(?:tmp|bak|orig)$",
    re.IGNORECASE,
)
TEMP_PREFIXES = (
    "godot-check-", "godot-import-", "godot-test-", "godot-validate-",
    "godot-playtest-", "godot-smoke-", "godot-ui-audit-", "godot-inspect-",
    "godot-capture-", "godot-bench-", "godot-drive-", "godot-spire-",
    "godot-boon-", "godot-sim-", "godot-tune-", "godot-ref-",
)


def _tracked_files(root):
    result = subprocess.run(
        ["git", "ls-files"], cwd=root, capture_output=True, text=True,
        encoding="utf-8", errors="replace",
    )
    if result.returncode != 0:
        return set()
    return {line.strip().replace("\\", "/") for line in result.stdout.splitlines() if line.strip()}


def _entry_size(path):
    if path.is_file():
        try:
            return path.stat().st_size
        except OSError:
            return 0
    total = 0
    for child in path.rglob("*"):
        if child.is_file():
            try:
                total += child.stat().st_size
            except OSError:
                pass
    return total


def _is_old_enough(path, older_than_days, now):
    if older_than_days <= 0:
        return True
    try:
        age_days = (now - path.stat().st_mtime) / 86400.0
        return age_days >= older_than_days
    except OSError:
        return False


def scan_leftovers(root=ROOT, categories=CATEGORIES, older_than_days=0.0,
                   temp_dir=None, check_git=True):
    """Return list of candidate leftover dicts: {category, path, rel, bytes, is_dir}."""
    root = Path(root)
    reports_dir = root / "reports"
    tracked = _tracked_files(root) if check_git else set()
    now = time.time()
    selected = set(categories)
    items = []
    seen = set()

    def add(category, path):
        resolved = path.resolve()
        if resolved in seen or not path.exists():
            return
        if not _is_old_enough(path, older_than_days, now):
            return
        try:
            rel = path.relative_to(root).as_posix()
        except ValueError:
            rel = str(path)
        if rel in tracked:
            return
        seen.add(resolved)
        items.append({
            "category": category,
            "path": str(path),
            "rel": rel,
            "bytes": _entry_size(path),
            "is_dir": path.is_dir(),
        })

    if "reports" in selected and reports_dir.is_dir():
        for entry in sorted(reports_dir.iterdir()):
            add("reports", entry)

    if "cache" in selected:
        for path in sorted(root.rglob("__pycache__")):
            if path.is_dir() and not SKIP_DIRS.intersection(path.relative_to(root).parts):
                add("cache", path)
        for path in sorted(root.rglob("*.pyc")):
            if path.is_file() and not SKIP_DIRS.intersection(path.relative_to(root).parts):
                if path.parent.name != "__pycache__":
                    add("cache", path)

    if "scratch" in selected:
        for path in sorted(root.rglob("*")):
            if not path.is_file():
                continue
            rel_parts = path.relative_to(root).parts
            if SKIP_DIRS.intersection(rel_parts) or (rel_parts and rel_parts[0] == "reports"):
                continue
            rel = path.relative_to(root).as_posix()
            if rel in tracked:
                continue
            if SCRATCH_NAME.search(path.name):
                add("scratch", path)
            elif len(rel_parts) == 1 and path.suffix in (".gd", ".tscn", ".py"):
                # Untracked loose script/scene dropped directly in project root.
                add("scratch", path)

    if "orphans" in selected:
        for path in sorted(root.rglob("*.uid")):
            if not path.is_file():
                continue
            rel_parts = path.relative_to(root).parts
            if SKIP_DIRS.intersection(rel_parts):
                continue
            target = path.with_suffix("")
            if not target.exists():
                add("orphans", path)

    if "temp" in selected:
        base = Path(temp_dir) if temp_dir is not None else Path(tempfile.gettempdir())
        if base.is_dir():
            for entry in sorted(base.iterdir()):
                if entry.is_dir() and entry.name.startswith(TEMP_PREFIXES):
                    add("temp", entry)

    return items


def delete_items(items):
    """Delete scanned leftover paths. Returns (deleted_count, errors)."""
    deleted = 0
    errors = []
    for item in items:
        path = Path(item["path"])
        try:
            if path.is_dir():
                shutil.rmtree(path)
            elif path.exists():
                path.unlink()
            deleted += 1
        except OSError as error:
            errors.append(f"{item['rel']}: {error}")
    return deleted, errors


def _fmt_bytes(num):
    if num >= 1024 * 1024:
        return f"{num / (1024 * 1024):.1f} MB"
    if num >= 1024:
        return f"{num / 1024:.1f} KB"
    return f"{num} B"


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--apply", action="store_true",
                        help="actually delete found leftovers (default is safe dry-run)")
    parser.add_argument("--only", default=",".join(CATEGORIES),
                        help="comma-separated categories: " + ",".join(CATEGORIES))
    parser.add_argument("--older-than-days", type=float, default=0.0,
                        help="only include items modified at least N days ago")
    parser.add_argument("--check", action="store_true",
                        help="exit 100 if any matching leftovers exist (for post-task hygiene)")
    parser.add_argument("--json", action="store_true", help="print machine-readable JSON")
    args = parser.parse_args()

    cats = [c.strip() for c in args.only.split(",") if c.strip()]
    bad = [c for c in cats if c not in CATEGORIES]
    if bad:
        parser.error(f"unknown category: {', '.join(bad)} (valid: {', '.join(CATEGORIES)})")

    items = scan_leftovers(ROOT, categories=cats, older_than_days=args.older_than_days)
    total_bytes = sum(i["bytes"] for i in items)
    deleted, errors = (0, [])
    if args.apply and items:
        deleted, errors = delete_items(items)

    payload = {
        "applied": args.apply,
        "categories": cats,
        "count": len(items),
        "deleted": deleted,
        "total_bytes": total_bytes,
        "errors": errors,
        "items": items,
    }
    if args.json:
        print(json.dumps(payload, indent=2))
    else:
        if not items:
            print("cleanup: clean (0 leftovers)")
        else:
            by_cat = {}
            for item in items:
                by_cat.setdefault(item["category"], []).append(item)
            for cat in cats:
                group = by_cat.get(cat, [])
                if not group:
                    continue
                cat_bytes = sum(i["bytes"] for i in group)
                print(f"[{cat}] {len(group)} item(s) ({_fmt_bytes(cat_bytes)})")
                for item in group[:15]:
                    tag = "/" if item["is_dir"] else ""
                    print(f"  {item['rel']}{tag} ({_fmt_bytes(item['bytes'])})")
                if len(group) > 15:
                    print(f"  ... and {len(group) - 15} more")
            action = f"deleted {deleted}/{len(items)}" if args.apply else f"would delete {len(items)}"
            print(f"cleanup: {action} item(s) ({_fmt_bytes(total_bytes)})"
                  + ("" if args.apply else " [dry-run; pass --apply to delete]"))
        for err in errors:
            print("ERROR:", err)

    if errors:
        return 100
    if args.check and items and not args.apply:
        return 100
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
