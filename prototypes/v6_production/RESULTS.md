# V6 tangible production and dud-turn experiments

## Reproduction
`python prototypes/v6_production/sweep.py --stage all` (592 core, 300 variants, 104 matched oil shock, 78 extended, 156 fresh-map holdout = 1,230 campaigns).
`python prototypes/v6_production/routes.py` (136 physical redistribution/market trials).
`python prototypes/v6_production/dud.py` (224 poor-vs-normal industrial opening tests).
`python prototypes/v6_production/foundation.py` (64 poor opening foundation trials).
`python prototypes/v6_production/foundation_holdout.py` (96 normal/poor new-seed developed/maritime).
`python prototypes/v6_production/dual.py` (96 focused dual/stock/split fresh seeds). Total 1,846 campaigns. Raw CSV gzip, grouped CSVs alongside. Correlated matched trials, not independent human decisions. Fixed 26 checkpoints except 50-turn tests; no crisis-trigger evaluation in this lab. Different map sizes 2/3/4/6. All strategies simulated by heuristic AI. Reference gross capacity, cost, scoring, supply, combat kept; production flow models reallocate part of existing upkeep. Score comparisons against none are partly influenced by maintenance readiness effects, not solely stock design.

## Core overview
144 runs per output design across A2/C2/G and generic/elastic/40%-typed, plus 16 original no-card baselines. Mean per campaign.

| model | score | realized power | operational strength | dud | idle | pre-buffer idle | manufacturing spend share |
|---|---:|---:|---:|---:|---:|---:|---:|
| direct (card-enabled) |29.60|5.59|2.90|6.34%|25.93%|25.93%|0|
| flow |29.64|5.59|2.80|5.94%|25.93%|25.93%|0|
| universal stock |30.12|5.70|2.86|5.28%|22.09%|30.12%|8.03%|
| split stock |30.10|5.69|2.73|5.69%|21.60%|30.38%|8.79%|
| original no-card |31.22|5.86|3.09|n/a|27%|27%|0|

Averaged actual stored output consumed by deadline (excluding direct production consumed immediately): universal 91.77%, split 81.31%. Combined stock + direct output utilization 93.38%, 85.45%. Compute stored utilization per campaign as (stock_produced × nation-turns - final stock/nation × actors - loss × nation-turns) / (stock_produced × nation-turns). Final inventory and loss are not useful consumption. Buffer spends 8–9% gross but idle only falls 4 pp vs direct, in part because credit decreases later capacity cost; do not equate buffer spend with net extra utilization. Stock gives real future work, not free capacity. More industry detail not inherently better: split readiness and stock utilization lower while standing nearly equal. No-card standing still stronger on many conditions. The stock layer is worth evaluating for strategic options, not raw optimization win.

Refinement (6 runs/mode): A2 elastic stock dud .023; contextual exchange .017 pre, .013 after; 5-card hand .013. On rigid typed A2 split exchange .203->.083, general stock .155->.059, but idle .376/.338 and operational 2.22/2.39. Larger stock buffer increases production but lower utilization or mixed outcomes. 15% deliberate priority for stock changes little or reduces standings in some variants; don't mandate stock allocation. Optional civilian provisioning was used sparsely (.01–.02/nation-turn), negligible macro effect; defer extra currency. Explicit maintenance off comparator shows stock-only credit can work without new upkeep friction.

## Dud turn stress and recovery
Eight poor opening cases/mode; remove actor 0 operating factories, retain population, territory, natural inputs and default basic actions. Other actors use same architecture. No gifted capacity or stocks. No specialist affordable before plan (not equal to turn without action). Hard 80%-typed capacity is stress, elastic partly typed with conversion.

| disadvantaged actor | dud after | score | early output | idle |
|---|---:|---:|---:|---:|
| A2 hard no stocks |77%|17.00|.28|39.4%|
| A2 hard universal stock |74%|17.46|.30|37.7%|
| A2 hard stock exchange |70%|17.09|.30|37.7%|
| A2 hard stock hand5 |73.5%|16.84|.30|37.3%|
| A2 elastic stock |29%|30.55|1.91|37.2%|
| A2 elastic stock exchange |29.5%|31.98|1.91|35.9%|
| A2 elastic stock hand5 |29%|33.31|1.91|37.6%|
| G elastic stock |29%|30.58|1.92|40.0%|

Hand fixes do not create physically useful infrastructure. Many "duds" still have ordinary actions: A2 elastic no project selected .04, all idle >90% .04; G elastic .055. No project selected proxy counts current new/direct/completing projects, not existing installments or manufacturing. Capacity can remain unused while real physical demand is small.

Foundation fallback matched tests:
| disadvantaged actor | dud original -> foundation | early output orig -> foundation | standing orig -> foundation |
|---|---:|---:|---:|
| A2 hard stock |74 -> 27.5%|.297 -> 2.109|17.46 -> 34.27|
| G hard stock |70 -> 28.5%|.297 -> 2.109|18.66 -> 35.91|
| A2 elastic stock |29 -> 18%|1.906 -> 2.078|30.55 -> 35.56|
| G elastic stock |29 -> 18%|1.922 -> 2.078|30.58 -> 34.88|

Fresh 6 poor cases per mode (developed/maritime seeds 10–12) A2 hard .720 -> .307 duds, first-eight output .188 -> 2.021; G hard .687 -> .293, output .229 -> 2.021; A2 elastic .373 -> .227, output 1.676 -> 1.979; G elastic .367 -> .220, output 1.678 -> 1.979. Normal openings also improve or stay close; foundation is not only artificial aid for deprived actor. This is the clearest result. The effect reflects removing a modeled hard constraint (and thus policy behavior); not calibrated 10% optimal premium. Hard typed system still not preferred; specialist eligibility may remain constrained without locking foundational development.

## Integration: physical supply, trade, shocks 
Routes: 8 cases/mode on developed and maritime maps. A2 universal stock local-only .104 routed unit-distance/nation-turn, project routing .315, route + trade .454; project stock credit .481/.492/.589; foreign kit delivery .104 for latter; G stock local .090 -> route .301 -> route+trade .452, credit .494/.517/.584, trade .092. G split .110/.285/.402, credit .533/.550/.565. Monetary transfers and actual freight consumed; no clear score dominance; maintain simple market access and finite logistics as counterplay. Route volumes small, important only in some cases. No production without real capacity. Yard construction rare (~0.1–0.2/nation across core split); not evidence of complete naval specialization.

Oil extraction shock at checkpoint 9, allow rebuild, restore prior baseline at 15; four matched seeds each. Actor0 during/recovery power A2 direct 2.37/11.23, stock 2.26/13.57, split 1.57/11.84; G direct 2.44/12.23, stock 2.58/13.57, split 2.08/14.37, split trade 2.30/14.47. Stock may buffer recovery, not immunity from industrial input scarcity. Opening conditions differ; no statistically reliable dominance. More storage isn't automatically best.

Fresh holdout 12 runs per model:
| model | score | power | operational | dud | idle |
|---|---:|---:|---:|---:|---:|
| baseline |32.18|5.91|3.10|n/a|.285|
| A2 direct |30.64|5.68|3.06|.048|.269|
| A2 stock |31.28|5.74|2.90|.034|.237|
| A2 stock exchange |31.87|5.75|2.90|.030|.230|
| A2 stock five |30.97|5.73|2.90|.029|.232|
| A2 split |31.51|5.78|2.80|.036|.218|
| C2 stock |32.34|5.72|2.84|.034|.226|
| G direct |31.51|5.79|2.97|.042|.268|
| G stock |31.50|5.81|2.93|.036|.238|
| G split |30.78|5.78|2.87|.039|.230|
| G split trade |30.80|5.80|2.90|.036|.218|

No compelling A2/C2/G winner. C2 stronger in this holdout, G and A2 viable. Default buffering reduces real idle but less military strength in some modes. Cards can contribute meaningful options without outperforming a simpler unconstrained baseline in synthetic score. Human decision quality still unknown.

## Long-horizon and invariants
78 50-turn games, including cheap fast R&D, aggressive industry. Baseline score 52.48 output11.91 peak capacity36.74; G direct 49.07/11.61/37.43, G stock 51.04/11.96/35.58, G split 52.66/12.59/40.13; A2 direct52.01/11.70/34.61, stock53.54/11.93/36.98, split53.50/12.66/39.53. No material ledger violations (maximum floating residual below 1e-10), no recursive stock or free discounts by construction. Split tends to retain more final inventory than general (G split 7.77 vs 3.16 per nation). High idle in late stage (45–51% depending on model) indicates national development slots, saturated local storage and finite real demand; not a justification for mandatory wasteful spending. Existing econ may still scale; no claim future arbitrary effects safe. Manufactured, consumed, discarded and physical stored balances independently checked.

15 added unit tests incl no free stock, bounded credit, no wrong region/product, local freight, paid output, unavailable output, coastal naval, stock capture, adaptive hand conservation, recovery, plan ledgers, upkeep reallocations, exact legacy no-output control. Full regression 227 tests including one inherited skip. 

## Intermediate inventory holdout (96 dual trials)
Fresh seeds 10–13, all 4 maps, 16 campaigns per A2/G × stock/dual/split. All use elastic wallet, foundation fallback, routed project stocks and accepted-market trade. Not comparable as pure output ablation to original holdout because those features differ; paired here.
| model | score | output | operational | dud | idle | consumed fraction (all output) | maintenance fill |
|---|---:|---:|---:|---:|---:|---:|---:|
| A2 universal |30.67|5.67|2.89|.046|.210|.935|.934|
| A2 dual |31.29|5.72|2.87|.042|.202|.897|.931|
| A2 split |31.33|5.79|2.86|.041|.205|.855|.884|
| G universal |31.09|5.73|2.77|.053|.221|.924|.924|
| G dual |31.27|5.78|2.76|.044|.215|.879|.918|
| G split |31.25|5.79|2.84|.035|.204|.857|.884|

Dual is a credible compromise, no decisive score separation. Split gives slightly more service differentiation but lower maintenance fulfillment/utilization. Universal remains strongest for efficient inventory consumption. Prefer universal as minimum viable production layer, treat separate naval equipment as a single meaningful geographically constrained specialization candidate. Do not introduce granular inventory families until specific operational effects require them.

**Recommendation:** keep foundational flexibility and finite, geographically located stockpile, preserve direct work alternatives and actual upkeep. Use optional automatic buffers bounded by useful demand; ensure clear paused/spare project display, reserve vs project priority and manual override. Retain A2 and G, C2 contender; one exchange optional, do not reward a pile of cards for being playable. Test explicit formation composition/material requirements, recruitment reinforcement, regional warehouse/port disruptions, supply priority and foreign market relationships under human-readable campaign decisions. Do not treat naval capacity solved or rare card synergy validated. No new specialized output directly earns standing.
