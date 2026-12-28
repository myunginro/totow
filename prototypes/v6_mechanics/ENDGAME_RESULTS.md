# V6 endgame lab — simulation findings

The sibling [ENDGAME_DESIGN.md](ENDGAME_DESIGN.md) states the proposed rules. This is an isolated Python diagnostic, not Godot production behavior or human playtesting.

## Experiment

5,088 games across five sweeps, excluding preliminary pilots. Several variants were run on identical geometry/seed combinations; these are paired scenario runs, not 5,088 independent player observations.

| Sweep | Games | Configurations | Seeds per configuration | Focus |
| --- | ---: | ---: | ---: | --- |
| Core | 1,344 | 168 | 8 | Fixed duration, instant standing race, shared window, automatic/voluntary triggers, naive vs calibrated routes |
| Stress | 1,152 | 96 | 12 | Window lengths, sustained qualification, thresholds, standing floors, military proxy, policy bias, embargo |
| Holdout | 576 | 48 | 12 | Estate geometry, new seeds, different actor/map sizes |
| Architecture | 1,056 | 88 | 12 | Physical/complementary qualification rules vs threshold reference; alternate gates and policies |
| Validation | 960 | 96 | 10 | New seeds, oil/corridor maps, 4/6 nations, scaled map widths, 4/6-window, maturity and deadline controls |

The runner reuses lab.py's map, economy, cards and basic flow logic. It adds current + matured active standing and first-time milestones, measured resource deliveries, structural or threshold qualifications, a persistent prepared operation and two consecutive successful engagements for capture, simplified defense, a shared endgame and a hard deadline. Opening starts use the original map setup. Developed frontier starts preassign empty land, give armies to all actors and seed one prepared operation. They test response opportunities, NOT the probability a real opening naturally develops into a contested frontier.

## Core: the timing problem

Each row pools 96 games per start condition (balanced seeds/configs); percentages rounded. War means any battle in the entire game. Post-capture means at least one capture during the declared or clock-started window. A game can have both or neither. Leader change means no overlap between leaders at trigger and final winners; fixed games have no such checkpoint.

| Opening mode | Mean duration | Any war | Post-trigger capture | Leader change |
| --- | ---: | ---: | ---: | ---: |
| Fixed | 20.00 | 21% | — | — |
| Instant standing race | 9.61 | 0% | — | 0% |
| Single standing trigger, 4-cycle window | 14.67 | 62% | 22% | 68% |
| Automatic calibrated multi-route | 10.83 | 40% | 12% | 53% |
| Voluntary calibrated multi-route | 11.64 | 40% | 17% | 59% |
| Naive voluntary multi-route | 8.72 | 25% | 10% | 59% |

Naive multi-route opening declarations: 75% territorial, 19% commerce, 6% industrial. After calibration: 60% industrial, 39% commerce, 1% institutional (almost no territorial or military). Calibration alone shifted the dominant route rather than creating universal diversity.

In developed frontiers, single trigger and calibrated voluntary multi-route last about 9.8 cycles and have respectively 95%/94% post-trigger war, 21%/21% post-trigger capture and 48%/46% leader change. Instant race ends in 5.32 cycles and leaves no window.

In opening core games automatic multi-route declarations came from behind in 68% of games; voluntary heuristic screening reduced that to 32%. Voluntary initiators won 38% of all opening games and 50% of frontier games. That suggests declarations can be distinct from victory, not that a human should rationally declare at those rates.

## Stress and holdout: give prepared responses time

| Stress frontier window | Post-trigger war | Post-trigger capture |
| --- | ---: | ---: |
| 2 cycles | 61% | 0% |
| 4 cycles | 94% | 22% |
| 6 cycles | 100% | 31% |

Opening stress sample: 0%, 14%, 22% any war respectively, and little capture. Estate holdout opening games with window 4 vs 6: 12% vs 40% war; frontier games: 29% vs 50% window capture. More time permits responses; does not guarantee they matter.

In stress openings, a raw-army-only military route raised any-war frequency from 14% to 86% but also moved the military trigger share from near zero to 31%; trade volume per actor/cycle fell from about 0.37 to 0.18. This is evidence of a potential incentive distortion in this heuristic model, not evidence that war is undesirable or that these are the true optimal thresholds.

Removing a 65%-of-leader standing floor had no observed effect in the stress comparison (voluntary heuristic already screens for plausible competition). This is not a multiplayer kingmaking test.

## Structural redesign

Replaced raw ownership with integrated developed regions (physical improvements on both territories plus complementary industry/network); token trade with meaningful deliveries, infrastructure and a diversity-or-volume condition; military size with operating production, readiness and infrastructure. Prototype region geometry has exactly two territories per region; real game must generalize to varying region sizes and maritime networks.

In estate-map openings, structural vs threshold reference (48 games each):
- Time: 13.40 vs 12.46 cycles.
- Any war: 31% vs 19%.
- Triggers (structural): 48% industry, 35% commerce, 15% military, 2% institution, 0% territorial.
- Triggers (threshold reference): 75% commerce, 23% territory, 2% institution.
- Structural territorial physical conditions were achieved by some nation by game end in 75% of games, even though territory never initiated the window. This distinction matters: a route can be viable in development but poorly timed to declare. Other route conditions met by game end: industry 100%, commerce 73%, military 46%, institution 83%. These counts are not declarations and include conditions achieved after the crisis began.

With six cycles, structural openings have 46% war and 19% window capture. A zero route-seeking heuristic on the same map produced 100% industrial declarations and 0% opening war. Thus policy assumptions are major drivers; these experiments cannot establish a dominant rational strategy. Increasing thresholds also changed the leading routes nonmonotonically. Do not try to equalize route frequencies blindly.

## Independent validation seed sweep

80 opening and 80 developed frontier games per variant, balanced over 4/6 actors, widths 2/4 and oil/corridor maps. Each start condition and variant has 8 configurations × 10 seeds. All crisis variants use ordinary checkpoints; the deadline control disables voluntary declaration with an unreachable standing floor and retains a four-cycle crisis at the end.

| Opening variant | Mean duration | Any war | Window capture | Leader change |
| --- | ---: | ---: | ---: | ---: |
| Single standing + 4 cycles | 14.31 | 60% | 28% | 71% |
| Structural, 4 cycles | 10.26 | 64% | 18% | 57% |
| Structural, 6 cycles | 12.28 | 68% | 28% | 68% |
| Structural, 6 cycles, 3 qualification checks | 13.15 | 72% | 26% | 66% |
| Deadline control | 20.00 | 95% | 31% | 56% |

| Developed frontier variant | Mean duration | Window war | Window capture | Leader change |
| --- | ---: | ---: | ---: | ---: |
| Single standing + 4 cycles | 9.74 | 100% | 36% | 50% |
| Structural, 4 cycles | 9.00 | 99% | 42% | 57% |
| Structural, 6 cycles | 11.00 | 100% | 42% | 66% |
| Structural, 6 cycles, 3 qualification checks | 11.04 | 100% | 42% | 66% |
| Deadline control | 20.00 | 93% | 18% | 24% |

With six cycles, structural triggers in opening validation games were about 51% territorial, 35% commercial, 10% military and 4% industrial; in developed frontiers 82% industrial, 14% military and 4% institutional. Different start conditions shift opportunity, but the concentration within each type remains a problem to investigate. The optional world-readiness gate tested here (65% claimed world, no minimum beyond first round) produced still earlier developed frontier endings; a global land-claimed threshold alone is not a reliable pacing mechanism.

The validation deadline control has more time for aggression and fewer post-trigger reversals in frontiers; it is a legitimate competing baseline, not proof the variable-end system wins. In the mixed model, six cycles is more promising than four for some outcomes, not consistently every metric. The goal is meaningful choice and intervention, NOT maximizing the fraction of games with combat or the number of lead changes.

## Limitations and next step

- Agents use hand-authored greedy policies, with simplified foreknowledge of standing, no strategic opponent planning, no actual human or subagent negotiation, no fog and an explicit tendency to target leaders once the endgame is declared. Fixed and countdown modes therefore change both incentives and modeled policies; comparisons are not clean causal estimates.
- Opening wars differ sharply across geometry/seeds and agent preferences. Any-war frequency includes a single engagement and does not measure large, sustained armed conflicts. Leader changes can come from economic maturity alone. Neither establishes the desired game feel.
- Trade is automated adjacent exchange, not real diplomacy; the game has no naval, detailed logistics, doctrine, workforce or morale simulation here. Military and territorial requirements are incomplete proxies.
- Combat uses stochastic simplified attack/defense, persistent target preparation, consecutive breaches and possible damage at capture. It does not establish defense/offense/greed balance, nor damage from repeated battles. Nor does it prove any specific numeric score weights or card family design.
- Optional declarations are heuristic and simultaneous candidates are attributed to the highest-standing candidate for metrics only. The proposed design gives no separate advantage to that attribution. Standing floor, fixed 20-cycle timeline, map scaling and route thresholds are experimental.
- Summary tables are rounded; raw rows can be regenerated. The sample was not a preregistered statistical experiment, and repeated variants share seeds and scenario structure. No claim of statistical significance or human balance.

Next: a focused shared-game test with already-prepared rivals and real limited negotiation; include a fixed deadline alternative, declaration from behind, delayed declaration, counterplay against economic leaders, and plausible peaceful defense. Test whether deliberately denying a supply or a mature region is more compelling than merely adding the next point of standing. Only then fix numeric pacing or build endgame-specific cards.

## Reproduce

From prototypes/v6_mechanics (Python standard library; existing lab.py):
```sh
python -m unittest -v test_endgame_lab
python endgame_sweep.py --stage core --seeds 8 --offset 0
python endgame_sweep.py --stage stress --seeds 12 --offset 100
python endgame_sweep.py --stage holdout --seeds 12 --offset 1000
python endgame_sweep.py --stage architecture --seeds 12 --offset 2000
python endgame_sweep.py --stage validation --seeds 10 --offset 3000
```
Ten unit tests cover streak reset, floor, instant vs sustained qualification, common winner and ties, deadline, deterministic replay, non-resettable window, clock fallback, army standing independence and trade conservation. Summary CSVs are included; full raw CSVs are generated by the script.
