# 026: Documentation audit

- **Date:** 2026-12-01
- **Status:** approved (2026-12-01)
- **Asked by the user:** Check documentation references and bring the docs up to date.

## Decisions

- Use the current project, commands and approved updates as the reference for active guides. Keep previous run notes as dated records with links to the current guides.
- Renumbered this entry from 025 to 026 after the concurrent auto-improve run took 025.

## Changes

- Refresh the project overview and onboarding notes through Update 024, including campaign finale levels, gear sets and recent screen features.
- Check CLI commands and paths against the Python wrappers and content tests. Link the pinned Godot release, current gdUnit4 upstream and local licence.
- Mark the Update 014 handoff notes as historical, refresh completed items in the improvement log and repair one mixed-encoding character in Update 016.
- In the approved follow-up, fix the JSON parse failure in `.mcp.json` by using forward slashes in `GODOT_PATH` and update the setup guide.

## Verification

- Checked local Markdown links and heading anchors, the external links in the current setup and credits guides, and representative stage-tool commands including edit and scaffold dry runs.
- `python tools/verify.py` passed import, all 277 headless tests, lint, formatting, resource references, content validation and navigation smoke.
- Loaded the corrected `.mcp.json` and started the pinned server over stdio. It listed 14 tools and returned Godot 4.7.2 from `get_godot_version`.
