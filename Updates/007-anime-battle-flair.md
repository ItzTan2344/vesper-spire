# 007: Anime-style battle flair

- **Date:** 2026-11-26
- **Status:** approved (2026-11-26)
- **Asked by the user:** Make unit attacks and skills—especially active abilities—have more flair (simple, clean, cool, Anime Card Clash style, not over-the-top VFX).

## Decisions
- **Creative direction** (user requested Anime Card Clash style; implementation details my defaults):
  - **Card choreography:** Basic attacks use a snappy windup tilt and clash lunge; active skills surge forward and lift with an elemental pulse; passives trigger a lighter gold pulse; hits apply directional knockback recoil and tilt (heavier on active skills and crits); dodges perform a quick phase sidestep; heals and buffs give a gentle upward shimmer.
  - **Active skill cut-in banner:** Active skills (Skill 1 and Skill 2, never basics or passives) slide a sleek slanted anime ribbon across the upper arena (`y = 112`, clear of the turn bar and all cards) with the caster's portrait slice, element icon, speed lines, and skill name. When `reduce_effects` is on, active skills fall back to the calm floating pill callout instead.
  - **Element-distinct VFX:** Basic attacks draw a tapered elemental crescent slash with cross-glint and sparks. Active offensive skills open a counter-rotating cast seal and unleash element-specific strikes and impact bursts (Fire meteor/flame crown, Water tidal spear/ripple crystals, Nature double-helix gale/leaf swirl, Light radiant beam/starburst, Dark void crescent/eclipse). Friendly wards add an arcing tether from caster to ally, a rising aura pillar, counter-rotating rune rings, and ascending sparkles.
  - **Impact weight:** Active skill hits add a light 2.5 px micro-shake (crits stay 6 px, deaths 4 px) and element-tinted hit sparks. All extra motion, shake, hit-stop, trails, and cut-in banners remain off when `reduce_effects` is enabled.
  - **Pacing:** Active skill cast duration increases slightly from 0.42 s to 0.54 s (0.24 s for basics, 0.28 s for passives) so the cut-in and elemental strike read clearly at 1x while staying snappy at 2x/3x.

## Changes
- New `scenes/battle/skill_banner.gd`: slanted anime-style cut-in ribbon for active skills (portrait slice, element icon, speed lines, skill title), sliding from the caster's side across the upper arena clear of all cards.
- `scenes/battle/attack_effect.gd`: upgraded basic slashes (tapered crescent ribbon, cross-glint, sparks), counter-rotating cast seal with inward windup streaks, five element-distinct active strikes and impact blooms (Fire comet/flame crown, Water frost trident/ripple shards, Nature double-helix gale/leaf swirl, Light radiant beam/starburst, Dark void crescent/eclipse), and upgraded support wards (ally tether, soft vertical aura pillar, counter-rotating rings, sparkles).
- `scenes/battle/troop_card.gd`: added `home_position` and clean motion choreography (`play_lunge`, `play_cast_surge`, `play_hit_recoil`, `play_dodge_step`, `play_support_glow`) plus element-tinted `flash(tint)` using `z_index` layering so cards always return cleanly to slot and respect `reduce_effects`.
- `scenes/battle/battle.gd`: added `FxOverlay` for skill cut-in banners (with calm pill fallback when `reduce_effects` is enabled), wired card choreography across attacks, active skills, passives, damage, heals, buffs, and dodges, plus element-tinted hit sparks and a subtle 2.5 px active-skill micro-shake.
- `tests/scenes/battle_screen_test.gd`: added tests for the active skill cut-in banner + `reduce_effects` fallback and hit-recoil return-to-home behavior.
- Visually inspected rendered frames across all 5 elements, support wards, and basic clash/recoil in Godot (GL Compatibility).
