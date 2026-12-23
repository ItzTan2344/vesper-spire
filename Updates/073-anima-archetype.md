# 073: Anima archetype and beast summoning

- **Date:** 2026-12-23
- **Status:** approved (2026-12-23)
- **Asked by the user:** Add a new archetype, "Anima", themed on beast summoning. The main troops ("Anima Tamer", "Anima Master", ...) summon smaller "Anima Beast X" animals that fight beside them with some punch and a small ability, without outshining the masters.

## Decisions

| Decision | Choice | Why | Revisit when |
|---|---|---|---|
| Release size (user) | 5 masters (1 Common, 2 Rare, 1 Epic, 1 Legendary), one per element, on their own featured banner | Same shape as Prism Wardens (043) | the family needs more team options |
| Summoning (user) | The summon is Skill 1, cast on the master's first turn. Skill 2 and the basic attack fill the turns after it | Uses the existing skill order | |
| Two beasts (user) | Each master can call 1 of 2 beasts. The first is a 50/50 roll, then each later summon switches to the other one (A, B, A, B) | A bit of randomness | |
| Recast (user) | One beast per master. The summon is held while it lives, and is cast again once it has died and the cooldown is up | Keeps the field readable | |
| Beast turns (user) | Own turn by SPD, starting the round after it is summoned | Animals feel different; stun and slow matter | |
| Being hit (user) | A beast shares its master's row. Single-target attacks on the row pick either at random; area attacks hit both | Fits the targeting rules | masters are too safe or too exposed |
| Master dies (user) | Its beast leaves too | Clear counterplay; a beast can't drag out a fight | |
| Beast power (user) | About 40% of the master's final stats, shifted by animal | Noticeable, but still the sidekick | sims disagree |
| Beast kit (user) | One attack plus a small extra effect, no cooldown skill | Masters stay the stars | |
| Ally rules (user) | Beasts receive heals, buffs and Territories. Their deaths fire no ally-death or on-kill passives, and they don't count towards family bonuses | Nine troops have ally-death passives that resummoning could farm | |
| Team fit (user) | One master works alone; the 2 and 4 Anima bonuses improve masters and beasts | Splashable, with a reason to run the family | |
| Master kit (user) | Only the passive is tied to the beast; Skill 2 always works normally | Losing a beast shouldn't cripple the master | |
| Enemies (user) | Rival Duels and Draft Gauntlet only; no campaign stage changes | Keeps the tuned stages as they are | a later chapter wants them |
| Look (user) | A small troop card, about half size, beside the master, with its own portrait and HP bar | Matches the card style | |

### Roster (user)

| Master | Rarity | Element | Role | Beast 1 | Beast 2 |
|---|---|---|---|---|---|
| Anima Tamer | Common | Nature | Tank | Bear: attacks can lower ATK | Tortoise: very tough, weak hits, gives the weakest ally DEF Up |
| Anima Caller | Rare | Water | Attacker | Shark: attacks can lower DEF | Eel: faster, small chance to Stun |
| Anima Handler | Rare | Fire | Controller | Boar: attacks can Burn | Scorpion: attacks can lower SPD |
| Anima Keeper | Epic | Light | Healer | Hawk: heals the weakest ally a little | Hare: gives the weakest ally SPD Up |
| Anima Master | Legendary | Dark | Attacker | Wolf: hits 2 random enemies | Tiger: one heavy hit on the lowest-HP enemy |

Beasts are named "Anima Beast Bear" and so on.

### Defaults (me, open to change)
- The summon cooldown runs from the cast, so a beast that dies late can be replaced on the master's next turn.
- Beast stats come from the master's battle-start stats (level, stars, gear, family bonuses, omens and boons), not temporary buffs. Those bonuses aren't added to the beast a second time.
- A beast has its master's element.
- Beasts can't be pulled, owned or put in a team slot. The Index shows both on their master's page.
- Beasts don't count as troops for victory stars, survivor counts or team power.
- The banner copies Prism Wardens: Standard pool plus the 5 masters, 50% featured share and the featured guarantee (071).
- Balance target: 50-60% in the Lv 15 family round-robin from 043. Family bonus values, cooldowns and beast shares are set by those sims.

## Changes
**Built.** All 5 masters, 10 beasts, the banner, battle cards, the Index section and 15 portraits (GPT-6.3-Astra).

Decisions made while building (me, open to change):
- The Spire and Colossus Trial also draw enemies from the whole roster, so they skip summoners. That keeps Anima enemies in Duels and Drafts only.
- Summon cooldown is 4. Skill 1 upgrades raise the beast's stats.
- Masters' own stats had to be near normal: a fight lasts 5-13 rounds, so the turn spent summoning is expensive. The first draft won 2.7% of family fights.
- The Tamer has the most HP in the family, so auto-arranged teams put the tank in Front.
- Beast cards overlap the outer edge of their master's card, in the same spot for every slot. The enemy team mirrors yours (user). The first layout put some below and some beside, which the user found uncomfortable and which made owners unclear. On enemy summoners the status badges move to the left of the card, so the beast doesn't hide them.
- The master gets the credit for its beast's damage, healing and knockouts in the battle report.

Balance (`tools/matchup_sim.py`, Lv 20):
- `comps --seeds 2`: Anima 55.2% overall. Lopsided pairs: 0% against Crown Academy, 19% against Prism Wardens, 100% against Iron Oath.
- `mixed --seeds 12`: Tamer 59.1%, Caller 56.4%, Handler 53.6%, Keeper 49.4%, Master 50.4%.
- No limit on Anima troops per team is needed so far.
- `solo` (1v1) favours every master, because a beast makes it 2v1. The game has no 1v1 mode, so it wasn't used for tuning.
