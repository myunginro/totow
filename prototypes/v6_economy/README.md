# V6 economics laboratory — experiment 01

A standalone Python 3.10+ standard-library simulation. This is an incentive experiment, not a game ruleset, combat AI, or proposed balance values. It deliberately does not import or change the Godot prototype.

## Run

From this directory:

    python -m unittest -v
    python sim.py --seeds 100 --map normal
    python sim.py --seeds 100 --map labor --csv results_labor.csv
    python sim.py --model B --trace attrition

Each batch compares three economic variants, seven scripted scenarios, and paired domestic-peace counterfactuals across 100 seeds. Running both maps produces 4,200 scenario runs plus 600 baseline reference runs. Seeds vary population growth, not battle outcomes; repeated runs are sensitivity checks, not independent human matches.

## Experimental design

- **A:** Infrastructure drives production; population gates construction but does not staff factories.
- **B:** Same rules except local population automatically staffs factories, at two population per factory.
- **C:** Same as B except mobilization reduces available civilian labor. One standing army has a small workforce cost.
- The normal map has four nations and eight territories; the labor map only changes the starting population of three industrial territories. Oil, ore, and food are sustained supply; production is a per-round flow; gold and a capped oil reserve accumulate. Each factory requires ore and half a unit of oil. These values are arbitrary.
- Production funds recruitment/preparation, rebuilding, and factory projects. New factories take two rounds to mature; captured land has an integration delay. A three-state condition controls output. Trade transfers oil and ore in both directions, with recurring treasury payment.
- Standing includes a modest territory/operational industry component and larger capability bonuses. First unlocking each capability adds a permanent milestone. Active capabilities recompute every round. All values and conditions are provisional.
- Scripted outcomes: domestic peace, continued reciprocal trade, trade interruption in round 7, quick conquest in round 3, attritional conquest in round 6, failed offensive, and defensive preparation without an attack. The Continental nation is the decision-maker; Maritime owns the relevant oil field. Agrarian and Frontier continue developing as neutral benchmarks. The prototype does not model tactical combat, defender decision-making, war probabilities, settlement, actual path connectivity, the deck, or negotiated alliances.

## Initial results (100 seeds each, 12 rounds)

Continental cumulative productive capacity, before allocation:

| Scenario | Normal A | Normal B | Normal C | Labor A | Labor B | Labor C |
|---|---:|---:|---:|---:|---:|---:|
| Domestic peace | 150.0 | 150.0 | 150.0 | 150.0 | 150.0 | 150.0 |
| Trade | 190.2 | 189.8 | 189.2 | 190.2 | 173.5 | 169.2 |
| Trade interruption | 189.0 | 188.6 | 188.0 | 189.0 | 173.6 | 169.5 |
| Quick conquest | 218.0 | 218.0 | 218.0 | 218.0 | 195.4 | 189.8 |
| Attritional conquest | 178.5 | 178.5 | 178.5 | 178.5 | 173.3 | 153.8 |
| Failed offensive | 132.0 | 132.0 | 132.0 | 132.0 | 132.0 | 132.0 |
| Defensive preparation | 102.0 | 101.6 | 99.8 | 102.0 | 99.0 | 93.9 |

Findings:
- A and B are almost equivalent on the normal map, as desired: labor largely fades into the background. In the labor-constrained map, B reduces cumulative trade-supported production by about 9% relative to A. C further increases wartime costs.
- On the normal B map, the quick and attritional successful wars end at the same 16 VP, but have very different midgame standing (16 vs 6.5 VP at round 6), cumulative capacity (218 vs 178.5), and military/reconstruction allocations (12/0 vs 24/6). The game-end mechanism would need to care about timing.
- Normal-model B trade increases Continental cumulative capacity from 150 to 189.8 and Maritime from 84 to 115.8. This is mutually productive, not an intentionally inferior alternative to conquest.
- Normal B trade interruption reduces final Continental standing from 15.2 to 8, while lasting milestones are retained. The labor map sometimes buffers an interruption using reserves left over from understaffed industry; this is contingent on the reserve rule and should be tested further.
- The current peace baseline has an overly high idle production share (135 of 150 in normal B), because only a few factory projects are available. This weakens the opportunity cost of diverting production toward defense and war. It is a significant experimental limitation, not proof that the scoring incentives work. Surplus production needs meaningful alternative investments: regional infrastructure, resource extraction, institutional progression, reserves, etc.
- Outcomes are scripted; the simulation cannot yet tell whether wars will be initiated or won by rational players or whether aggression, defense, and greed balance. Neutral growth is modest and fixed by the development policy. No final victory threshold is implemented. Many rounds have identical final standing despite very different paths.

## Next experiment

Keep the automatic staff constraint as a candidate, not a final decision. Add more productive sinks and local development options, varied map geography and competing resource claims, multiple time horizons, and stochastic or player-chosen offensive/defensive outcomes. Compare expected standing relative to both trade and neutral development; only then introduce an actual action-selection policy and a victory trigger. Model C's manpower penalty must be stress-tested: losing labor and supply simultaneously could penalize military investment twice.

Seven tests cover condition/integration, workforce ordering, fuel ceiling, capture and neutral counterfactual, attrition costs, reciprocal trade gain, deterministic runs, budget conservation, reserve bounds, slot capacity, and permanent milestone monotonicity.

## Experiment 02

See [adaptive agents and map scale](ADAPTIVE_RESULTS.md) for the next experiment, its results, limitations and reproducible commands. `adaptive.py` is a separate simulator; the controlled experiment above remains runnable unchanged.

## Experiment 03

See [war incentives, preparation, and the strategic triangle](WAR_DESIGN_RESULTS.md) for the staged research results, including 42,240 multiplayer scenario and mirrored duel runs. The report distinguishes design directions from experimental parameters. Run the Python scripts locally; summaries are committed, raw outputs can be reproduced.
