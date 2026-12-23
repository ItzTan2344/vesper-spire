# 075: Hub motion and smooth screen switches

- **Date:** 2026-12-23
- **Status:** approved (2026-12-23)
- **Asked by the user:** Add some small animation to the main menu to make it a bit livelier. Then: check whether switching between screens stutters. The user approved the Hub motion on 2026-12-23.

## Decisions
- **What moves (user, picked from four ideas):** cards are dealt in when the Hub opens, cards bob gently and the ring turns, and decks with something ready hop and glint. Drifting embers were not picked.
- **Click areas stay still (default):** only the drawing moves, so cards can be clicked while they are dealt.
- **Dealt once per visit (default):** collecting idle rewards rebuilds the table but does not deal again.
- **Reduce effects (default):** turning this setting on keeps the whole Hub still.
- **Ring marks (default):** the ring has twelve small gold diamonds, because a plain circle does not show that it turns.
- **Long lists (default):** Troops, Index and Team build a card only when it comes near the visible part, spending about 5 ms a frame. Each place keeps its full size, so the list never moves. Cards already seen come back at once after a level-up.
- **Loading (default):** after the Hub opens, a worker thread loads every screen and portrait and keeps them in memory.
- **Duel odds (default):** the rivals show first and their win chances follow, one per frame.

## Changes
- `scenes/hub/hub.gd`: one clock drives all the motion.
- Tests: `tests/scenes/hub_test.gd` covers dealing, refreshing, ready and quiet decks, and Reduce effects.
- New `scenes/ui/lazy_cards.gd` (`LazyCards`), used by Troops, Index and Team. It replaces the Index's nine-cards-a-frame builder. `Screen.troop_tile` is split into `empty_tile` and `fill_tile`.
- `GameState.warm_up` loads the screens. `TroopData.request_art` is gone, because nothing uses it any more.
- Tests: Index and Troops tests cover building on scroll, and keeping cards and the scroll place after a refresh.
- Fixed an older bug: the Troops list jumped back to the top after every level-up or other refresh.

### Longest frame when opening a screen

Median of old and new code run in turns, rendered at 1280x720 with every troop owned. "First" is the first visit after launch (2 runs, 3 s after the Hub opened), "Again" is a later visit (8 runs).

| Screen | First, before | First, after | Again, before | Again, after |
|---|---|---|---|---|
| Index | 658 ms | 93 ms | 43 ms | 29 ms |
| Team | 726 ms | 81 ms | 109 ms | 54 ms |
| Troops | 418 ms | 55 ms | 239 ms | 37 ms |
| Stages | 243 ms | 72 ms | 76 ms | 43 ms |
| Summon | 163 ms | 72 ms | 38 ms | 47 ms |
| The Spire | 151 ms | 46 ms | 31 ms | 35 ms |
| Rival Duels | 245 ms | 27 ms | 68 ms | 19 ms |
| Missions | 92 ms | 24 ms | 14 ms | 13 ms |

- Summon and The Spire are within noise on later visits; nothing in them changed.
- A screen opened within about 2 s of launch can still freeze as before, because its files are not loaded yet.
- `tools/capture.gd` waits longer before each picture, and not from the first slow frame, so lists are filled and the Hub is dealt.
