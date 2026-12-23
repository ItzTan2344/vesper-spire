# 071: Featured banner rates and guarantee

- **Date:** 2026-12-23
- **Status:** approved (2026-12-23)
- **Asked by the user:** mass simulate every banner and report problems, then build the three fixes: the focus picker, the featured rates and a featured guarantee.

## Decisions
- **Focus picker (user):** the Standard Banner only offers families that are in its pool. Astral Conclave and Prism Wardens were listed as "×2 rate" but never dropped. A save that already has one of them as its focus is treated as no rate-up.
- **Featured share (user):** Astral and Prism use a fixed 50% featured share in place of the ×8 weight from Update 039. The old weight had drifted as troops were added (67% of Legendaries on Astral, 40% of Epics on both). A fixed share doesn't move when the pool grows.
- **The share covers every rarity (me, default):** the request named Legendaries and Epics. Commons and Rares needed a rule too once the weight was gone, so they are also 50%. Before: Astral 53% / 46%, Prism 36% / 46% (Common / Rare).
- **Featured guarantee (user):** on a featured banner, a Legendary that isn't featured makes that banner's next Legendary featured. With pity at 50, a featured Legendary takes at most 100 pulls. On Astral this means either of its two Legendaries, not a chosen one.
- **Guarantee details (me, default):** each banner keeps its own guarantee, any Legendary counts (lucky or from pity), and it never expires. Older saves start without one.
- **Standard keeps its ×2 focus and has no guarantee (user).**
- **Standard banner art (me, default):** it had the same bug as the picker, so its sigils and archetype count now only include families in the pool.
- **Left out:** an Epic guarantee on ×10, better payouts for spare Legendaries, and pity for the Standard focus. The first two should be decided together with Crystal income.

## Changes
- **Content:** `BannerData.featured_share`, set to 0.5 in `astral_conclave.tres` and `prism_wardens.tres`.
- **Logic:** `scripts/meta/summon.gd` works out the featured weight from the share, applies the guarantee, and ignores a focus outside the pool. `next_pull_rates` takes the guarantee into account.
- **Save:** `PlayerSave.featured_due`, banner id -> bool. Missing in older saves.
- **Summon screen:** the picker, banner art, rate-up labels, a line stating the guarantee, and Rate Details.
- **Tools:** `validate_run.gd` rejects a featured banner whose share isn't between 0 and 1.
- **Tests:** share per rarity, the guarantee, its odds, separate banners, focus outside the pool, save round trip and bad values, and the screen text.

## Simulation
4.5 million pulls through `Summon.pull` (750,000 for each banner at ×1 and ×10), using a scratch script that wasn't committed. No pull went past pity, the guarantee never failed, and drop rates matched Rate Details.

| | Astral before | Astral after | Prism before | Prism after |
|---|---|---|---|---|
| Featured share of Legendaries, guarantee included | 67% | 66% | 50% | 67% |
| Featured share of Epics | 40% | 50% | 40% | 50% |
| Pulls to the first featured Legendary, unluckiest 1% | not recorded | 100 | 294+ | 100 |
| Pulls to one specific featured Legendary, median | 91–99 | 100 | 50 | 50 |

A Legendary still arrives about once every 40 pulls on every banner.
