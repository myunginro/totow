# Applied expertise and estate commitments — experiment 1

Reproduce from repository root:
```sh
python prototypes/v6_development/experiments.py
python prototypes/v6_development/experiments.py sweep
python -m unittest discover -s prototypes/v6_development
```

1200 synthetic configurations: 512 controlled pivot comparisons, 448 focused oil-abundance sweeps, 240 coupled campaigns (24 per variant, 8 matched seeds on each of 3/4/6-nation continental/corridor/island maps, 24 checkpoints). Raw and summary CSVs are included. No production changes; the shared diagnostic engine has opt-in recipe profiles and commerce-standing switch with legacy defaults unchanged.

## Research and scarcity

Same opening plant (standard), same geography and paired policy. At checkpoint 1, build a heavy plant, research precision, acquire license, or wait. All options can build a second project at checkpoint 5; only learned methods can be built. Build and research have equal opening procurement costs; licensing has a larger cash component but less capacity cost and takes one fewer checkpoint. Fixture establishes a supplier and prior trade for licensing. No military demands, no other construction, no alternate oil source. Oil geography is concentrated in one capital. Measured cumulative **actual powered output**, not nominal installed capacity.

18 checkpoints, no shock, four seeds per sweep cell:

| Oil deposit | Build | Research | License | Wait |
|---:|---:|---:|---:|---:|
| .15 | 5.06 | 9.79 | 9.79 | 4.39 |
| .25 | 8.44 | 13.85 | 13.85 | 7.32 |
| .40 | 13.51 | 16.24 | 16.24 | 11.72 |
| .60 | 19.81 | 19.41 | 19.41 | 16.24 |
| .85 | 27.14 | 23.38 | 23.38 | 20.21 |
| 1.40 | 37.88 | 30.00 | 30.00 | 28.94 |
| 5.00 | 46.00 | 30.00 | 30.00 | 30.00 |

At .60, four-checkpoint oil disruption reverses the narrow production advantage: build 16.21, research 17.00. Without shock at 30 checkpoints, the same geography also tips toward research (34.21 vs 35.65). At 18 checkpoints with heavy as the starting recipe, .85 oil: build 37.80, research 30.00, wait 30.00; learning from actual heavy production unlocks the same precision option organically. Technology is a useful substitute for some, not all, physical resource access. Existing expertise can make R&D redundant. Licensing does not improve output vs domestic research in this fixture because both mature before the fixed next build window; do not conclude the shorter assimilation time has no value.

## Coupled campaign results

All values means over paired scenarios, not player win rates. Output is per-nation per-checkpoint; advanced is cumulative advanced production summed across all nations.

| Knowledge | Standing | Output | Advanced | Learned by practice / research / license per campaign |
|---|---:|---:|---:|---|
| Basic only | 26.62 | 3.290 | 0.0 | 0 / 0 / 0 |
| Free advanced | 26.19 | 3.508 | 146.25 | n/a |
| Practice | 26.28 | 3.317 | 20.17 | 4.75 / 0 / 0 |
| Research | 26.45 | 3.268 | 9.61 | 0 / 5.71 / 0 |
| Hybrid | 25.88 | 3.272 | 20.51 | 4.38 / 2.04 / 0 |
| Diffusion (hybrid + license) | 26.06 | 3.278 | 19.39 | 4.08 / .79 / 2.13 |

Advanced recipes are used much more when immediately available. Gated knowledge is not obviously a power advantage on campaign averages; the heuristic pays for opportunities it may never exploit before the game ends. Diffusion changes how knowledge is obtained, not average throughput much. Recommend keeping hybrid/diffusion as a **candidate**, not locking current unlock thresholds or method costs. Full tech implementation should require actual appropriation of technology through development, not a flat technological strength level.

## Estate results (same hybrid technology)

| Support | Standing | Output | Arrivals | Executed support | Closing cash/nation |
|---|---:|---:|---:|---:|---:|
| None | 25.88 | 3.272 | 13.29 | 0 | 14.83 |
| General cash | 26.10 | 3.385 | 12.21 | 146.17 | 13.30 |
| Conditional cash | 25.48 | 3.227 | 13.29 | 68.54 | 9.48 |
| General service | 26.39 | 3.382 | 11.71 | 35.50 | 14.38 |
| Conditional service | 25.70 | 3.220 | 14.92 | 20.75 | 14.54 |

Cash variant reallocates 22% of actual government tax income into estate accounts, not additional cash. Conditional policy ends with 33.92 stranded across the average campaign, compared with 10.32 with general cash. This is more a tax liquidity penalty than interesting politics. General cash is effectively a near-universal discount, not a compelling distinct political system.

Conditional service executes ~21 concrete accelerations, increases delivered recruitment arrivals versus no estate support (14.92 vs 13.29), with slightly lower production/standing and similar cash. General service yields somewhat higher average economic output but fewer arrivals. No declaration of superiority: the service model is interesting because it shifts timing and priorities without trapping treasury or barring ordinary orders. It still requires testing real agenda conflict, opportunity cost and alternative uses of scarce skills. Existing population, material, cost and freight rules still apply.

## Limits and recommendations

- Heuristic agents are not evidence of fun, agency, balance or actual victory probabilities. The 24-checkpoint campaigns retain the inherited fixed horizon and national standing formula minus commerce milestone, not the final multi-trigger crisis finish.
- Scarcity sweep exaggerates isolation to identify a crossover; routes, military oil needs, player adaptation, plant retrofits and other inputs require joint tests. The recipe coefficients are experimental.
- Practice uses national accumulated operational output; it is not yet localized know-how. No tech tree, cards, player UI or culture score constructed.
- Licensing seller consent is an automated nonhostile prior-trade eligibility condition; controlled fixture sets that history and knowledge directly. It does not yet model seller policy, espionage, monopoly or transfer limitations.
- Estate conditionality is a static local interest proxy plus a will threshold on services, not a simulated balance of aristocrats, industrialists, clergy and other constituencies. Paid support is capped per offered project; the service variant supplies one preparation checkpoint, no new forces or income. Cash model conserves estate accounts. Services are not a substitute for the player's command.
- The prototype fixes duplicate same-site factory purchases in its planner at resolution (refunding dropped actions); the legacy activation-each planner still permits proposing these and this fix is shared by all comparisons here.
- No claim that more battles means better gameplay. New systems must be assessed with trade, supply, territory, diplomacy, military logistics and standing together.
