# Acquisition micro-lab (84 campaigns)
Run `python prototypes/v6_playerlab/acquisition.py`. Seven modes, seeds 31 and 34,
3-player frontier and 4-player developed corridor, three offer-RNG salts,
fixed 22 turns. 12 campaigns and 12 unordered paired replays per mode.
Homogeneous policy-driven campaigns, not humans or competitive mixed matches.
All models retain physical combined projects, permanent research and the same
costs. In each campaign the general/capability RNG initializes with salt zero;
**only** the opportunity RNG and sampled initial ordinary contract portfolio
are reinitialized with the salt. Prior vertical replay seeded both streams.
Variants draw slots in a different order on the common offer RNG, so actual
individual draws are not aligned across architectures.

- J: three ordinary project terms + permanent knowledge.
- V: three temporary designs in a six-card mutable portfolio.
- Hybrid: one temporary design + two general terms; ordinary inherited carry.
- Hybrid_bound: research restricted to the current specialist offer.
- Hybrid_fresh: one contextual draw from all unlearned concepts; no specialist
  portfolio, drafting or retention.
- Hybrid_plan: six-card portfolio, one offered specialist retained automatically
  for up to three consecutive turns unless used or learned. Portfolio mutation
  cannot evict held project. No extra slot, cost bonus or permanent free access.
  This models automatic hold, NOT player choice to retain or release.
- Hybrid_role: same two-phase carry and mutable specialist portfolio as normal,
  but applies 2.5x offer draw weight for role's two favored sectors: industrial
  and maneuver (heavy/light), fortress (civil/light), expansion (agrarian/civil),
  commercial (naval/civil), siege (heavy/civil). No free knowledge or new stock.

| Mode | Standing | Readiness | Installs/player | R&D/player | Dead hand | Any specialist affordable | Recipe TV | Score swing |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| J | 31.71 | 2.52 | .31 | 1.83 | 2.2% | n/a | .459 | 5.75 |
| V | 32.71 | 2.53 | 3.67 | 1.67 | 7.5% | 92.5% | .287 | 3.81 |
| Hybrid | 31.47 | 2.52 | 1.62 | 1.88 | 2.5% | 81.3% | .456 | 5.49 |
| Hybrid_bound | 32.16 | 2.45 | 1.43 | .57 | 2.4% | 82.3% | .422 | 3.56 |
| Hybrid_fresh | 31.72 | 2.54 | 1.61 | 1.82 | 2.5% | 79.1% | .307 | 5.63 |
| Hybrid_plan | 32.87 | 2.49 | 1.39 | 1.71 | 2.4% | 83.2% | .290 | 5.43 |
| Hybrid_role | 31.78 | 2.50 | 1.77 | 1.74 | 2.6% | 83.1% | .320 | 4.90 |

Recipe TV is normalized composition divergence between actor 0's final output
at the same map/seed with different offer salt; if exactly one vector is zero,
TV=1, both zero=0. Score swing is absolute pair difference, not proof of
unfairness. Specialist affordability measures ANY live temporary card, so V's
three slots are not directly comparable with the hybrid's one. Numerical max
capacity/stock residuals about 4e-15/1e-13; idle 17.4–21.9% at 22 turns.

The hybrid consistently maintains a general hand while specializing more than
J. Bound R&D suppresses permanent learning (.57 versus 1.88) with negligible
hand benefit; keep directed R&D. Three-turn hold is worth manual-agent testing
given similar readiness/idle and strongest standing in this tiny sample, but
did not increase specialist installations. Fresh weighted draws performed
similarly without a persistent deck; the deck must justify itself via player
planning, not presumed numerical superiority. Role weighting slightly increased
specialist installations but no persuasive score improvement. These tiny
samples do not overturn prior mixed matches. Heuristics, opportunity weights,
or standings are not evidence of fun. Raw and summary CSVs preserve all results.
