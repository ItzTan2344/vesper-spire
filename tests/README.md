# tests/

Headless gdUnit4 6.2.3 suites (`addons/gdUnit4`). Files are `**/*_test.gd` and extend
`GdUnitTestSuite`.

| Folder | Covers | Helper |
|---|---|---|
| `battle/` | `scripts/battle/`: sim, targeting, damage, statuses, triggers, omens, affixes, domains, tactics, turn order | `troop_factory.gd` builds troops in code, so tests don't depend on content files |
| `meta/` | `scripts/meta/`: save, summon, leveling, upgrades, stage flow, records, notices, playtest bot | `meta_helpers.gd` (fresh saves) |
| `content/` | The real `data/`: content invariants, stage reference bands, fresh-account pacing | |
| `scenes/` | Screens and battle playback. Also run by the smoke playtest | `scene_helpers.gd` (preload as `H`): test save setup and restore, button, label and chip lookups |

## Running

Prefer the wrappers. They use a disposable user-data directory and print only failures.

```
python tools/check.py                              # import, all tests, lint, format
python tools/check.py --tests res://tests/battle   # one folder or file
```

Raw command, if you need it (run `--import` first after adding a `class_name`). Exit 0 = pass,
100 = failures. Reports go to `reports/` (git-ignored). Don't add `-d`: a parse error then
hangs Godot in a debugger loop.

```
& "D:\Game\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import
& "D:\Game\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd --ignoreHeadlessMode -a res://tests
```
