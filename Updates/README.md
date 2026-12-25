# Updates

This folder tracks the game's design and changes. It replaced `PLAN.md` on 2026-11-20.

- `000-original-plan.md` is the original plan and v1 spec (milestones M1–M9). It is frozen: read it, never edit it.
- Each later change gets its own file: `NNN-short-title.md`, numbered in order (`001`, `002`, ...).
- **Newer files override older ones.** To learn the current design, start with `000` and read forward.
- Tool paths in older entries reflect their checkout at the time. The current paths for simulation and tuning are in the tool guide. [Tool guide](../tools/README.md)

## Writing an update

Make the file when the work starts, and keep it current until the user approves it.

```markdown
# NNN: Title

- **Date:** YYYY-MM-DD
- **Status:** planned / in progress / done, awaiting user approval / approved (YYYY-MM-DD)
- **Asked by the user:** what the user asked for, in a sentence or two.

## Decisions
Every design decision, and who made it: the user, or me as a default for a small task.

## Changes
Files touched, tests added, and anything left undone.
```

Only one update is in progress at a time. Don't start the next one until the user approves the current one.

## Index

| # | Title | Status |
|---|---|---|
| 000 | [Original plan (M1–M9)](000-original-plan.md) | approved, frozen |
| 001 | [Summon History and visible duplicates](001-playtest-history-and-duplicates.md) | approved (2026-11-20) |
| 002 | [Card design](002-card-design.md) | approved (2026-11-20) |
| 003 | [Index](003-index.md) | approved (2026-11-25) |
| 004 | [Bot playtest](004-plan.md) | approved (2026-11-25) |
| 005 | [Battle attack effects](005-battle-attack-effects.md) | approved (2026-11-25) |
| 006 | [Balance tuning](006-balance-tuning.md) | approved (2026-11-25) |
| 007 | [Anime-style battle flair](007-anime-battle-flair.md) | approved (2026-11-26) |
| 008 | [New archetypes and troops](008-new-archetypes-and-troops.md) | approved (2026-11-26) |
| 009 | [Architecture deepening](009-architecture-deepening.md) | approved (2026-11-26) |
| 010 | [Ponytail cleanup (mini)](010-ponytail-cleanup.md) | approved (2026-11-26) |
| 011 | [Stage 10 difficulty and agent tooling](011-stage-10-difficulty.md) | approved (2026-11-26) |
| 012 | [Chapter 2 and Stage Omens](012-chapter-2-and-omens.md) | approved (2026-11-26) |
| 013 | [Chapter 3 and Elite affixes](013-chapter-3-and-elites.md) | approved (2026-11-27) |
| 014 | [Auto-improve run](014-auto-improve-2026-11-29.md) | approved (2026-11-29) |
| 015 | [Auto-improve run](015-auto-improve-2026-11-29.md) | approved (2026-11-29) |
| 016 | [Rendered frame-time stress test](016-frame-time-stress-test.md) | approved (2026-11-29) |
| 017 | [Official name "Vesper Spire"](017-game-name.md) | approved (2026-11-29) |
| 018 | [Fixed round order](018-fixed-round-order.md) | approved (2026-11-29) |
| 019 | [Playthrough polish, balance & UX](019-playthrough-improvements.md) | approved (2026-11-30) |
| 020 | [Auto-improve feature run](020-auto-improve-2026-11-30.md) | approved (2026-11-30) |
| 021 | [Auto-improve run](021-auto-improve-2026-11-29.md) | approved (2026-11-29) |
| 022 | [Auto-improve feature run](022-auto-improve-2026-11-30.md) | approved (2026-11-30) |
| 023 | [Auto-improve feature run](023-auto-improve-2026-12-01.md) | approved (2026-12-01) |
| 024 | [Code review with reproductions](024-code-review.md) | approved (2026-12-01) |
| 025 | [Auto-improve design run](025-auto-improve-2026-12-01.md) | approved (2026-12-01) |
| 026 | [Documentation audit](026-documentation-audit.md) | approved (2026-12-01) |
| 027 | [Repo cleanup and folder guides](027-repo-cleanup-and-folder-guides.md) | approved (2026-12-01) |
| 028 | [Keep loop prompts local](028-local-loop-prompts.md) | approved (2026-12-01) |
| 029 | [Auto-improve design run](029-auto-improve-design.md) | approved (2026-12-01) |
| 030 | [Auto-improve feature run (Spire)](030-auto-improve-spire.md) | approved |
| 031 | [Aspect ratio scaling](031-aspect-ratio-scaling.md) | approved (2026-12-01) |
| 032 | [Save recovery, mission rewards, troop upgrades and agent tooling](032-save-recovery.md) | approved (2026-12-01) |
| 033 | [Roster, gear and battle navigation](033-auto-improve-navigation.md) | approved (2026-12-02) |
| 034 | [GitHub project overview](034-github-project-overview.md) | approved (2026-12-06) |
| 035 | [Skill effects overhaul](035-auto-improve-skill-vfx.md) | approved (2026-12-02) |
| 036 | [Auto-improve feature run](036-auto-improve-feature-run.md) | approved (2026-12-06) |
| 037 | [Auto-improve design run (Spire, boons, missions)](037-auto-improve-design-spire.md) | approved (2026-12-06) |
| 038 | [Fixes from the deep code review](038-review-fixes.md) | approved (2026-12-06) |
| 039 | [Astral Conclave archetype and its featured banner](039-astral-conclave-and-featured-banner.md) | approved (2026-12-07) |
| 040 | [Auto-improve feature run](040-auto-improve-feature-run.md) | approved (2026-12-07) |
| 041 | [The moon gate battlefield and troop cards](041-moon-gate.md) | approved (2026-12-15) |
| 042 | [Agent tools and headless capabilities](042-agent-tools-and-headless.md) | approved (2026-12-15) |
| 043 | [Prism Wardens archetype and Battlefield Domains](043-prism-wardens-and-domains.md) | approved (2026-12-15) |
| 044 | [Faster verification and stage simulations](044-tool-speed.md) | approved (2026-12-16) |
| 045 | [Faster edit checks and repeated stage tuning](045-iteration.md) | approved (2026-12-16) |
| 046 | [Code structure cleanup](046-code-structure.md) | approved (2026-12-16) |
| 047 | [Prism Grand Architect tuning](047-prism-architect-tuning.md) | approved (2026-12-16) |
| 048 | [Player-perspective playthrough](048-player-playthrough.md) | approved (2026-12-16) |
| 049 | [Defeat-to-rematch flow and encounter art](049-defeat-to-rematch.md) | approved (2026-12-16) |
| 050 | [Root game launcher, faster startup and UI efficiency](050-play-launcher.md) | approved (2026-12-17) |
| 051 | [Headless interaction and isolated rendering](051-headless.md) | approved (2026-12-17) |
| 052 | [UI and UX polish across all screens](052-ui-ux-polish.md) | approved (2026-12-17) |
| 053 | [Faster Index screen](053-index-tab-performance.md) | approved (2026-12-17) |
| 054 | [Team builder](054-team-builder.md) | approved (2026-12-17) |
| 055 | [Troop card rarity gems](055-card-gems.md) | approved (2026-12-18) |
| 056 | [Archetype roster expansion](056-archetype-troops.md) | approved (2026-12-18) |
| 057 | [Summon crystal planning](057-summon-planning.md) | approved (2026-12-18) |
| 058 | [Inspect summon results](058-summon-results.md) | approved (2026-12-18) |
| 059 | [Auto-improve feature run](059-auto-improve-feature-run.md) | approved (2026-12-18) |
| 060 | [Collection and campaign improvements](060-searchable-gear-fitting.md) | approved (2026-12-18) |
| 061 | [Troop and comp balance pass](061-troop-comp-balance.md) | approved (2026-12-18) |
| 062 | [Deep game review](062-deep-review.md) | approved (2026-12-19) |
| 063 | [Moonlit Hub](063-moonlit-hub.md) | approved (2026-12-19) |
| 064 | [Chapter 4: The Starfall Reliquary](064-chapter-4.md) | approved (2026-12-19) |
| 065 | [Godot skills for every agent](065-shared-godot-skills.md) | approved (2026-12-22) |
| 066 | [Chapter solver](066-chapter-solver.md) | approved (2026-12-22) |
| 067 | [GitHub overview refresh and chapter scenery](067-github-overview-refresh.md) | approved (2026-12-22) |
| 068 | [Status effect visuals](068-status-effect-visuals.md) | approved (2026-12-22) |
| 069 | [DEF armor and battle menu](069-def-armor-battle-menu.md) | approved (2026-12-22) |
| 070 | [Split the battle screen](070-split-battle-screen.md) | approved (2026-12-22) |
| 071 | [Featured banner rates and guarantee](071-featured-banner-rates.md) | approved (2026-12-23) |
| 072 | [Auto-improve feature run](072-auto-improve-feature-run.md) | approved (2026-12-23) |
| 073 | [Anima archetype and beast summoning](073-anima-archetype.md) | approved (2026-12-23) |
| 074 | [Dusk UI redesign](074-dusk-ui.md) | approved (2026-12-23) |
| 075 | [Hub motion and smooth screen switches](075-hub-motion.md) | approved (2026-12-23) |
| 076 | [Team formation as the battle diamond](076-team-formation-diamond.md) | approved (2026-12-24) |
| 077 | [Repeat limits and a smaller Pale Saint](077-repeat-limits.md) | approved (2026-12-24) |
| 078 | [Sound and music](078-sound-and-music.md) | approved (2026-12-24) |
| 079 | [The gilded tower](079-gilded-tower.md) | approved (2026-12-24) |
| 080 | [Gilded rooms](080-gilded-rooms.md) | approved (2026-12-25) |
| 081 | [Album and clockwork](081-album-and-clockwork.md) | approved (2026-12-25) |
