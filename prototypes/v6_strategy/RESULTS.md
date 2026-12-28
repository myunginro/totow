# V6 strategic experiments — measured results

Companion to DESIGN.md. All quantities are game-model abstractions. This batch builds on the 4,704 prior integrated executions; it intentionally preserves that reference for comparison. See individual summaries for exact data and scripts for raw regeneration.

## Scope

Broad ablation 600 executions; mirrored two-player postures 960; larger synthetic holdout 192; commitment refinement 784; scripted campaign 384 paired attack/peace cases (768 executions); shock 128 matched pairs (256); contested claims 96; brokerage 48 matched pairs (96); exported region validation 24; exported map pacing/resource refinements 42; conditional claims 12; expansion bandwidth 12; longer-horizon army staging 6. Operational-order allowance adds 6 imported-map executions and 192 mirrored policy games. Total **4,046 reported executions** (excluding calibration, reruns of corrected fixtures, and tests). Individual game rows are correlated by paired seeds. No confidence intervals or human balance claim. 15 new strategy tests plus 16 integration and 23 economy tests = 54 tests, all pass. Commodity/gold flows asserted by shared solver, population by order resolver. Tests include topology contiguity, split connectivity, actual reserve prior commitment/range/single response, embargo, physical accounting, conditional claim collision, geological total conservation and imported source graph.

Synthetic maps use strip and nested axial territories of 6–12 cells (three territories/region, actual touching cells determine land edges). Directional adjacency, variable sites and neutral seams are new, but terrain, lakes and detailed hex tactical movement are absent. An imported Godot region graph study is separate below.

## 1. Committed reserves: conditional success, not solved RPS

In a matched two-front industrial scenario a fixed-size defending mobile formation is held at rear, pre-positioned and entrenched at one of two targets, or precommitted at a reachable rear site as a reserve. A line attacker targets one or the other according to seed; active attack vs peaceful development is compared with identical assets and each stance. Open trade is allowed, but plentiful fixture supplies mean neutral trade/output does not change.

| Defense stance | Capture rate | Attacker standing change vs its own peace | Attacker relative margin change |
|---|---:|---:|---:|
| Passive rear | 100% | +6.14 | +6.36 |
| Static at one target | 68.75% | +4.13 | +4.16 |
| Reserve | 37.5% | +2.26 | +2.31 |

32 seeds per case, same initial defender strength; static protected one target, not both. A reserve is not invulnerability: actual move from rear, one response, then subject to continued pressure. Match outcomes depend on asset and scripted timing. In broad developed hex-map games (10 per variant), reserve-only short duration consumes 38.9 reserve orders/game and reduces captures 5.0->3.3, score 28.20->27.56. Selective longer-duration variant consumes 9.9 reserve orders and 0.6 actual responses/game, score 28.35, captures 3.7. In new seeds persistent lock variant reduces developed mixed reserve orders from 6.0 (selective six) to 4.1, with responses .88. Realized defensive opportunity cost is important.

Mirrored two-player hex-map diagnostic (16 games/cell):
| Policy candidate | Defense beats aggression (opening/developed) | Greed beats defense | Aggression beats greed |
|---|---|---|---|
| Broad baseline | 75% / 50% | 75% / 69% | 25% / 38% |
| Selective six-round reserve | 88% / 75% | 69% / 44% | 25% / 56% |
| Combined target valuation/reserve | 81% / 75% | 69% / 63% | 19% / 44% |

Fresh refinement seeds persistent lock: 81%/69%, 69%/69%, 31%/44%, versus reference 75%/50%, 81%/81%, 31%/50%. Defenders improve but aggression over greed remains weak. An additional follow-through construction capacity obligation with cheaper upfront investment did not fix this; aggression won only 19% opening/developed with persistent-project. Delays almost never occur because available capacity pays the obligation. This is not evidence for adding another project-stage tax. Candidate longer-lived reserve; reject indiscriminate refresh/weight boosts, keep local vulnerability. No conclusion about exact win probabilities. Intelligence variant is still simplified intermittent local reports; economic data mostly public/aggregated, baseline candidate generator can access enemy objectives in some variants. Only refined operation-lock mode replaces support-option threat heuristics; true fog/player reconnaissance remains open.

## 2. Denial vs occupation and repair

In the same scripted scenarios, two attempted raids (no capture) cost the attacker relative standing (~-.06 to -.09 mean across defense stances) even where they denied some target production. In rear case industrial production across defender's ten checkpoints fell ~4.0, aggregate production fell 8.9, while terminal relative standing barely changed. Slower .22 repair vs .45 produced identical terminal results in these curated cases because damage was low and later recovery ample. Do not conclude all denial is useless: threat source and horizon matter. Broad raid variants choose almost no raids. Need target a dependency, create sustained supply interruption and measure opportunity lost before declaring a profitable denial lane; avoid incentivizing damage via direct VP. Current generic damage affects site extraction, port capacity and industry together; eventually distinguish asset repair from transient disruption.

## 3. Hybrid contracts, shocks and vulnerability

Developed synthetic hex-map mean (10 per row):
| Market | Real trade / nation / checkpoint | Firm contract delivery fulfillment | Standing |
|---|---:|---:|---:|
| Contract only | .261 | 69% | 28.20 |
| Hybrid, 65% firm | .411 | 70% | 28.81 |
| Hybrid, 35% firm | .433 | 81% | 29.11 |
| Hybrid, 90% firm | .426 | 67% | 28.85 |

Larger fresh hex holdout (16 developed games per variant) trade .307->.630 and fulfillment 66%->76% with hybrid, standing 39.62->41.01. Reducing contracted quantities changes denominator, so higher fulfillment alone isn't evidence of improved delivery. Total real delivered trade and output also rise. Price and firm fraction arbitrary; use conservative firm commitment plus premium residual exchange; test spot price, refusal and alternatives. Current spot loop conservatively excludes any group imports from potential exports; no same-checkpoint re-export of imported reserves.

Targeted 12-checkpoint oil-supplier shock (checkpoint 4–6 embargo, 16 matched seeds/case, no development orders, starting insurance explicitly paid). Sample cases:
| Procurement / protection | Lost buyer output over shock | Supplier treasury delta | Alternative supplier treasury delta |
|---|---:|---:|---:|
| Contract only, none | 8.21 | -5.58 | 0 |
| Contract only, reserves | 3.79 | -5.58 | 0 |
| Contract only, alternative supplier | .93 | -5.58 | +6.79 |
| Hybrid, no reserves/alternative | 7.41 | -5.58 | +.84 |
| Hybrid, reserves, no alternative | 3.00 | -5.58 | +.84 |
| Hybrid, alternative supplier | 0 | -5.58 | +8.79 |

Hybrid with alternative + reserves also loses no output. Stock insurance alone cannot cover an indefinite cutoff; alternate production/routes can nullify sanction. A minor residual supplier exists even in "no alternative" fixture, hence small revenue gain in hybrid. Buyer's nominal cash rises without alternatives due to lower spending despite lost production. All cases recover to baseline output after embargo expiry, final standing unchanged because scripted case does not spend its earlier productive opportunities. This specifically identifies need to test foregone development and active maturity vs terminal snapshot. Do not infer that real economic warfare has no lasting consequence.

## 4. Bargaining over overlapping interests and brokerage

Contested neutral fixture: 0 seeks estate completion, 1 has actual oil shortage, territory neutral and both possess active claims. Candidate contract compensates loser, commitments begin only once territory acquired+integrated. 24 matched seeds per enabling/conflict case. Without concessions avg 8.83 standoffs, .04 settled, claimant standing 13.83, other 10.58. With genuine orthogonal interests and concession enabled: one deal/game, 1.00 settled, mean actual contract shipments 2.82 oil over term; standings 23.18 and 14.20 (both benefit), no standoffs. With BOTH estate interests, no such deals are offered and outcome unchanged. Not evidence of fair bargaining or optimal pricing; scripted intentionally favorable conditions. Broad generated dynamic claims deal rarely chosen (hex baseline 6.2 competing-claim actions opening, concession enabled .2 deals/game, many other variants zero). Need actual alternative objective and credible agreement with enforcement or default. Current resource deal creates a bilateral contract; does NOT guarantee exclusive oil output from the claimed tile and is not a full lease law.

Transit broker fixture: three countries, buyer and seller on opposite ends, neutral broker grants physical passage of both sides. 24 matched seeds per passive/reinvestment case. With passive broker: +2.10 actual treasury vs deny route, zero standing gain; contract volume via transit 18, spot via transit 4.08; buyer gains +7.48 standing, supplier +23.32 treasury. With broker reinvestment: +.67 broker standing, +2.42 industry builds, +1.95 cumulative output, little cash left vs control. Commercial income can enable investment but tiny broker payoff compared to buyer/supplier; no evidence it is a standalone competitive lane. Do not add trade-count VP to rectify this. Test valuable customs route services, brokerage at scale, insurance, alternative routes and actual credit competition using common ledger. Initial trait-package variants have heterogeneous cost/benefit and no balanced national matchup; broad baseline developed score 28.20 vs specialization package 27.56, trade .261->.308. No trait winner claim.

## 5. Actual TOTOW exported geography changes what matters

Source read from user's repository main branch, paths `godot/data/worlds/6_6000.json` (blob 5944893987a29f5692317afeb94e03f07a4a75d1), `6_6001.json` (fbdd570c931562283e2de7c24bc9343c064f45f3), `6_6002.json` (18414392d46a72ec709087c10b785c5fb94fbd83). Source maps contain 152, 150, 151 regions; imported crop includes all six home provinces, neighbouring neutral/NPC regions and land shortest paths connecting capital regions. 66–67 actual named regions and 198–201 territory proxies. Read `godot/core/game_state.gd`, `territories.gd`, `rules.gd`, `map3d/minihex.gd`, `tools/batch.gd`, `context/CONTEXT.md` and unique nation proposal. Three synthetic subdivisions per actual region approximate existing SIDES[3], with actual region feature mapped to V6 deposits and actual graph adjacency, approximate nonlocal strait/common-sea links. Actual Godot stochastic 2–5 territory distribution, organic hex raster, elevations, road wear, NPC agency and national rosters are NOT imported. Current code assumes site-wide control, whereas Godot also tracks partial holdings/hex claims and cession; user authorized possible revision, not silently changed production rules. Godot absent in environment. No original exported data duplicated in repository; run against existing files.

In the initial 16-checkpoint run (6 games/variant/start), opening reference develops 38.5 new territories of ~146 neutral ones, no conflicts at all, trade .0083/nation/checkpoint, dependency .03%, food near 100%. Persistent reserve/hybrid variant essentially identical. Developed-start reference already has adjacent rivals and generates 10.5 land battles and 5 captures at same horizon, but trade .008. Hybrid grows trade to .184, still only .28% dependency. Aggregate output and standing numbers cannot be compared directly to tiny maps. This is a serious pacing/capability bottleneck, not proof humans would refuse to fight.

Additional 3 source maps per start/variant, using hybrid 35% firm and persistent reserves. Feature concentration redistributes existing global map deposit totals into actual corresponding Oil/Coal/Farmland features (75% oil/ore shifted, 24% food shifted), not a net resource destruction. Extreme 90% reduced industrial output significantly and did not increase opening warfare.

| Opening candidate | Checkpoints | Mean new settled territories | Neutral remaining | Land battles | Mean actual trade |
|---|---:|---:|---:|---:|---:|
| Reference | 16 | 40.7 | 105.3 | 0 | .0003 |
| Reference | 24 | 64.7 | 81.3 | 0 | .031 |
| 75% heterogeneity | 24 | 64.0 | 82.0 | 0 | .162 |
| 75%, cheap staged | 24 | 65.7 | 80.3 | 0 | .188 |
| 75%, instant | 24 | 124.7 | 21.3 | .67 | .424 |
| 75%, conditional charter | 24 | 118.3 | 27.7 | 0 | .270 |
| 75%, conditional charter, two expansion slots | 24 | 140.3 | 5.7 | 0 | .292 |
| 75%, conditional charter, three expansion slots | 24 | 142 | 4 | 0 | .482 |

Conflict indicator counts land battles OR successful coastal blockade; thus some opening rows have war_game>0 but zero land battles. Conditional charter preserves staged migration/integration (instant variant does not), fast uncontested acquisition, simultaneous contested bids create staged claims. Two expansion slots increase pace relative to one, while almost filling entire cropped map still does not generate much land warfare. Longer-range staging preference gave exactly same aggregate outcomes as two-slot control; it didn't get selected sufficiently, not proof movement is irrelevant. The current cheap expansion options, action opportunity and defensive/military heuristics remain fundamental confounds. Important geographic targets, contact timing, industrial dependencies and viable offensive operating opportunities matter more than accelerating claims alone. Proposed test full initialized Godot geometry and actual army routing, an explicit limited frontier/capital spacing scenario, asymmetric resource/estate overlap; not a blanket recommendation to shrink the whole map. 3 seeds per actual candidate only, no inference of statistical significance.

## 6. Operational planning allowance

A focused comparison gives a paid operational action its own planning allowance while keeping all material, treasury, readiness and procurement constraints unchanged. The ordinary budget is three selections; the additional slot cannot be occupied by a development selection unless a military operation already occupies one of the selections. This is a bandwidth test, not a free army action or automatic ongoing operation.

| Opening on cropped actual region graph | Checkpoints | Settled | Land battles | Captures | Any land battle or blockade |
|---|---:|---:|---:|---:|---:|
| Two-slot expansion + staging, shared orders | 16 | 106.3 | 0 | 0 | 0/3 |
| Same, additional operational allowance | 16 | 104.7 | 3.3 | .67 | 2/3 |
| Two-slot expansion + staging, shared orders | 24 | 140.3 | 0 | 0 | 1/3 |
| Same, additional operational allowance | 24 | 138.7 | 10.0 | 4.67 | 3/3 |

Each setting uses the same three exported region maps and seed. Extra operational choices materially changed land warfare while barely changing settlement count. Mean standing at 24 checkpoints fell 48.48->45.94 and real trade .292->.165. That is compatible with costly conflict rather than a free growth boost; it does not establish who benefits from war. Very small actual map sample; needs more source worlds and alternative policy agents.

Mirrored synthetic strategy pairs (16 games per cell) provide a caution:
| Intended dominant posture | Shared orders, opening/developed | Additional operational allowance, opening/developed |
|---|---:|---:|
| Defense beats aggression | 62.5% / 62.5% | 81.25% / 56.25% |
| Greed beats defense | 62.5% / 43.75% | 50% / 43.75% |
| Aggression beats greed | 12.5% / 43.75% | 31.25% / 43.75% |

The desired strategic triangle is not consistently achieved. In particular, opening aggression still loses most of the time. More conflicts and more attacks do not by themselves demonstrate meaningful incentive or balance. The mechanism to retain provisionally is separating planning bandwidth from economic costs; exact action allowance and initiative are not final. Next compare persistent operational objectives and command bandwidth, explicitly measure neutral advantage, and avoid using army movement as a draw-gated permission.

## 7. Reproduce

Run from this directory with Python 3.10+ and the standard library only. Imported datasets are the existing repository Godot JSON files; local experiments downloaded the three verified files into .worlds instead of duplicating them in the commit.

```sh
python -m unittest -v test_strategy
(cd ../v6_integration && python -m unittest -v test_integrated)
(cd ../v6_political_economy && python -m unittest -v test_engine)
python sweep_strategy.py broad --seeds 5 --offset 41000
python sweep_strategy.py posture --seeds 8 --offset 43000
python sweep_strategy.py holdout --seeds 4 --offset 45000
python refine_strategy.py --seeds 8 --offset 51000
python scenarios.py
python broker.py
python import_world.py
python actual_refine.py
python conditional_claims.py
python expansion_scale.py
python staging.py
python order_bandwidth.py
```

Summary CSVs are retained; scripts generate raw CSVs as needed. Startup fleet guard in the predecessor integration engine now skips fleet creation for a landlocked nation. This is needed for the actual region proxy maps and leaves earlier strip map starts unaffected. All model designs remain offline diagnostics, not production Godot changes.
