# V6 formation lab — results and design implications

See [DESIGN.md](DESIGN.md). Reproduce with `python sweep.py --seeds 5`, `python campaign.py`, `python matchups.py`, and `python -m unittest -q` from this directory. Standard library. Final reported unique configurations/seed executions only, excluding repeated calibration and reruns.

- 420 integrated games: 14 variants × 3 actor scales (2/4/6) × 2 starts × 5 matched seeds. 20 checkpoints for 2/4, 24 for 6.
- 288 matched scripted game executions (144 attack/peace pairs): 3 combat models × 2 defender locations × 3 templates × 8 seeds.
- 216 mirrored strategy games: 3 variants × 3 pairings × 2 starts × 2 seats × 6 seeds.
- 504 controlled local engagement rows, plus 20 coverage evaluations (not games).
- 11 new tests; 90 total passing across formation, strategy, integration, economy, endgame and earlier economy suites. Shared economic solver asserts resource/treasury accounting in each checkpoint. All results dimensionless fictional game quantities.

## Activation, composition and pacing

Each row is 30 games, balanced for scale, opening/frontier and seed. Orders count player-facing formation commands selected by the heuristic; not mouse clicks or skill measurements. Legacy and new battle counts are not directly comparable in scale.

| Variant | Commands | Battles | Captures | Mean final standing |
| --- | ---: | ---: | ---: | ---: |
| Legacy shared | 42.1 | 12.0 | 3.83 | 32.54 |
| Legacy separate | 75.2 | 16.8 | 4.43 | 32.90 |
| Legacy each | 97.4 | 18.0 | 4.57 | 33.24 |
| Modular point | 110.0 | 39.4 | 3.93 | 31.52 |
| Footprint compact | 115.9 | 40.1 | 4.17 | 31.29 |
| Footprint line | 113.4 | 38.9 | 3.80 | 31.06 |
| Footprint depth | 119.8 | 37.4 | 3.33 | 31.09 |
| Footprint spread | 119.9 | 38.8 | 3.57 | 30.82 |
| Footprint lower capture threshold | 106.4 | 33.4 | 6.53 | 30.81 |
| Footprint cheap routine movement | 123.2 | 39.2 | 3.93 | 30.52 |
| Footprint legacy oil demand | 112.6 | 35.8 | 3.77 | 31.00 |
| Footprint both faster changes | 112.8 | 32.6 | 7.00 | 30.62 |
| Footprint expanded preset menu | 115.4 | 38.4 | 3.93 | 30.83 |
| Footprint no attacks | 70.4 | 0 | 0 | 36.63 |

Legacy shared to per-formation roughly doubles commands and modestly lifts captures and mean standing despite shared material/spending limits. New combat represents smaller hex engagements, so larger battle counts aren't evidence of successful war incentives. Local capture threshold .43 to .28 (and central asset in both) influences capture cadence much more than reduced routine movement costs. Lower threshold increases captures but doesn't increase average standing; it is useful for tempo, not a proven optimal setting. The no-offense setting yields more total productive activity and higher average standing, as expected for peaceful investment; individual incentives require matched payoff. Lower routine cost increases command count; not a solution by itself. Expanded template policy is crude and not proof of value of customizable armies. New stance defaults also allow explicit reshape decisions, so these rows do not forcibly fix every army's shape forever.

Controlled cost-matched local attacks across 7 attacker compositions × 6 defenders × 2 entrenchment/fort states, 84 cases per posture/readiness cell:
| Attack posture | Full readiness mean modeled win probability | 45% readiness |
| --- | ---: | ---: |
| Compact | .695 | .441 |
| Line | .621 | .365 |
| Spread | .495 | .249 |

Coverage rises with footprint, local holding decreases. This is mechanism verification, not emergent empirical balance, because allocation formulas explicitly create that relationship. Artillery-only can win but cannot advance/occupy; no army archetype is yet proven competitive on a real map. The attack probability curves and cost stats are illustrative.

## Scripted paired campaign payoff

A well-supplied three-nation fixture, explicit campaign orders through checkpoint 7, matched attack vs development, 24 pairs per cell (8 seeds × 3 force recipes). The third nation invests peacefully. Target built industrially; aid and automatic pacts disabled. No changes to neutral standing or trade in this resource-abundant fixture. Rear and locally prepared defenders use the same budget.

| Combat | Defense | Capture | Attacker relative standing change against best rival | Attacker own standing change |
| --- | --- | ---: | ---: | ---: |
| Legacy | Local | 17% | +1.09 | +.42 |
| Legacy | Rear | 67% | +5.93 | +2.78 |
| Modular point | Local | 0% | -.27 | -.07 |
| Modular point | Rear | 100% | +9.13 | +4.60 |
| Footprint line | Local | 17% | +1.49 | +.70 |
| Footprint line | Rear | 100% | +9.13 | +4.60 |

Prepared defense significantly reduces returns, but a prepared line can be penetrated away from its strongest local position. Rear fixtures are generous to the attacker and do not establish an optimal war strategy. Full economic deprivation, neutral opportunism, alternate commercial supply and actual per-hex supply must be tested explicitly. All footprint rear attacks gain four hexes in successful campaigns. No real-world conclusions.

## Fog-of-war strategic triangle

Mirrored games, 12 per cell, win fractions on paired starts. Defender > attacker, greed > defender, attacker > greed are desired conditional relationships; small samples, heuristics, not human balance.

| Model | Defense > aggression opening/developed | Greed > defense | Aggression > greed |
| --- | --- | --- | --- |
| Legacy each | 75%/58% | 67%/50% | 17%/50% |
| Footprint line | 67%/42% | 50%/50% | 42%/50% |
| Footprint fast | 50%/42% | 75%/58% | 58%/67% |

Fast variant improves the weak aggression-vs-greed edge but loses the defense-vs-aggression edge; triangle not solved. Next hold capture tempo higher and tune actual local defensive coverage, defender reaction/withdrawal, mobile counterattacks and supply access. Don't boost a national defender modifier to mask a geometry problem. No more broad blind sweeps before improving that model.

## Standing audit

The current scoring engine has five **mature reversible capabilities** (industry, territory, commerce, energy, agrarian), a first-time permanent milestone for each, and base active score for sites, industry, links, integrated regions. This differs from the five proposed endgame Ascendancy routes. See [STANDING_AUDIT.md](STANDING_AUDIT.md).

## Decisions

Advance direct formation-level command, composition-based operation costs, actual local fronts and partial control as hypotheses. Retain separate formational movement/attack and economic construction limits, but measure UI decision burden. Reject the default automated persistent offensive. Do not adopt the current exact capture fractions or posture response rules. Current footprint placement is inferred each engagement from a template and macro anchor; not a persistent global hex footprint. Local support and multi-front sequential resolution need a conserved allocation ledger before genuine simultaneous maneuver. The macro simulation's economic infrastructure is not physically separated per minihex beyond a central proxy asset, and control of partial sites does not yet grant bilateral resource access. Tests use synthetic continental maps; existing imported Godot regions do not supply actual minihex raster. Naval combat, equipment-specific recruitment/reinforcement, rail mobility, custom unit mixing, and shared final crisis with the new combat are not yet implemented. No Godot edits.
