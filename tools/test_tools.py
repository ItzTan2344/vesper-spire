"""Fast pure-Python unit tests for agent tools under tools/."""

from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True
TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import capture  # noqa: E402
import check  # noqa: E402
import cleanup  # noqa: E402
import playtest  # noqa: E402
import validate  # noqa: E402


class CheckHelpersTest(unittest.TestCase):
    def test_parse_summary_and_orphans_flagged(self):
        ok_log = (
            "Run Test Suite\n"
            "Overall Summary: 42 test cases | 0 errors | 0 failures | 0 flaky | 0 skipped | 0 orphans |\n"
        )
        summary = check.parse_summary(ok_log)
        self.assertEqual(summary["cases"], 42)
        self.assertEqual(summary["orphans"], 0)
        self.assertEqual(check.test_problems(ok_log), [])

        orphan_log = (
            "Overall Summary: 10 test cases | 0 errors | 0 failures | 0 flaky | 0 skipped | 2 orphans |\n"
        )
        problems = check.test_problems(orphan_log)
        self.assertTrue(any("orphan" in p for p in problems))

    def test_script_error_and_failed_case_detected(self):
        bad_log = (
            "res://tests/battle/damage_test.gd:12 FAILED\n"
            "  Expecting 10 but was 9\n\n"
            "SCRIPT ERROR: Invalid call on Nil\n"
            "Overall Summary: 1 test cases | 0 errors | 1 failures | 0 flaky | 0 skipped | 0 orphans |\n"
        )
        problems = check.test_problems(bad_log)
        self.assertTrue(any("FAILED" in p for p in problems))
        self.assertTrue(any("SCRIPT ERROR: Invalid call on Nil" in p for p in problems))

    def test_discover_shards_covers_all_test_folders(self):
        shards = check.discover_shards(playtest.ROOT)
        self.assertTrue(any(s.endswith("/battle") for s in shards))
        self.assertTrue(any(s.endswith("/meta") for s in shards))
        self.assertTrue(any(s.endswith("/scenes") for s in shards))
        self.assertTrue(any("pacing_test.gd" in s for s in shards))
        self.assertTrue(any("stage_balance_test.gd" in s for s in shards))
        self.assertTrue(any("content_test.gd" in s for s in shards))

    def test_parse_test_args_dedupes_and_splits(self):
        parsed = check.parse_test_args(["res://tests/battle,res://tests/meta", "res://tests/battle"])
        self.assertEqual(parsed, ["res://tests/battle", "res://tests/meta"])


class CaptureDiffTest(unittest.TestCase):
    def test_diff_directories_identical_and_changed(self):
        from PIL import Image

        with tempfile.TemporaryDirectory() as tmp:
            before = Path(tmp) / "before"
            after = Path(tmp) / "after"
            out = Path(tmp) / "diff"
            before.mkdir()
            after.mkdir()
            Image.new("RGB", (16, 16), (10, 20, 30)).save(before / "same.png")
            Image.new("RGB", (16, 16), (10, 20, 30)).save(after / "same.png")
            Image.new("RGB", (16, 16), (10, 20, 30)).save(before / "moved.png")
            Image.new("RGB", (16, 16), (60, 20, 30)).save(after / "moved.png")

            report = capture.diff_directories(before, after, out_dir=out, threshold=2)
            self.assertTrue(report["any_diff"])
            by_name = {r["file"]: r for r in report["files"]}
            self.assertEqual(by_name["same.png"]["status"], "identical")
            self.assertEqual(by_name["same.png"]["mae"], 0.0)
            self.assertEqual(by_name["moved.png"]["status"], "changed")
            self.assertGreater(by_name["moved.png"]["changed_pct"], 99.0)
            self.assertTrue((out / "moved.png").is_file())


class ToolCliHelpTest(unittest.TestCase):
    def test_all_python_tools_print_help_cleanly(self):
        scripts = [
            "tools/verify.py",
            "tools/check.py",
            "tools/validate.py",
            "tools/playtest.py",
            "tools/ui_audit.py",
            "tools/game_inspect.py",
            "tools/capture.py",
            "tools/bench.py",
            "tools/drive.py",
            "tools/cleanup.py",
            "tools/spire_playtest.py",
            "tools/boon_sim.py",
        ]
        for script in scripts:
            result = subprocess.run(
                [sys.executable, "-B", script, "--help"],
                cwd=playtest.ROOT, capture_output=True, text=True,
                encoding="utf-8", errors="replace",
            )
            self.assertEqual(result.returncode, 0, msg=f"{script} --help failed: {result.stderr}")

    def test_validate_refs_clean(self):
        problems = [p for p in validate.check_refs() if p.startswith("PROBLEM")]
        self.assertEqual(problems, [])


class CleanupTest(unittest.TestCase):
    def test_scan_and_delete_categories_safely(self):
        with tempfile.TemporaryDirectory() as tmp, tempfile.TemporaryDirectory() as tmp_os:
            root = Path(tmp)
            (root / "reports" / "shot_01").mkdir(parents=True)
            (root / "reports" / "shot_01" / "hub.png").write_bytes(b"png")
            (root / "tools" / "__pycache__").mkdir(parents=True)
            (root / "tools" / "__pycache__" / "a.pyc").write_bytes(b"pyc")
            (root / "tools" / "tmp_probe.gd").write_text("extends Node\n", encoding="utf-8")
            (root / "tools" / "gone.gd.uid").write_text("uid://abc\n", encoding="utf-8")
            (root / "tools" / "keep.gd").write_text("extends Node\n", encoding="utf-8")
            (root / "tools" / "keep.gd.uid").write_text("uid://keep\n", encoding="utf-8")
            (Path(tmp_os) / "godot-check-stale123").mkdir()

            items = cleanup.scan_leftovers(root=root, temp_dir=tmp_os, check_git=False)
            cats = {i["category"] for i in items}
            self.assertEqual(cats, {"reports", "cache", "scratch", "orphans", "temp"})
            rels = {i["rel"] for i in items}
            self.assertNotIn("tools/keep.gd", rels)
            self.assertNotIn("tools/keep.gd.uid", rels)

            deleted, errors = cleanup.delete_items(items)
            self.assertEqual(errors, [])
            self.assertEqual(deleted, len(items))
            self.assertTrue((root / "tools" / "keep.gd").exists())
            self.assertTrue((root / "tools" / "keep.gd.uid").exists())
            self.assertFalse((root / "tools" / "tmp_probe.gd").exists())
            self.assertFalse((root / "tools" / "gone.gd.uid").exists())


if __name__ == "__main__":
    unittest.main()
