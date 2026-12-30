# Finalist cross-system exploration — V6
Parent 93d14b58976fa4193af8c06c2e0211f84ab33003.
Research only; four finalists (G, V, contextual fresh+hold with two contracts,
open commissioning), none/ordinary controls, additional ablations.
No Godot or parent engine changes.

## Experiments
990 recorded integrated executions, correlated synthetic trials:
- Core 108: 6 modes x 3 seeds 201–203 x developed/corridor/import x
  inherited/physical forecast, fixed 22 rounds.
- Replay 144: four finalists x seeds 211–212 x corridor/import x 3 salts
  x 3 single-seat priorities (balanced, security, commerce); all actors' offer
  RNGs vary with salt, not capability RNG or physical seeds.
- Stress 108: 6 modes x seeds 221–223 x corridor/import x none/cut/damage,
  fixed; actor0 R9–14 external route cut or R9 industrial damage.
- Mixed 72: six finalist pairings x seeds 231–233 x corridor/import x both
  seat allocations; live crisis to 26 rounds, not teams (all actors FFA).
- Terms 45: five modes x seeds 241–243 x three maps.
- Wide 24: six modes x seeds 251–252 x 6-actor maritime and 8-actor
  continental developed, live crisis.
- Case 24: four finalists x two maps x three priorities seed 261;
  actual checkpoints, not full human agents.
- Binding 72: six modes x seeds 281–283 x fuel/island_fuel x two forecasts.
- Binding shock 48: four finalists x seeds 291–292 x fuel/island_fuel x
  none/cut/damage.
- Sensitivity 64: four finalists x seeds 311–312 x fuel/island_fuel x
  physical/patient/cheap/strong.
- Catalogue 72: four finalists x seeds 321–323 x corridor/fuel x full,
  legacy-only and specialist-facility-only.
- Focal replay 144: four finalists x seeds 341–342 x fuel/island_fuel
  x 3 offer salts ONLY actor0 x 3 actor0 priorities.
- Deck ablation 48: eight modes x seeds 351–353 x fuel/corridor.
- 17 same-opening first-order interventions, seed 333/fuel, one national
  order slot. 17/17 realized, other rounds and opponents automatic.
Independent of these, 297 non-mutating actual-economy shadow probes,
15 binding shadow pairs, 10 depot outcomes and 10 paid-capacity kit
outcomes. Total 332 probe records (15 rows each paired); not campaign counts.

All datasets archived; case snapshots and decision choices/outcomes
preserved. Reproduce:
    python prototypes/v6_finalists/finalists.py core
    # stages: replay stress mixed terms wide case binding binding_shock
    # sensitivity catalogue focal_replay deck_ablation
    python prototypes/v6_finalists/shadow.py
    python prototypes/v6_finalists/binding_probes.py
    python prototypes/v6_finalists/decision.py inspect 333 fuel
    python prototypes/v6_finalists/decision.py run prototypes/v6_finalists/decision_choices.json
    python prototypes/v6_finalists/analyze.py
    python prototypes/v6_finalists/test_finalists.py
Actor-level raw csv.gz, plain summaries; analyze accepts zipped or raw CSV.
Older cohorts omit the hold_rate/swaps diagnostic columns added for
deck_ablation. Some repeated case runs corrected temporary labels on R&D;
not counted twice. This is not an optimal-player or human playtest.

## Main finding: actual service value, not access architecture, is the bottleneck
Same 9 starts/mode with same composition logistics and trimmed catalogue.
Physical predictor uses current post-logistics economy, not hidden future
orders. Estimates useful production (shortfall/import/reserve replacement/
reachable demand), used freight on constrained edges, likely manufacture and
storage pressure; finite discounted horizon, upkeep. Legacy inherited
project valuation compared with all identical rules. Not full marginal solver;
standalone service and package anchor valued separately, delay accounted
approximately. A conservative forecast, not a ground truth estimator.

| Mode | Standing inherited -> physical | Installations/nation inherited -> physical | Physical readiness | Physical oil shortage |
|---|---:|---:|---:|---:|
| None | 32.70 -> 32.70 | 0 -> 0 | 3.55 | .632 |
| Ordinary | 32.58 -> 33.47 | 12.61 -> .64 | 3.48 | .614 |
| G | 32.30 -> 33.09 | .83 -> 0 | 3.47 | .539 |
| V | 32.09 -> 33.54 | 3.53 -> .03 | 3.46 | .503 |
| Hold | 32.34 -> 32.88 | 1.64 -> .03 | 3.25 | .504 |
| Open | 32.66 -> 33.47 | 7.19 -> .28 | 3.42 | .517 |

Not evidence never to build assets: actual supplied raw or kit services
may justify future value, and valuation is a proxy. However the strong
prior uptake was not robust. No standing collapse. Mean capture and battle
counts remain comparable; e.g. core physical G 1.14/5.78, V 1.19/5.42,
hold 1.25/5.50, open 1.31/5.47, none 1.28/5.33. Actor-level counts,
not equal-role wins. A facility being used, existing, or producing raw stock
does not prove it changed a binding strategic constraint.

Binding fuel starts sharply lower output (2.6–3.0 vs 5.8–6.1),
higher oil shortage (1.17–1.58 vs .50–.63) and lower equipment fill
(~.72–.75 vs .90). Costs and catalogue unchanged. Physical results:
| Mode | Standing | Oil shortfall | Equipment fill | Readiness | Installations |
|---|---:|---:|---:|---:|---:|
| None | 20.02 | 1.576 | .719 | 2.74 | 0 |
| Ordinary | 19.57 | 1.530 | .747 | 2.89 | .96 |
| G | 20.24 | 1.333 | .723 | 2.90 | 0 |
| V | 21.03 | 1.204 | .745 | 2.89 | .04 |
| Hold | 21.43 | 1.298 | .731 | 3.05 | .04 |
| Open | 21.32 | 1.172 | .737 | 2.90 | .46 |

Strongest evidence for specialization here is material shortage relief
rather than raw standing. Yet facilities barely contribute; reusable recipes
and alternative scopes are the likely useful concepts, confirmed only
partially by catalogue ablation. Some low-oil nations can rationally choose
heavy/bioprocess rather than more oil wells. The controls aren't identical
since the ordinary mode has no new R&D, lower contracting prices and
foundation flexibility; don't treat as clean effect of an open catalogue.

Patient vs cheaper vs stronger (4 fresh fuel starts/mode):
| Mode | Physical installs | Patient installs | Cheap installs | Strong installs |
|---|---:|---:|---:|---:|
| G | 0 | 0 | 0 | 0 |
| V | .06 | .25 | .25 | .31 |
| Hold | 0 | .19 | .19 | .12 |
| Open | .12 | .44 | .69 | 1.00 |
Patient changes the discount horizon and domestic substitution proxy,
cheap/strong vary distinct parameters under patient. Open scores
19.17/19.83/19.39/19.30; no simple universal optimum.
Project payback parameters alone do not restore widespread facility value.
Consider changing scope and effect, not piling on percentage bonuses.
Current forecast excludes some future strategic value (stored contingency,
future export opportunities, planned manufacturing), while old forecast
overvalues generic facility plus bundle. Neither is true rational valuation.

## Actual physical causality, independent of policy
297 opening probes comparing identical ordinary anchor with temporary
feature. No one-checkpoint shortage relief across those selected strongest
per-design examples despite small extraction and storage changes. Those
maps often already satisfy local demand; some forecast quantities were zero.
They expose prevalence/forecast limits, not structural impossibility.
15 deliberately binding shadow pairs:
| Feature | Marginal measured effect (5 seeds each) |
|---|---|
| Drilling | +.180 real oil production, -.180 oil shortage, +.265 powered industry |
| Rail terminal | +.143 actual freight, -.143 oil shortage, +.190 power |
| Port terminal | +.083 freight/import, -.067 oil shortage; no power gain in this case |
| Fully cut edge | rail and port add 0 freight and 0 power in all 10 pairs |
Depot, 5 paired cases: mean prior oil retained 1.732 -> 2.617; next
checkpoint after extraction shutdown shortage 4.304 -> 3.554, powered
industry 1.135 -> 2.131. Paid operation is still required in campaigns;
fixture hypothetically operates depot to isolate storage/release.
Equipment assembly at same powered plant and exactly one paid unit of
capacity: .714 -> .952 arms units, +33%, equivalent throughput 4.8.
Same paid capacity, not new capacity or free kits; uses real manufacturing
planner. Does not prove payback of facility cost.
These validate why a physical service can matter. Do not infer frequency
or win benefit from designed binding fixtures.

## Replay: deliberate priorities vs offer luck
Focal replay varies actor0's offer stream only (all physical/capability
states and opponents' offer streams shared). For each mode, 36 correlated
paired comparisons per cause at four fuel-map starts. Order TV normalized
by count of selected action identity (kind/item/site, all checkpoints), not
turn-order edit distance. Recipe TV on final output; asset TV with exactly
one zero vector = 1, two zero = 0. Territory Jaccard distance for final
owned-site sets. Priority changes security vs commerce vs default to
existing ordinary and specialist values at one player, not game rules.
| Mode | Order TV priority / salt | Recipe TV priority / salt | Territory distance priority / salt | Standing swing priority / salt |
|---|---:|---:|---:|---:|
| G | .586 / 0 | .546 / 0 | .288 / 0 | 3.79 / 0 |
| V | .555 / .355 | .357 / .231 | .240 / .131 | 5.34 / 3.27 |
| Hold | .542 / .365 | .437 / .359 | .234 / .100 | 4.78 / 3.14 |
| Open | .506 / 0 | .311 / 0 | .142 / 0 | 4.88 / 0 |

Opponents (only actor0 priorities or RNG changed) also diverge:
order TV priority G .268, V .282, hold .268, open .282.
With salt-only V .214, hold .244. Score swings among rivals due to
priorities 3.39/2.62/2.41/3.15. This is evidence that the shared system
responds to player choices; not proof of diplomatic depth or human skill.
G deterministic on offer perturbation, but strongest recipe divergence
under changed priorities in this sample. Open similarly unaffected by salt.
V/hold introduce some additional stochastic rerouting; lower recipe/territory
variation from salt than policy. Additional randomness isn't worthless,
but its effect doesn't tell us if player welcomed it. Asset TV mostly zero
under conservative forecasts; avoid arguing the replay value comes from
physical installations themselves. Full multi-actor salt replay likewise
priority order TV .39–.49 vs chance .26 (V) and .40 (hold); chance moves
opponents too. All pairs correlated.

## Mixed seats, wider FFA, crisis and disruptions
Six paired map/seed comparisons per architecture pairing, live crisis,
2 swaps each; no team behavior or forced side cooperation.
V over open +1.65 standing (5/6 positive), over G +1.18 (5/6),
V vs hold +.02 (3/6); hold vs G +1.07 (3/6); open vs G +.26 (3/6);
open vs hold +.44 (3/6). Reverses open advantage from previous study;
no stable architecture winner. More credible composition/supply and
forecast/geography are all changed between historic cohorts, so don't
attribute reversal to one variable. None/ordinary remained competitive
in core and wide six/eight actor samples (two fresh starts/map).
Wide standing G25.35,V26.15,hold26.95,open27.09,none26.96,ordinary27.60;
all short run, not mature 8-player empirical balance.

Six paired core stress scenarios/mode, actor0: damage shock mid-power
loss G -3.07, V -2.92, hold -2.80, open -3.08; final score loss
G -8.87,V -7.48,hold -4.54,open -5.05. Route cut impacts smaller and
variable, no clear adaptation winner; in binding maps mid-power loss
from damage often much smaller due to already low industrial output.
Pre-shock scores match exactly. This verifies physical vulnerability,
not unique architecture counterplay. Route cut retains alternate paths;
import scenario isn't a full blockade or real island geometry.

## Deck and catalogue ablation
Same six fresh fuel/corridor starts/mode:
| Architecture | Standing | Readiness | Installs | Temp near-best phase | Hold/swaps per phase |
|---|---:|---:|---:|---:|---:|
| G | 26.95 | 2.80 | 0 | — | — |
| V mutable | 27.80 | 2.63 | .083 | 30.8% | .250 swaps |
| V one opening exchange | 26.89 | 2.69 | .042 | 24.8% | .042 swaps |
| Fresh 3 + carry | 27.86 | 2.77 | .458 | 26.8% | no exchanges |
| Hold + terms | 28.41 | 2.84 | .167 | 12.3% | .379 holds |
| Fresh + terms | 26.94 | 2.77 | .125 | 11.3% | no holds |
| Brief hold no terms | 26.89 | 2.89 | .083 | 11.9% | .397 holds |
| Open | 27.49 | 2.78 | .583 | 46.0% | — |

Fresh3 vs V: similar standing/readiness and slightly lower near-best
frequency, greater installations; no evidence that keeping a persistent
portfolio is required. V has more near-best alternatives with mutable vs
locked, but context heuristic automatically exchanges; player choice of
draft still unproven. Hold improves small-cohort results relative to fresh,
separate earlier 9-start terms ablation found 30.64 with terms vs 30.56
without. Weak evidence for two general terms, preserve weak role for
specific tactical price/timing choices only. Temporary near-best = inherited
individually affordable proxy, not joint planning optimality or fun.
Open menu cost real: 36.7 distinct kind/item menu groups vs V 27.3, hold
26.2, G 25.6 in deck ablation; individual option+site rows 286 vs 152/174/132.
A project-first interface and local grouped suggestions might mitigate this;
not measured cognitive load.

Catalogue ablation on 6 fresh corridor/fuel starts: with legacy modes only
G score30.99 vs full30.99, V32.02 vs31.77, hold30.71 vs32.07, open31.59
vs34.00. Facility-only G30.44 with no acquisitions, V31.04/.92 installs,
hold32.28/.58, open30.96/1.21. Facility-only deliberately retains three
starting processes; excludes higher scope and alternative recipes.
Mixed performance and small cohort; no blanket cut of physical facilities.
But G's facility research is negligible under physical forecast, and
legacy methods alone preserve viable gameplay. Separate physical scope,
recipe substitutions, and facility features in future UI and valuation.

## Human-readable same-opening decision case
Seed333 fuel map: actor0 public oil shortage 1.362, ore/food shortage zero,
powered industry3.997. Rich fuel seam site32 geology1.44 extraction .60;
capital33 factories2 and geology.13. Cheap known heavy process consumes
oil .30 and ore1.25 vs standard .68/.90; precision .12/1.20 + .15 food;
bioprocess .12/.26 +1.40 food. Thus solve shortage via supply, freight,
demand substitution, or future knowledge; not just drawing a stronger card.
V draws Bioprocess, Mining complex, Ore beneficiation; fresh hold
Bioprocess. Open includes precision and drilling; G can directly research
them, no luck needed. Compare exactly one legal first national order,
military and later plans automatic (17/17 selected). Not complete human
decisions. Costs from visible individually feasible menu.
| Mode/selected R1 order | Funding cost / cash / rounds | Mean power R1–6 | Mean power R7–14 | Final standing | Mean readiness |
|---|---|---:|---:|---:|---:|
| G ordinary oil at32 | 2.30 /1/1 | 4.21 |3.72|14.86|2.02|
| G heavy retrofit at33 |2.30/.65/2|4.05|3.43|20.24|1.99|
| G research precision |2.40/.70/2|3.72|4.15|17.45|1.98|
| V commissioned bioprocess |2.576/.8125/2|4.21|3.90|18.71|1.93|
| Hold same bioprocess |2.576/.8125/2|4.21|4.47|26.66|1.80|
| Open ordinary oil |2.30/1/1|4.21|4.47|18.03|1.89|
| Open precision retrofit |2.576/.8125/2|4.14|4.79|24.60|1.73|
| Open drilling+extraction32 |5.936/2.375/2|4.48|4.45|19.00|1.91|
| Open terminal+link30 |5.936/2.3125/2|3.72|4.13|27.30|1.76|
| Open direct precision R&D |2.40/.70/2|3.72|4.37|28.05|1.93|

This case shows real opportunity costs and eventual counterplay. No single
order maximizes all outcomes, subsequent choices/opponents diverge (e.g.
same bioprocess, different final standings). Same early outcome does not
establish predictable late advantage. Open's option richness is useful but
broad, V/hold give an interesting route to an alternative food-based
industry. G has meaningful agency without RNG. Open precision vs direct
learning vs drilling are genuinely different immediate vs future constraints.
Case intentionally one slot, so do not mistake for normal queue or optimal
decision. Existing simulation lacks individual equipment depletion and estate
control interactions; readiness and casualties are aggregate.

## Design decisions
RETAIN persistent physical state, known reusable knowledge, ordinary direct
orders, tangible materials and route access, conditional process methods.
REFINE open commissioning and directed R&D as minimal finalists; V and
fresh hold remain plausible uncertainty mechanisms, but require actual
player tailoring/commitment evidence. No winner from current mixed samples.
REFINE reserve/freight/extraction toward physically binding service and
military-geographic objectives. Use specific resource and route forecasts.
The controlled service effects are real but typical return at present price
and prevalence is not compelling. Don't add catalogue content. Equipment
cost reducers have real efficiency but often tiny payoff; test equivalent
physical scope/process or utilization instead of stacking discounts.
DEFER persistent portfolio editing. Fresh3 with carry is serious comparator
to V (and mostly matches its outcomes). Do not add mandatory draw management.
DEFER price-only generic terms unless they open a genuine tradeoff. Test
a small, project-first opportunity list, no surprise permission for base
maintenance.
UNRESOLVED: whether opportunity cards enhance player delight through
recognizable surprises vs impose friction; human tests needed. Test directly
on shared physical position with a small number of relevant choices, opponent
counterplay, next-turn feedback and optional skip. Avoid relying on modeled
score or policy near-best proxies. Next model national route and equipment
commitment through actual demand; design narrower but meaningful alternative
methods (fuel substitution, location-specific works/arms, reserve strategies,
commercial access). Then test humans or permitted checkpoint-based decision
players before production.

## Verification
7 focused new tests passed: paid kit efficiency, actual extraction, cut
counterplay, depot after shutdown, shadow restoration, deterministic control,
geology conservation and catalogue restriction. Parent checkpoint's 30
regressions passed and no parent source changed. All campaigns assert capacity,
manufactured stock, underlying commodity/gold freight balance; no known
same-phase resource generation. Max residuals in archived campaigns of order
1e-14 capacity, 1e-13 stock; no exhaustive exploit proof. Decision fixtures
also assert cap/stock residuals. Some forecasts intentionally use broad
current-information proxies: no actual future forecasting validation,
cash trajectories/reserve orders and military joint affordability not
optimally planned. When comparing natural and engineered geography use paired
shock deltas, not unpaired prevalence. No full command/politics/alliance abuse
or true 8-player volunteers tested.
