# Backward design: pilot checkpoint
Base branch 56b63db; nothing in shared engine or Godot changed. 30
automated complete campaigns, 3 seed/maps (developed continental,
asymmetric island, frontier), 2 access settings (pure G; alternate A/B
nations, not combined stream), 5 scoring/ending protocols. Six matched
groups, correlated. 8 additional fixed-horizon late-pressure
counterfactuals with exact same history through R16. No human decisions
in this pilot; policy still inherited and not horizon/score-optimizing.

| Protocol | Avg checkpoints | Actual trigger /6 | Leader overtaken /6 | Battles/game | Captures/game |
|---|---:|---:|---:|---:|---:|
| Current/fixed |26|0|2*|22.50|6.67|
| Current/voluntary |23|5|2|18.00|5.50|
| Current/collective |24.83|2|1|20.67|6.17|
| Finished/voluntary |23|5|2|18.00|5.50|
| Sustained/voluntary |23|5|1|18.00|5.50|

*Fixed leader measured R14, others at actual crisis or fallback checkpoint.
Do not compare as identical periods. The voluntarily declared routes were
industrial five and territorial two (overlap); no commercial or military
declarations. One actor sustained commerce in fixed control (seed603),
military appeared as an eligible route but did not initiate. Collective
had only two actual maturity triggers; otherwise it mostly approaches
fixed length. G vs AB not the question and only four/five total special
starts across six mixed/control games per protocol. No acquisition inference.

Seed601 developed G: voluntary R15 crisis -> R22 finish. Actor0 food
exporter/fortress finishes 37.09 vs actor3 fuel exporter/commercial
36.24. On identical physical trajectory the sustained metric gives
36.18 vs 36.24, reversing winner (the same history's R20–22 score used);
finished proxy 29.53 vs26.79 retains actor0. Collective starts R16,
finishes R23; current standings actor0 36.13 vs actor3 37.56.
In that very game the finished proxy reverses the collective winner
(28.39 vs27.88). A one-round timing difference can matter. This is not a
better/worse verdict: identify whether delayed gains, postwar recovery,
and final rounding fit the intended victory fantasy. Output/war
trajectories mostly similar but dynamic negotiation can react to score
and horizon (not all identical). Across 30 final states, alternative
finished metric changes 1 winner vs current, sustained and trailing
each change 3. These same-state comparisons are not counterfactual
strategy equilibrium. Removing the raw term alone did not meaningfully
diversify winner profile in this tiny sample.

## Pressure fixtures
All eight exact prefixes through R16 matched their fixed controls.
Actor0 late cut, 3 rounds (all its foreign edges) or damage to up to two
largest plant sites on R17. Not paid actions; isolate physically
plausible consequences as a stress fixture.
- Cut at developed G: immediate score/power/food/readiness unchanged,
  eventual winner changes from actor0 to actor3, even though actor0
  final score +.22 vs base. Competitor outcomes matter.
- Cut at developed AB: immediate score/power unchanged; final actor0
  score +4.41, winner changes from actor3 to actor0. May reflect changed
  policy trajectories/third-party consequences, not a proof of causal
  trade profitability or an argument that blockades help.
- Damage developed G/AB: immediate actor0 standing -5.29/-5.41,
  powered output -2.80/-2.10; both alter eventual winner. Damage also
  changes military readiness, sometimes upward because of reallocation.
- Island asymmetric cut: near zero immediate score change but readiness
  -.36 both, winner unchanged. Island damage: current standing -.31,
  finished proxy +.20, food satisfaction -.25, readiness -.72, will -.12.
  Actual power unchanged at this checkpoint, raw exports +.50.
  Important pathology: an export-based scoring substitution can award
  dislocation of domestic need even as welfare and military readiness
  deteriorate. Not proof of an intentional exploit but reject this
  unqualified metric as finalist; trace provenance and useful final
  consumption, distinguish viable export from desperation.
- 4/8 late interventions change winner, with correlated G/AB island
  trajectories identical at observed resolution. Do NOT treat this as
  an empirical probability.

No new victory points or resources. 30 pilot max capacity residual
1.56e-15, manufacturing residual 1.23e-13; underlying economic assertions
also active. Pressure assertions and exact prefix checks in test script.
Raw evidence compressed separately; extract at repository root.
Run pilot.py, pressure.py and test_endgame.py from this directory.
The current preferred architecture is NOT a final model. Need binding
diplomacy, manual/explicit choice branches instead of exogenous shocks,
unit lifecycle, politics, and combined specialist opportunity stream
before comprehensive candidate comparison.
