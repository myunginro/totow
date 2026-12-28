# V6 integrated systems — experimental results

This diagnostic joins military, economic, diplomatic and territorial systems through one economy, not four minigames. See [DESIGN.md](DESIGN.md). No Godot production implementation. All values are abstract game quantities; no historical calibration.

## Scope and methodology

4,704 game executions in the reported batches: 840 ablations (28 variants × 3 topologies × 2 starts × 5 seeds), 192 scale cases (3/5 actors, width 2/4, 3 geographies, opening/frontier, war/no offensive-order control, 4 seeds), 288 mirrored posture matchups, 216 larger-map holdout games (5 actors, width 4, new seeds), 1,920 campaign refinements (8 variants), 720 defense-priority diagnostic games (3 variants on fresh seeds), 384 scripted campaign/control games (192 matched pairs), and 144 optional crisis games. Total excludes exploratory calibration and unit tests. The two-player policies are mirrored across positions; the two geographic matchups use 16 or 24 games per cell, not statistically independent estimates of human players. Fixed horizon 22 checkpoints except scripted 10-checkpoint matches and crisis comparison. All means equally weight games. All code is standard library. The old economy's 23 regression tests plus 16 integrated tests passed; commodity and gold conservation asserted by the shared economy in every checkpoint; population conservation asserted after orders. Summary CSVs contain exact metrics and complete raw outputs regenerate.

The reference configuration for broad runs is regional flow with exposed internal link split, adaptive recipes, three order slots, local formations, committed defenses, intermittent information, staged claims, local administration, subsistence food extraction .35 on settlement, and a modest starting-geology floor (redistribution, no added resources). Contracts with real deliveries, reserves, transit and temporary reciprocal pacts. Campaign refinements explicitly compare coordinated orders and faster exposure occupation with baseline (baseline permits only one formation of a given action type to target a site, a restrictive experimental order rule). No army-size or battle-count VP. Standing is the legacy economy lab score (operating capabilities + mature/reversible capabilities + smaller permanent milestones). The initial calibration values are provisional.

## 1. Economy: viable starts and scarce specialties

Opening means four actors, three map types, 15 games per variant.

| Start design | Mean civilian food satisfaction | Mean industrial output | Mean standing | Games with conflict |
|---|---:|---:|---:|---:|
| Original | 62.5% | 0.76 | 10.61 | 60% |
| Start floor only | 78.0% | 1.54 | 15.28 | 100% |
| Settlement subsistence only | 76.8% | 1.08 | 14.22 | 80% |
| Both (reference) | 90.8% | 1.85 | 19.06 | 100% |

A food/population trap made larger holdings an immediate liability and starved the economy before meaningful geopolitical choices. Maintain viable starting access and modest subsistence capacity after settlement; do not equalize geology. Scarcity still reduces developed output from 6.22 to 4.38, with lower standing, not more battles (9.4 vs 9.8). Abundance improves throughput and doesn't eliminate conflict (10.5 battles); these are policy outcomes, not proof abundant maps promote war. Increasing military preference (1.35×) reduces opening standing 19.06 -> 14.97 and developed standing 31.69 -> 28.53 while raising battles. More military orders is not intrinsically good design.

Adaptive industrial recipes retain value, including on holdout: developed output 8.45 vs 7.06 for single recipe, standing 39.76 vs 36.22. Opening comparison 1.67 vs 1.45. This supports industrial diversity over extra resource types, but not four specific recipes as final rules. Network-level pooling performed competitively with regional pooling; no evidence to justify burdening players with network-level route micromanagement.

## 2. Trade and diplomacy: viable commerce, fragile connections

Developed four-actor maps, 15 games per variant.

| Model | Output | Real trade per nation / checkpoint | Land battles | Captures | Standing |
|---|---:|---:|---:|---:|---:|
| Closed | 5.34 | 0 | 15.2 | 1.20 | 29.00 |
| Spot | 5.95 | 0.65 | 15.5 | 1.00 | 31.51 |
| Reference contracts + pacts | 6.22 | 1.13 | 9.8 | 0.47 | 31.69 |
| Contracts, no pact | 5.99 | 0.71 | 14.7 | 1.00 | 31.41 |
| Contracts, no reserve purchases | 5.89 | 0.61 | 10.9 | 0.53 | 30.36 |
| Contracts, no offices | 5.94 | 0.72 | 9.9 | 0.40 | 31.01 |

On larger 5-actor holdout maps, reference delivered trade .94 and 14.5 battles; spot .76 and 19.25 battles; closed zero and 18.75 battles. Contracts and temporary pacts help trading while reducing opportunistic fighting; war remains present in every developed reference game. Contract delivery reliability is inadequate: mean 61% developed, 55% opening, ~60% on developed holdout. One-checkpoint commitments raise fulfillment to 73% developed and 80% opening while not clearly improving standing. Need distinguish a guaranteed minimum from more speculative forecast, better replacement supply, and explicitly test hybrid spot/term procurement. Longer terms worsened fulfillment. The model computes actual trade, not signed promises. Reserve purchase strongly contributes to trade volume; these volumes are not all imports consumed immediately by industry. No-office delivery rate was higher (76%) with lower total volume — do not equate volume to reliability.

Reference developed games averaged 14.3 office builds, 41.0 units of stock purchases across all actors over game, 7.5 nonaggression pacts, 15.3 units transit volume, and 4.9 refused offers. Actual sanctions, intentional cancellations and claim concessions were near zero or absent (respectively .20, .20, 0 per game). No convincing political coercion lifecycle or broker victory strategy yet. Average import dependency is only 5.2% developed and 1.4% opening; even where some sites have meaningful specific dependencies, national average does not support claiming decisive trade pressure. Trade should not be a universal safety valve or automatic sanction weapon. Need commercial specialization and genuine negotiations, not more treaty types. Pacts in this lab hard-block attacks for term; no active breach decision yet.

The no-offensive-order counterfactual had higher standing (opening 21.59 vs 19.06, developed 34.63 vs 31.69), much more trade developed (1.75 vs 1.13), and retained ability to build military even without attack orders; a global loss from war is expected but does not establish strategic profitability for the winner.

## 3. Military: position and credible threat, not raw activity

Base reference often fights but rarely captures (opening 4.27 land battles / .40 captures; frontier 9.8 / .47). Sea blockades are counted separately from battles and reduce real maritime edge capacity next checkpoint. No naval battle system. Weak offense sometimes repeats unsuccessful attacks; ceasefires and abandonment help. Locally available fuel and group readiness matter; mixed fleet/land stations use a shared fuel ration. Formation types selected: developed average line 6.2, mobile 2.33, siege 1.27 first-listed participation battles per game; opening almost only line. Distinct doctrines are therefore available, not demonstrated equally viable.

Mirrored posture tests, 48 games per pairing and start (2 geographies): expected win shares defender over aggression opening 58%, developed 31%; greed over defender 67% and 90%; aggression over greed 13% and 40%. The strategic triangle is NOT established. Greed too often wins or defender sacrifices too much economic growth. In the refinement sweep (32 games per pairing/start per variant), opening aggressive-vs-greed remains poor even with changes.

| Refinement | Developed aggressive over greed win share | Developed mean margin of aggressive vs greed | Developed mixed captures/game |
|---|---:|---:|---:|
| Baseline | 34% | -3.70 | 1.04 |
| Coordination alone | 47% | +2.44 | 2.08 |
| Faster exposed occupation | 44% | +0.34 | 2.21 |
| Less expensive campaign alone | 31% | -4.54 | 1.04 |
| Both + cheaper operations + target focus | 47% | +1.62 | 3.75 |

The combined policy increases territorial changes and allows aggressive wins but harms active defense: defense over aggression developed drops from 38% to 25% on refinement seeds. New seeds show 47% for combined; boosting defensive decision weights 1.3 and 1.65 reduces defense-vs-aggression wins to 34% and 6%, respectively, despite lower capture frequency in defender matchups. More defensive investment makes the defender poorer, rather than automatically rewarding commitment. This was a heuristic weight experiment, not a stronger fort stat or better tactical intelligence. Scouted vs open information is intermittent omniscient snapshot + local visibility, not genuine private reconnaissance or opponent deception; null differences do not justify full public info. We need better policy choices and local operations, then genuine fog.

### Controlled strategic test

32 matched seeds per case (192 campaign/control pairs). A valuable functioning industrial territory near border, wealthy initial geology and enough support, attacker may execute budget-constrained scripted operation or spend those same potential orders on normal peaceful investments. Three-player map, fixed closed trade to isolate operation, defended case has a prepositioned entrenched line formation and fort. The siege group also deploys a supporting line formation (greater forces, not cost-matched doctrine comparison). Same assets within each matched peaceful branch. Ten-checkpoint horizon permits repairs.

| Force | Capture exposed | Capture defended | Attacker standing delta vs own peace, exposed / defended | Relative margin delta, exposed / defended |
|---|---:|---:|---:|---:|
| Line | 91% | 6% | +5.49 / +0.41 | +6.13 / +0.49 |
| Mobile | 91% | 6% | +5.58 / +0.71 | +6.21 / +0.79 |
| Siege + line | 94% | 22% | +5.40 / +0.61 | +6.03 / +0.88 |

This demonstrates a credible local incentive: capture of valuable exposed industrial assets frequently improves actual relative standing, not just conquest VP. Committed defenses make that gain far smaller. Siege did more peak damage (.224 exposed vs .074 line) and gains no decisive relative advantage against a weak target; all target damage repaired by final checkpoint. Neutral's score unchanged because independent peaceful control/closed trade; does NOT establish behavior of neutral trading parties. Defended attacks can still improve relative margin by denial even when conquest fails, and some scripted choices exploit scoring/order heuristics. These are curated fixtures, not human/optimal win rates. Further examine repair times and costs, damage persistence, neutral third-party benefit, alternate contested objectives and the option to withdraw. Promising candidate: coordinated local operations plus meaningful exposure, not cheap global aggression.

## 4. Expansion and scale

Reference opening games all 16 available neutral sites acquired (4 actors, width 3) and mean 2.8 claim actions encountered competing claims. Near-zero standoffs/deals; overseas settlements .07 per game. Cheaper staged claims barely differ in small maps, but holdout (5 actors, width 4) reduce standing 22.44 -> 19.49 despite similar acquired area and fewer battles. Instant territory acquisition gives higher opening output (2.37 vs 1.85), more land battles (8.07 vs 4.27), and more trade; it skips claim-stage choices and moves population differently. Staged expansion cannot be justified by simply adding time/cost. Need overlapping demand for the same neutral land, bargaining and politically meaningful incorporation; no blind commitment to this exact two-action mechanic. On broader scale reference conflict occurs in 79% of openings for 3 actors and 88% for 5; all developed. Larger holdout reference: 67% opening, 100% developed. Map width and time-to-contact matter materially. In the 5 actor width 4 opening holdout 29.83/30 neutral sites eventually settled, but much development is still basic; first contact does not guarantee a substantial midgame before end.

Local hardship and administrative orders exist but importance limited: integration stalls almost absent in dynamic reference; no-politics variants nearly unchanged. Treat morale as a state and test true geographic/political strain before introducing a full internal politics economy. Neutral claims need specialized geography and rival interests; simple generated strips are a poor test.

## 5. Endgame reattachment — exploratory only

144 games compare 22-checkpoint fixed horizon and optional shared crises of 4/6/8 checkpoints, same starting conditions and seeds (18 games per start per variant). Needs two consecutive checks, earliest checkpoint 9, fallback at horizon minus window. Existing predicates on industry, integrated/developed regions, actual trade partners/office, operational supplied formations. A policy can declare if sufficiently ahead or if behind and already targeting leader with supported forces; otherwise wait. Irreversible shared countdown, no trigger bonus. Candidate thresholds uncalibrated.

| Window | Opening declared voluntarily | Opening mean end | Developed declared | Developed mean end | Developed initiator wins (all games) |
|---|---:|---:|---:|---:|---:|
| Four | 44% | 19.78 | 100% | 13.5 | 89% |
| Six | 33% | 20.44 | 100% | 15.5 | 83% |
| Eight | 22% | 20.94 | 100% | 17.5 | 89% |
| Fixed | n/a | 22 | n/a | 22 | n/a |

Opening voluntary thresholds are rarely reached, particularly commerce and military; developed scenario routinely qualifies for multiple routes early, largely territory/industry. Behind declarations occur in ~17% developed, none opening. Longer window here forces an earlier fallback at same hard deadline, so these are not pure window-length comparisons. Developed pilot ends too early and declaration is mostly winner-confirmation; not evidence that crisis duration is balanced. Maintain optional multi-route shared endgame philosophy but no final thresholds until normal game yields functioning commercial, territorial, economic, and military paths.

## 6. Decisions and remaining work

Advance viable opening economy, modest settlement subsistence, regional pooling + critical connections, adaptive installed recipes, finite strategic purchases, local committed defense and coordinated operations. Retain temporary agreements and commercial offices with alternatives; improve contract reliability. No recommendation to lock exact costs, territory steps, politics, doctrines or endgame. Most important open issue is robust greed/defense/aggression triangle: attack target payoff, AI/player ability to react, cost-effective defensive commitment and maneuver, and genuine partial information. Next: map actual TOTOW hex/territory/region topology; curated contested resource/estate/port/industrial objective scenarios with asymmetric goals, multi-front logistics and negotiated alternatives; explicitly quantify profitable conflict and neutral relative gain. Then test a small playable action vocabulary, hand/deck or tableau variants and human-readable dependency UI. No actual cards authored here. No production Godot files changed.

## Reproduce

Python 3.10+ from this directory:
```sh
python -m unittest -v test_integrated
(cd ../v6_political_economy && python -m unittest -v test_engine)
python sweep.py ablation --seeds 5 --offset 20000
python sweep.py scale --seeds 4 --offset 22000
python sweep.py posture --seeds 12 --offset 23000
python sweep.py holdout --seeds 4 --offset 24000
python refine.py --seeds 8 --offset 26000
python refine.py --stage defense --seeds 8 --offset 31000
python controlled.py
python crisis_sweep.py
```
Summary CSVs committed; raw results generated by scripts (raw column set includes later experimental config fields but baseline results unchanged). Greedy policies, schematic territory-site maps, arbitrary utilities, simplified supply and political mechanics, no real hidden information or human decisions. Models establish conditional mechanisms and failures, not optimal strategies or actual balance.
