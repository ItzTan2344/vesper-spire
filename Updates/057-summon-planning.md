# 057: Summon crystal planning

- **Date:** 2026-12-18
- **Status:** done, awaiting user approval
- **Asked by the user:** Run Loop V3 separately from the agent handling 056.

## Decisions
I chose a small Summon screen change. Show the gap to each price and to the selected banner's guarantee using the current balance. Keep costs, rates and saves unchanged.

## Changes
Summon screen, scene regression tests and improvement log.
The first layout pushed the rightmost featured card outside the viewport. The final version puts the estimate beside the progress bar. The price chips retain full prices. The banner test covers the one-crystal boundary and changing banners.
