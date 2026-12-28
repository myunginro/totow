# V6 political economy laboratory — experimental results

This is a new isolated diagnostic simulator. It builds on the V6 design philosophy, earlier economy and endgame labs, and synthetic playtest 04. It does not modify the original game. [DESIGN.md](DESIGN.md) gives the resulting candidate design, not settled production rules.

## Scope and reproducibility

**25,770 solver runs** in recorded batches:
- 9,612 configured dynamic games (incl. 768 policy matchups and 630 recipe comparisons).
- 5,442 additional paired no-offense reference games (duplicate reference configurations cached within a sweep).
- 10,716 frozen-investment controlled/shock/reference runs, NOT full games. Multiple checkpoints per run are not independent.
- Preliminary pilots, unit tests, example trace replays and prior V6 experiments excluded.

| Batch | Primary rows/games | Additional references | Seed offset / seeds |
|---|---:|---:|---|
| Core | 720 | 0 | 0 / 10 |
| Economy | 1,944 | 0 | 100 / 6 |
| War | 1,404 | 1,296 | 1000 / 6 |
| Structural design | 1,440 | 1,440 | 3000 / 5 |
| Structural holdout | 960 | 960 | 5000 / 4 |
| Pacing | 1,170 | 1,170 | 7000 / 5 |
| Pacing holdout | 576 | 576 | 11000 / 3 |
| Industrial recipes | 630 | 0 | 13000 / 5 |
| Policy matchups | 768 | 0 | 9000–9007, mirrored |
| Distributed shocks | 4,104 | 648 | 2000 / 6 |
| Clustered shocks | 3,420 | 540 | 2000 / 5 |
| Traffic-selected shocks | 720 | 540 | 2000 / 5 |
| Designed dependency fixtures | 576 | 144 | deterministic |
| Mutual trade fixture | 12 | 12 | deterministic |

A repeated seed probes the same geography; these are configurations, not independent human decisions. Holdout means unused seeds/map sizes in that stage, not a preregistered evaluation. The later recipe experiment was conducted on new seeds but not separately held out.

23 consistency tests pass across pooling architecture, geography, trade/stock/gold conservation, edge capacity, no third-party transit, localized cutoffs, reserve policy/rate, operation and project maturation, partial vs binary output, geographic concentration, upkeep, deterministic replay and recipe-specific dependencies. Every economic checkpoint asserts balance for each material and treasury transfers. Tax income, project procurement/spending and capture are explicit other transitions, not covered by transfer conservation. There is no code-level test of optimal strategic behavior.

### Model

Territory nodes (two per experimental region) form continental, bottleneck-corridor or island graphs. Actors start on two sites plus neutral expansion or with all sites in their homeland occupied (developed frontier). National, regional or territory grouping defines where resources are pooled; transport across groups has shared throughput. Local domestic needs, domestic routing, surplus bilateral imports, accessible reserve release (or stock-first), actual production, storage or waste resolve in that order. No third-party transit, no re-export of imports or stock. Food affects operation/will. Oil sustains army/fleet and factories; ore supplies factories; alternative recipes add input choices. Commodity allocation is a deterministic greedy heuristic, not a market-clearing or optimal-flow solver. Trade is auto-exchange at shortage-sensitive prices with optional leader withholding and temporary hostile embargo. Currency is explicitly transferred; later taxes and limited general procurement affect treasury.

Agents choose up to two or more actions (extract, build industry, links, warehouses, settle, repair, stabilize, recruit, prepare, assault, fortify, guard). Plans are simultaneous, contested outcomes stochastic. Attacks can damage assets even when unsuccessful; capture requires two successes under a consecutive/persistent-progress variant, then integration. Army/fleet readiness consumes supplied inputs; optional upkeep uses capacity and mobilization pressure uses workforce. Local guards affect one site and force is dispersed among border sites. Fortifications and guard resolve before battle at the same order checkpoint; this is optimistic for reactive defense. No actual detailed tactical maneuvers or strategic blockade orders; exogenous shocks stand in for such effects. Standing is active operation/land/infrastructure plus matured capabilities/milestones, no points for battle or armies. Fixed 12/18/28 horizons isolate economics from prior endgame rules.

## 1. Geography needs real concentration and connections

Core openings, averaged over maps/sizes/seeds, 120 games per architecture:

| Architecture | Industrial output / nation / cycle | Fraction installed utilized | Trade units / nation / cycle | Any war | Final standing |
|---|---:|---:|---:|---:|---:|
| National | 1.05 | 56% | 0.39 | 50% | 13.40 |
| Regional | 1.04 | 58% | 0.31 | 48% | 12.50 |
| Territory network | 1.13 | 56% | 0.33 | 53% | 12.25 |

Distributed production and deposits mean finer routing often adds little. Network output need not be monotonically below national: evolving investment, greedy allocation order and trade decisions change. This is not an optimal resource allocation comparison.

Designed dependency fixture: one industrial hub, distant supplies, three units of powered output at baseline; four-cycle internal route interruption, partial operation, military supply first. Both regional and territory routing produce identical results when the cutoff lies between regions; national pooling ignores it.

| Regional fixture | Mean powered output during cutoff | Fraction baseline |
|---|---:|---:|
| No stock, no alternate route | 0.000 | 0% |
| Stock capacity 2 / withdrawal 1 per good | 0.176 | 6% |
| Stock capacity 5 / withdrawal 2.5 | 1.279 | 43% |
| Functioning alternative route, no stock | 3.000 | 100% |

Full recovery after cutoff removal if current supplies are again delivered. A within-region cutoff is invisible in regional pooling; a unit test exposes this. Network routing is useful when such cutoffs are strategically meaningful.

In generated maps with 75% of nonfood geological quantities concentrated (preserving homeland totals) and initial factories grouped, selecting **traffic-carrying** links on a read-only network snapshot makes interruption materially consequential. The *same physical edge* is targeted for each architecture. Pooled across 180 matched scenarios per architecture:

| Targeted domestic link interruption | Mean loss of national powered output | Cases with loss >0.1 |
|---|---:|---:|
| National | 0.000 | 0% |
| Regional | 0.209 | 19% |
| Territory network | 0.448 | 47% |

This is a targeted test, not average damage from randomly cutting any connection. Blind/degree-based links in distributed and clustered worlds often showed essentially zero effect. The design implication is that valuable logistics require physical concentration, actual traffic **and** real vulnerability/redundancy; simply putting a rail icon on every territory won't do it.

In dispersed shock tests, isolated 80% factory output degradation averaged about -0.64 units (national baseline about 2.0). In clustered regional cases factory loss -1.24 (baseline 1.75), selected mine loss -0.30, political local disruption -0.47, and all-border embargo -0.085. These are different targeted effects/severity/root mechanisms, not directly exchangeable weapon efficiencies. In targeted maritime tests (60 per architecture, island only), port-edge loss averaged just -0.03 to -0.08 output: most economies were too domestically self-sufficient or had alternatives. This is a warning NOT proof that naval strategy is weak generally.

## 2. Trade, scarcity and partial industrial operation

Economy sweep pools 54 opening and 54 developed-frontier games per variant (same seed/maps within variant). Opening:

| Variant | Output | Civil food satisfaction | Trade | Any battle |
|---|---:|---:|---:|---:|
| Baseline | 1.12 | 69% | 0.38 | 31% |
| Abundant inputs | 1.96 | 84% | 0.46 | 76% |
| Scarce inputs | 0.67 | 56% | 0.28 | 15% |
| Homogeneous endowments | 1.91 | 83% | 0.20 | 80% |
| Highly polarized endowments | 0.69 | 56% | 0.46 | 26% |
| Closed trade | 0.78 | 63% | 0.00 | 48% |
| Binary production | 0.86 | 69% | 0.36 | 33% |
| No stock | 0.93 | 67% | 0.35 | 33% |
| Stock larger | 1.13 | 69% | 0.39 | 35% |
| Industry prioritized over military oil | 1.28 | 70% | 0.37 | 28% |

War means at least one battle, not sustained conflict. Scarcity paradox: more severe general poverty suppressed rather than encouraged warfare because nations could not afford preparation or growth. Abundant/homogeneous supply supported expansion/mobilization; homogeneous supply also nearly eliminated developed-frontier trade (0.09 vs base 1.17). Polarized frontier endowments increased trade to 2.10 vs 1.17 but reduced output to 3.18 vs 5.09. Thus target a viable essential-resource floor with specific later bottlenecks, not starvation in opening regions. Alternative sourcing should not make every homeland self-sufficient.

Partial vs binary results in developed frontiers: average output 5.09 vs 3.14, utilization 66% vs 44%. Binary here turns the entire pooled group off if any input is insufficient, so exaggerated failure at larger pooling granularities is expected; do not infer every real binary building system fails. Partial production and finite reserves give an economy responses to loss without an arbitrary standing cliff.

Larger warehouse bounds made little difference to average ordinary play; focused outages demonstrate their value. Stock-first rather than trade-first reduced developed clustered trade from 1.13 to 0.94, without improving average output (5.23 → 5.13). Target-retention before export also modestly reduced trade. The model only accumulates leftover production or holds a reserve target, not deliberate purchasing/contract duration; no conclusion about optimal stock size. No-labor/soft-labor were almost identical in many openings, tight labor reduced developed utilization somewhat (~66% to 63%) without destroying growth. No case for a detailed worker allocation screen yet.

### Mutual dependency vs unilateral veto

Independent designed three-country trade fixture, regional grouping, no reserves. A and B each have 3 units of industrial capacity. A needs B oil and B needs A ore. C is either disconnected or an alternative supplier via physical routes. Embargo only between A/B for four cycles:

| Alternate supplier? | A output before / during | B before / during | Trade during |
|---|---|---|---:|
| No | 3.00 / 0.00 | 3.00 / 0.00 | 0.00 |
| Yes | 3.00 / 2.74 | 3.00 / 2.42 | 4.80 |

Actual game trade must carry useful reciprocal benefits, alternative routes/partners and terms. Automatic flows show mechanism possibility, not actual alliance formation. Creating a deliberate commercial specialization requiring active diplomacy is still unresolved. The dynamic games' low import dependency (often 3–6% of demand, polarized frontiers ~13%) makes this especially important: there is no proven strong commercial archetype.

## 3. Order economy — avoid both stagnation and excess capacity

Developed frontiers regularly generated 10+ unused capacity per nation/decision round despite only two orders. Suppressing all national capacity and adding upkeep to every unit reduced idle capacity but crippled openings.

First holdout (96 per variant/start), clustered geography, 4/6 actors, widths3/5:
- Cluster baseline opening standing 12.25, any war 45%, output 0.71.
- Early combined capacity multiplier .75 + blanket upkeep .4 + 3 orders, food relief and other changes: standing 5.96, any war 6%, output 0.43.
- Same candidate in developed worlds substantially reduced idle capacity: 15.05 → 6.81. This is NOT a viable general pacing solution because of opening failure.

Revised candidate: preserve first 5 units of gross construction capacity; above that .55 marginal conversion; upkeep .55 on force above initial garrison rather than every unit; food need .44 vs .52; up to 3 orders. These numbers are diagnostic. Holdout with new maps/seed range (72 per variant/start):

| Variant | Opening standing | Opening any war | Developed standing | Developed idle capacity / actor / cycle | Developed any war |
|---|---:|---:|---:|---:|---:|
| Cluster baseline | 13.13 | 39% | 33.65 | 16.04 | 100% |
| Revised pacing | 13.71 | 53% | 35.76 | 5.44 | 100% |
| Pacing + limited campaigns + persistent progress | 13.77 | 50% | 37.14 | 5.67 | 94% |
| Pacing + mixed policy + limited/persistent | 12.56 | 53% | 36.56 | 5.35 | 97% |

Improvement in both opening viability and developed idle capacity, still substantial unused capacity. Additional order slots or diminishing conversion are possible knobs, not a reason to add more clicks. A better final design might let a single order allocate a larger investment. The revised candidate combines multiple changes; separate curve-only and marginal-upkeep rows are in the results. This is not evidence of a unique optimum.

## 4. War must be profitable enough to consider, not just possible

War sweep compared each configured game with an otherwise identical no-offense reference. Other decisions adapt endogenously. In original developed-world baseline, initiators averaged about -5 standing relative to their paired peaceful reference, and high aggression increased battle count but made losses larger. Forcing aggressive behavior is not an answer. Many types of war cannot be profitable in the short run. The global economy also shrinks with war, including trade spillovers.

Selective campaign heuristic evaluates expected return/remaining horizon, stops after repeated failures or completed capture, and persistent progress carries a successful breach through continued assaults (rather than requiring uninterrupted success). Both are coarse placeholders for real campaign goals and choices; a defender can still disrupt continuity. Faster integration was also compared; it improved some successful acquisitions but could produce conquest snowball in a fuller system.

Pacing holdout: developed worlds, 72 per variant. Conditional delta means first average participants of that type within each relevant game, then average those games; no zero-fill.

| Variant | Games with attack | Games with capture | Initiator delta vs peace | Capturer delta vs peace |
|---|---:|---:|---:|---:|
| Cluster baseline | 72 | 42 | -4.66 | -1.59 |
| Pacing | 72 | 54 | -2.97 | +1.10 |
| Pacing + limited/persistent | 68 | 24 | -2.04 | +4.16 |
| Pacing + mixed limited/persistent | 70 | 47 | -2.25 | +0.58 |

Capturers chose fortunate/successful outcomes, not a randomly assigned group: **not a causal estimate of choosing conquest or proof of positive expected value**. Nevertheless, the distinction between failed/pointless fighting and successful limited acquisition is encouraging. Initiation is still negative on average, and opening capturer gains are not reliable (only 7 capture games in limited/persistent holdout, mean -1.38). War needs genuine objectives, risk-taking, negotiated stopping conditions and relative standings rather than just cheaper assaults.

### Trace example: actual six-nation regional holdout

Seed 11000, corridor, width3, occupied frontier, revised pacing/limited/persistent. Nation index 4 (zero-based) had ore shortages over two units and prepared/attacked site23 in cycles4–7. It succeeded, failed, then succeeded again, capturing site23 in cycle7. Later it encountered oil shortages (2.05 at cycle14) and prepared against site21, with oil geology 3.94. It captured that site cycle16. Its final delivered oil shortage fell to 0.12, powered output increased from 5.64 (cycle17) to 8.52 (cycle18), and standing ended 36.96 versus its own peaceful-reference 34.06. It won. Former owner index3 ended 9.92 versus peace 34.66. Other wars and unrelated investments changed too; this is an illustrative trace, not an isolated causal effect of capturing either site or proof of an optimal war. Trace chosen as middle regional successful-capture case by capturer delta in this small holdout, not max result.

### Strategic triangle still fails

Mirrored two-player policy matchups (64 per start/model/pair). The policies are greedy heuristics, not optimal play, and "cautious" is only a proxy for active defense. Revised pacing (limited/persistent):

| Intended winner | Opening win share | Developed-frontier win share |
|---|---:|---:|
| Cautious defense over hawk | 61% | 33% |
| Greed over cautious | 47% | 48% |
| Hawk over greed | 38% | 66% |

A robust triangle is not yet present. Complete public knowledge, immediate local guard/fortification response, simple force concentration and the absence of decisive maneuver/alternative objectives all limit interpretation. Do NOT claim that variable endgame timing fixes this. The next tactical work must explicitly vary defense commitment, incomplete information, mobile pressure and payoff of alternate objectives in curated scenarios. Distinguish economic greed from merely a low aggression weight.

## 5. Industrial specialization instead of a universal recipe

Final sweep (630 games, 45 opening/45 frontier per policy across arch/topology) lets player heuristics choose installed industrial recipes, all with comparable output but different inputs: standard oil .68/ore .90; heavy oil .30/ore 1.25; motor oil 1.05/ore .46; agro food 1.15/oil .35/ore .22. Abstract game quantities; not historical engineering recipes. Existing starting plants standard. New builds choose based on local supply/shortfall; no instant conversion between installed recipes. Greedy partial dispatch, civilian food priority, real input balance.

| Developed variant | Output | Utilization | Trade | Final standing |
|---|---:|---:|---:|---:|
| Single recipe | 5.65 | 64% | 0.82 | 30.97 |
| Adaptive, two industrial variants | 6.30 | 68% | 0.74 | 32.60 |
| Adaptive including agro | 6.73 | 70% | 0.97 | 34.53 |
| Single, closed trade | 4.77 | 66% | 0.00 | 28.27 |
| Adaptive, closed trade | 5.98 | 72% | 0.00 | 31.69 |
| Single, polarized geography | 3.90 | 52% | 1.25 | 25.19 |
| Adaptive, polarized geography | 4.86 | 59% | 1.35 | 28.29 |

Adaptive developed games averaged 3.8 out of 4 distinct newly-built recipe types; **mean per-game new-build share** standard 41%, heavy 29%, motor 12%, agro 18%. These are equal-weight averages of per-game fractions, not globally pooled factory counts. More varied recipes improve operation in this model, notably with polarized geology, while trade remains useful and may increase under specialization. However, this simultaneously expands the available actions/heuristic dispatch options; exact recipes and efficiencies are not calibrated, only that the option is interesting. Does not demonstrate distinct national economic archetypes or that 4 factory types should exist in actual UI. Additional new seeds and controlled tests required before deciding complexity. No military equipment manufacturing distinction, no deck mechanics yet.

## Limitations

- This is a hand-authored greedy allocation/decision model, not optimal agents, equilibrium, realistic economics, or human playtest. War outcomes reflect heuristic appetites, probabilistic combat and opportunity sets; no fog, strategic negotiation, true alliance commitment or card deck. All actions are fictional game mechanics. 
- Developed frontiers are pre-seeded and have no natural path from an opening; opening expansion and territory ownership use artificial regular geography. The shock fixtures are designed to isolate mechanisms; they are not representative frequency estimates. Scarcity and geography must be verified in the actual map generator.
- Coarse territory-site proxies rather than actual V6 hex placements, pooling hides intra-group cuts by design. Greedy routing prioritizes local/domestic first, fixed rotation, one foreign border, pooled capacity; can leave avoidable bottlenecks. Luxury, complex production chains, transit diplomacy, actual blockade and non-kinetic political choices are absent.
- Civilian food and morale simplified; military upkeep does not simulate detailed equipment replacement. Taxes and limited procurement do not constitute a full treasury system. Reserves are automatically filled from leftovers or retained export surplus, not actively procured. No intentional market specialization apart from economic investments.
- Several stages share seeds/configs; no statistical significance or inference of human behavior. Later additions preserve earlier defaults (extra output keys in regenerated CSVs); prior raw rows archived compactly, not claimed independent. More tests alone don't establish design quality.
- Partial/binary utilization, active standings, recipe and order weights, resource rates and campaign success are arbitrary diagnostics. Aim to discover robust mechanisms, not calibrate final numbers from this run.

## Reproduce

From this folder, Python 3.10+ standard library:

```sh
python -m unittest -v test_engine
python controlled.py
python strategic.py
python sweep.py --stage core --seeds 10 --offset 0
python sweep.py --stage economy --seeds 6 --offset 100
python sweep.py --stage war --seeds 6 --offset 1000
python sweep.py --stage shock --seeds 6 --offset 2000
python sweep.py --stage shock-cluster --seeds 5 --offset 2000
python sweep.py --stage shock-targeted --seeds 5 --offset 2000
python sweep.py --stage design --seeds 5 --offset 3000
python sweep.py --stage holdout --seeds 4 --offset 5000
python sweep.py --stage pacing --seeds 5 --offset 7000
python sweep.py --stage pacing-holdout --seeds 3 --offset 11000
python sweep.py --stage recipes --seeds 5 --offset 13000
python report.py
```

Compact CSVs are committed. Complete raw outputs and fine-grained summaries regenerate from scripts; exact key sets include experimental modifiers introduced later. See example trace reproduction:
```python
from engine import *
c=Rules(arch="regional",actors=6,width=3,topology="corridor",seed=11000,frontier=True,concentration=.6,industry_cluster=True,curve=.55,upkeep=.55,mobilized_only=True,order_slots=3,food_need=.44,campaign="limited",breach_rule="persistent")
a=simulate(c,trace=True)
b=simulate(replace(c,war=False),trace=True)
```
