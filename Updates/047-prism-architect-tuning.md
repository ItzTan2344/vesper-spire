# 047: Prism Grand Architect tuning

- **Date:** 2026-12-16
- **Status:** approved (2026-12-16)
- **Asked by the user:** Bring the Prism Grand Architect's lead in splashed teams down to the other Legendaries. The values were tuned in an earlier session. On approving Update 046 the user asked to review and commit them.

## Decisions

- The user approved committing these values as they are.

## Changes

- `data/domains/fractured_infinite.tres`: the Fractured Infinite domain lasts 2 rounds instead of 3. Its ally ATK bonus drops from 15% to 10%. The 18% second ally bonus and the enemy penalty are unchanged.
- `data/troops/prism_architect.tres`:
  - The Territory Sovereign passive multiplier drops from 0.45 to 0.30.
  - The Shattered Horizon domain bonus multiplier drops from 1.2 to 1.1.
  - The Reality Fold ally-domain bonus multiplier drops from 1.25 to 1.1.
- The earlier session's note gave a gentler set of values and an expected splash lead of about +1 over Vael. It came from a scratch `splash_sim.gd` that is no longer in the project, so that number was not reproduced. The committed values are the ones in the files.
- `python tools/verify.py` passed with these values: 415 cases, including stage-balance and pacing, plus content, smoke, lint and format.
