# 043: Prism Wardens archetype and Battlefield Domains

- **Date:** 2026-12-15
- **Status:** approved (2026-12-15)
- **Asked by the user:** Add a new archetype whose mechanics revolve around manipulating the battlefield (like a "Domain Expansion"), designed to be versatile and splashable into mixed teams without needing the whole family.

## Decisions
- **Theme (user):** Reality/geometry architects — glass, mirrors, brass wards, and spatial rifts. Named **Prism Wardens** (`prism_wardens`, tag `Prism`).
- **Domain mechanic (user):** Active skills deploy a Battlefield Domain for N rounds; only one Domain can be active at a time (new casts overwrite/clash the existing Domain), and archetype troops gain extra effects while a Domain is active.
- **Terminology (user):** Player-facing UI, skill descriptions, cut-in banners (`TERRITORY CLAIMED` / `TERRITORY CLASH`), combat log, and passives call the mechanic **Territory** rather than Domain Expansion so it feels distinct from other games.
- **Stage Omen interaction & visuals (user):** Domains stack alongside Chapter 2 Stage Omens, with a dramatic battlefield shift (cast/clash banner + backdrop/floor tint + geometric floor ward, respecting Reduce Effects).
- **Roster & banner (user):** 5 troops (1 Common, 2 Rare, 1 Epic, 1 Legendary; 1 per element) on their own featured banner (separate pity, exclusive to the banner, matching Astral Conclave).
- **Splashable versatility (user):** Every Prism Warden works independently in mixed teams — Domains buff all allies on the deploying side regardless of family, and passives/bonuses key off active Domains (`DOMAIN_ACTIVE` / `ALLY_DOMAIN_ACTIVE`) rather than family-locked conditions.
- **Data shape (me, default):** `DomainData` resource in `data/domains/`, referenced directly from `SkillData.domain` so multi-target skills deploy their Domain once per cast before hits resolve. `ConditionData` gains `DOMAIN_ACTIVE` and `ALLY_DOMAIN_ACTIVE`.
- **Stat application (me, default):** `BattleUnit` snapshots post-setup bonus fields so applying, clashing, and expiring Domain stat modifiers is drift-free and never collides with skill statuses or Stage Omens.

## Changes
- **Domain engine:**
  - New `scripts/resources/domain_data.gd` (`DomainData`: duration, color, `ally_bonuses`, `enemy_bonuses`, `ally_passive`, `enemy_passive`).
  - `scripts/resources/skill_data.gd` (`domain`), `scripts/resources/condition_data.gd` (`DOMAIN_ACTIVE`, `ALLY_DOMAIN_ACTIVE`).
  - `scripts/battle/battle_event.gd` (`DOMAIN_DEPLOYED`, `DOMAIN_EXPIRED`), `scripts/battle/battle_unit.gd` (`snapshot_bonuses`, `restore_base_bonuses`), `scripts/battle/battle_sim.gd` (single-active domain state, clash/overwrite, round-end tick/expiry, live stat sync, domain passives, condition checks).
  - `scripts/battle/battle_log.gd` & `scripts/meta/skill_text.gd` (plain-English domain rules and combat log entries).
- **Content:**
  - `data/families/prism_wardens.tres` (2: +10% ATK, +10% Resistance · 4: +10% HP, +8% Crit Rate), registered in `data/balance.tres`.
  - 5 Domains in `data/domains/`: `mirror_lattice.tres`, `cinder_prism.tres`, `verdant_vault.tres`, `solar_astrolabe.tres`, `fractured_infinite.tres`.
  - 5 splashable troops in `data/troops/`: `prism_surveyor.tres` (Common, Water, Tank), `prism_binder.tres` (Rare, Fire, Attacker), `prism_mender.tres` (Rare, Nature, Healer), `prism_warden.tres` (Epic, Light, Controller), `prism_architect.tres` (Legendary, Dark, Attacker).
  - Featured banner `data/banners/prism_wardens.tres` (Standard pool + 5 Prism Wardens, fixed rate-up ×8, separate pity).
- **Art & battle visuals:**
  - 5 original Moonlit Arcana SVG portraits (`568 × 416`) in `assets/cards/portraits/prism_*.svg`.
  - `scenes/ui/palette.gd` (`DOMAIN` + `FAMILIES[&"prism_wardens"]`), `scenes/ui/game_icon.gd` (prism/ward sigil).
  - New `scenes/battle/domain_fx.gd` (arena sky/floor tint tween, geometric floor ward overlay, cast/clash cut-in banner, live Domain HUD chip stacking under Stage Omen, respecting Reduce Effects), wired into `scenes/battle/battle.gd`, `scenes/battle/arena_layout.gd`, and `scenes/battle/combat_log_panel.gd`.
- **Tests & docs:**
  - New `tests/battle/domain_test.gd` (6 tests covering deployment, expiry, clash/overwrite, non-family ally passives, conditions, Stage Omen stacking, `SkillText` & `BattleLog`).
  - Updated `tests/content/content_test.gd` (56 troops, 10 families, domain condition check), `Updates/README.md`, `data/README.md`, `assets/README.md`, `CREDITS.md`.
- **Balance pass (Lv 15, 10-family round-robin, 80 seeds × 2 sides, no gear):**
  - First draft: 66.7% (Binder) / 64.7% (Mender).
  - Second draft: 44.0% (Binder) / 44.0% (Mender).
  - Final: **55.6%** (Binder) / **57.2%** (Mender) — right between Verdant Pact (53.8%) and Iron Oath (58.3%), below Ash Choir (68.2%) and Gale Riders (66.7%).
