# V6 estate agendas and commitments — integrated diagnostics

## Reproduction and scale

Run from repository root (standard-library Python):

    python prototypes/v6_agendas/experiments.py
    python prototypes/v6_agendas/experiments.py sensitivity
    python prototypes/v6_agendas/experiments.py exploit
    python prototypes/v6_agendas/conflict.py
    python prototypes/v6_agendas/conflict.py stress
    python prototypes/v6_agendas/conflict.py sustained
    python prototypes/v6_agendas/conflict.py foresight
    python -m unittest discover -s prototypes/v6_agendas

1,720 runs in final reported batches (some matched controls intentionally overlap): 540 main (18 variants × 10 seeds × 3/4/6 nations, 24 checkpoints), 240 sensitivity, 108 opportunism, 256 conflict fixture, 288 territorial/material stress, 96 trade duration, 192 AI decision foresight. Intermediate revisions/duplicate reruns not counted. Raw and aggregated CSVs record configurations. No human playtesting; means are diagnostic, not win probabilities or final balance.

## Main integrated comparisons

Means across 30 matched campaigns per variant. Output and trade are per nation per checkpoint; promises and services are per campaign summed over nations. Standing is inherited material standing with legacy commerce milestone disabled. Recruitment arrivals are actual delivered jobs.

| Variant | Standing | Output | Trade | Battles | Captures | Delivered recruits | Accepted | Completed | Services |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| None | 26.00 | 3.276 | .473 | 13.63 | 3.10 | 12.60 | 0 | 0 | 0 |
| Static prior service | 25.34 | 3.201 | .380 | 14.10 | 3.23 | 15.83 | 0 | 0 | 21.03 |
| Passive outcome tracking | 25.50 | 3.230 | .478 | 13.70 | 3.53 | 13.23 | 0 | 20.77* | 8.90 |
| Directional only | 26.39 | 3.417 | .441 | 15.33 | 3.73 | 13.07 | 12.63 | 10.23 | 0 |
| Earned / one | 26.84 | 3.452 | .461 | 15.53 | 3.67 | 12.77 | 12.60 | 10.37 | 4.23 |
| Earned / two | 25.99 | 3.398 | .408 | 13.77 | 3.30 | 13.30 | 23.30 | 17.87 | 7.13 |
| Earned / four | 27.26 | 3.501 | .369 | 13.93 | 3.30 | 11.77 | 27.10 | 18.73 | 7.97 |
| Upfront / one | 26.44 | 3.434 | .490 | 15.27 | 4.10 | 12.43 | 12.43 | 9.73 | 7.73 |
| Upfront / two | 26.93 | 3.449 | .444 | 13.73 | 3.40 | 12.00 | 23.80 | 18.73 | 11.67 |
| Coordination / one | 26.22 | 3.448 | .482 | 14.27 | 3.70 | 13.27 | 12.70 | 10.00 | 10.87 |
| Coordination / two | 26.04 | 3.423 | .467 | 14.23 | 3.53 | 12.67 | 23.63 | 17.97 | 16.87 |
| Entire region | 26.79 | 3.449 | .472 | 14.53 | 4.07 | 12.67 | 12.33 | 9.23 | 7.67 |
| Event trigger/time | 27.04 | 3.431 | .431 | 14.07 | 3.23 | 12.53 | 16.97 | 12.60 | 9.33 |
| Event trigger/coordination | 26.56 | 3.471 | .450 | 13.30 | 3.63 | 12.50 | 17.10 | 13.43 | 15.50 |
| Sustained trade/time | 26.19 | 3.421 | .461 | 15.57 | 3.77 | 13.00 | 12.47 | 9.67 | 7.93 |
| Sustained trade/coordination | 26.36 | 3.438 | .502 | 13.93 | 3.50 | 13.33 | 12.73 | 9.37 | 10.83 |
| Persistent interest | 26.92 | 3.457 | .407 | 13.57 | 3.43 | 9.70 | 16.43 | 12.13 | 14.33 |
| Persistent interest + AI forecast | 27.07 | 3.491 | .435 | 12.77 | 3.13 | 9.70 | 16.23 | 12.43 | 14.00 |

*Passive outcomes are tracked without a player promise.

- Upfront time support is executed 7.73 vs 4.23 for earned support with one commitment. Narrow services frequently go unused. Coordination version is executed 10.87 of 12.70 accepted commitments, saving a mean 4.58 abstract capacity per multi-nation campaign. It offers ONE specifically identified order at a time. It does not reduce cash or create material goods.
- Two or four simultaneous promises generate far more political activity with no consistent material advantage. Earned-four scores slightly higher but trade falls from .461 to .369 and mean will .817 to .792. More commitments do not equate to interesting conflict. Recommend initially one major active bargain.
- Directional-only already changes outcomes. It is a confound: improved outcomes cannot all be attributed to material services. Many reviews involve different preferred actions (about 12 of 13 multi-offer reviews), but explicit opposing target preferences are rare (<1 review per whole campaign). Most initial objectives are compatible with ordinary peaceful growth. Need better conflict generation, not indiscriminately stronger modifiers.
- Event-driven reviews produced MORE promises (~17 vs ~12) despite suppression of repeated signatures and a four-round quiet period. They can be contextual but require a UX/availability constraint. Do not assume event-driven means low cognitive load.

## Timing, asymmetry and opportunism

240 configurations compare four/eight checkpoint windows, low/high agenda bias, equal/industrial/landed priorities, zero/.08 temporary breach-will penalty, two service modes. Eight-checkpoint window yields ~8 accepted promises per campaign vs ~20 for four-checkpoint, with ~94% vs ~73% completed for coordination. Window also controls review cadence, so these are not isolated deadline effects. Landed profile yields far more land promises (coordination 7.80 vs 1.10 equal), fewer industrial (1.78 vs 4.95), lower average output (3.30 vs 3.77), more battles (10.15 vs 7.80) and modestly more captures (2.50 vs 1.80) on these corridor maps. This is an effect of agenda prioritization, not a hard faction bonus or balanced national asymmetry.

In 108 opportunism comparisons, setting AI agenda influence to zero causes agents to accept useful commitments but not actively pursue the goal. They often complete anyway: coordination/one, four-checkpoint breach cooldown, zero bias completes 10.50 of 11.83 promises and uses 10.17 services, versus 9.83 of 12 with normal bias (10.50 services). Thus many promises reward actions the government would take anyway. No clear average standing advantage for the zero-bias heuristic (27.26 vs 28.95 in this matched cell), but this is not a proof against intentional exploit. A four vs twelve checkpoint cooldown has identical metrics in these short tests. Strengthening cooldown or a general will penalty is not a convincing solution. Prefer commitments tied to actual conflicting opportunities, and persistent future cooperation as a stake.

## Contested border: landed objective vs oil trade

The controlled 14-checkpoint fixture puts the desired region across a frontier with the very nation supplying the buyer's industry with oil. A defensive host does not initiate offensives, buyer can attack the named target, other development orders remain. Actual market, combat, supply and integration determine results. Land-only, trade-only, both, and no promise are compared with 2 levels each of influence, oil abundance and host strength.

Initial conflict 256 runs: at strong agenda influence (1.4), landed objectives failed to mature within the 8-checkpoint window in all 32 land-only and all 32 dual cases; trade objectives completed in 91% of trade-only/dual cases. Yet buyers subsequently frequently attempted attack. The two-checkpoint trade objective is a poor representation of a continuing relationship. A completed promise stopped influencing the decision immediately even though the relationship still mattered.

288 stress runs add pre-existing domestic oil deposits + stockpiles, different defending strengths, 6/10-checkpoint windows, physical foothold control objective vs full integration step. With both agendas and physical control goal, adding domestic oil/stockpile: land active by campaign end 16.7% -> 29.2%, actual output 27.73 -> 50.48, battles 2.38 -> 4.88; land objective fulfilled .042 -> .25. With both agendas and full integration step, same stockpiles: success .042 -> .167. Material conditions are central; do not set territorial goals as if every player can capture and integrate on a simple clock.

96 trade-duration runs show a stronger logical distinction: the two-checkpoint objective completed in all rich-supplier trade-only/dual comparisons; with the sustained commitment, the buyer initiated hostility before deadline in all corresponding cases under the original aggressive heuristic. The new model identifies actual betrayal, not mere missed deliveries. No ordinary commands removed. The old heuristic undervalues relationship loss.

### 192 decision-forecast sensitivity runs

The decision heuristic is deliberately separated from the rules. It anticipates the opportunity cost of initiating hostility based on observed delivered oil, reserves, trade volume and an active commercial promise; no rule or actual cost is changed. Scale 0/1/2/4; 12 matched cases per displayed cell across host strength and seeds. Selected dual-commitment results:

| Resilience | Forecast scale | Initiated hostile breach | Battles | Final active captured target | Actual cumulative industrial output |
|---|---:|---:|---:|---:|---:|
| Import dependent | 0 | 100% | 2.33 | 16.7% | 26.98 |
| Import dependent | 2 | 91.7% | 2.08 | 33.3% | 32.03 |
| Import dependent | 4 | 58.3% | 1.50 | 8.3% | 30.47 |
| Domestic field + reserve | 0 | 100% | 4.83 | 25.0% | 47.93 |
| Domestic field + reserve | 2 | 100% | 4.42 | 41.7% | 50.87 |
| Domestic field + reserve | 4 | 75.0% | 4.25 | 25.0% | 48.94 |

The strong heuristic sometimes chooses not to break the bargain, more often in the import-dependent dual case. A reserve makes long land campaigns more feasible. Results are nonlinear, small samples, and scale 4 is NOT a final mechanic or balancing constant. Trade-only with reserves did not show the same breach-rate ordering; do not generalize the dual-case relation. More foresight also changed aggregate main campaign behavior (persistent vs persistent_forecast: .57 -> .13 breaches, 13.57 -> 12.77 battles, standing 26.92 -> 27.07). This indicates the AI itself needs a counterfactual evaluation of future relationship costs, not that a player should be compelled to avoid war.

## Limitations / decisions

- No human playtesting, no deck changes, no final crisis trigger/finish; inherited 24-checkpoint main and 14-checkpoint fixture horizons. Standing is not win probability.
- Profile is a relative political preference weight. Real estate influence, local institutional composition, number of estates, and explicit popular allegiance are not modeled. The capital is a permissive basic service hub; academy networks are existing optional services. Service is unavailable at damaged/contested/lost hub; this is not yet a tracked workforce or independent estate resource.
- Goals and budgets verified on applied checkpoints; fixture supplies controlled prior political promises and stockpiles rather than modeling how they formed. The industrial target uses national delivered output instead of provenance-specific supply, and visible geography plus existing options for preferences.
- Upfront service can finish before the breach and is never clawed back. Current breach effect is a short national-will effect and estate-specific cooldown. That is too modest to establish a real long-term relationship cost; test continuing material cooperation separately.
- In sustained pledge, actual initiation of hostile action is inferred from first matching battle/raid/blockade/sanction event and recent prior hostility. A simultaneous exchange can be ambiguous; final diplomatic state needs explicit declarations/aggressor handling. External delivery lapse doesn't count as betrayal. Trade promised for six checkpoints is diagnostic: actual agreements should be specific and not impose a mandatory timed quest on all commerce.
- The controlled fixture has a deliberately aggressive buyer with other development options and host defender; not a representative distribution of strategy. Aggression readiness/order utility is a known limitation of existing agents.
- AI agenda preference and forecast values are policy parameters, not mechanics affecting human command availability. Paired campaign changes are not proof of improved fun, nor evidence that more war per se is desirable.
- Coordination is a bounded saving to abstract administrative planning/procurement capacity for a paid order; do not interpret it as free material. If capacity in production becomes more strictly physical, this must instead use a specific preparation-time or institutional channel.
