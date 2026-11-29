# 002: Card design

- **Date:** 2026-11-20
- **Status:** approved (2026-11-20)
- **Asked by the user:** the game looks decent now, so the troop cards should look like real cards, not placeholders.

## Decisions
- **Scope** (user): portrait art plus a real card frame (rarity-specific borders, ornate corners, nameplate, foil on high rarities). Same card size and same info as today.
- **Style** (user): stay with Moonlit Arcana (indigo night, gold trim, glowing elements); frames get more ornate by rarity.
- **Art source** (user): hand-written SVG drawn by agents, picked by trial. Trial run 2026-11-20 with 3 sample troops + 3 frames each (`art_trials/`, to be deleted):

  | Agent | Time | Output tokens | Est. API cost |
  |---|---|---|---|
  | Claude Sonnet 5.5 | 1 m 51 s | 16.4k | $0.34 |
  | GPT-6.2-Sol (medium) | 5 m 49 s | 15.2k | $0.33 |
  | GPT-6.2-Astra (medium) | 5 m 04 s | 8.9k | $0.93 |
  | Claude Opus 5.5 | 6 m 30 s | 36.9k | $1.28 |

  User's verdict: Opus most consistent; Sonnet's simplicity suits low-rarity cards; Sol's frames best but its figures looked distorted; Astra's illustration best. **Chosen: GPT-6.2-Sol draws the full roster, with my guidance** (proportion fixes, Astra's full-body readability, Opus's shared rules, simpler commons).
- **Roster round** (GPT-6.2-Sol, high reasoning): 15 portraits + 4 frames in `art_trials/sol_final/`; 12 m 49 s, 31.6k output tokens, ~$0.80 est. API cost. Sol's own note: Cinder Ghoul's stance reads like a fighter, not a starving ghoul.
- Rarities in the data are common, rare, epic, legendary, so a fourth frame (rare) is needed.

- **Art approved** (user, 2026-11-20): Sol's roster as drawn.
- **Wiring** (my defaults, small): `TroopData.art` (Texture2D) is set per troop in the `.tres`; frames are looked up by rarity name (`assets/cards/frames/<rarity>.svg`), so they are not per-troop data. Cards with no art or no frame keep the old monogram look. Active/selected/hover shows a 3 px gold ring (a flat-style shadow would tint the transparent middle, so the old soft glow and drop shadow are gone on framed cards). The old moving foil band is not used on framed cards: the frames carry the rarity look.

## Changes
- `assets/cards/portraits/*.svg` (15), `assets/cards/frames/*.svg` (4: common, rare, epic, legendary), copied from the chosen drafts; `art_trials/` deleted.
- `scripts/resources/troop_data.gd`: `art`. `data/troops/*.tres`: `art` linked.
- `scenes/battle/troop_card.gd`: frame drawn as the panel stylebox, plus a clipped frame overlay on the art window so corner ornaments show; gold ring; monogram fallback.
- `CREDITS.md`: card art entry.
- Tests: +2 (every troop has art and a frame; card shows art and falls back). 173 pass, gdlint and format clean. Checked in the real game with `tools/capture.gd` (Troops and Battle screens).
- Also fixed: duplicate `var won` in `battle.gd` `_finish` (editor reload error, from 001).
- Not done: Cinder Ghoul pose is stiff (Sol's own note); no moving foil on framed cards.
