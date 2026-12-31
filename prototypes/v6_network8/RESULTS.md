# Iteration 8: preparedness and starter-catalogue decision
200 completed campaigns: 104 fresh matched main, 48 disruption,
24 policy intervention, 24 catalogue structure (12 core, 12 public).
Nine regression tests passed (six focused, one full 176-row evidence,
two catalogue/manifest). Maximum capacity/equipment/roster residual
in first 176 1.27e-13; all 200 <1e-6 and market cash conserved.
Exact parity of M control with iteration7 game on seed 801.
No production code modified. No claim of actual human play.

## 1. Fresh architecture comparison
Common-horizon means across four matched maps per A/B, against R fixed:
| Rules | power | readiness % points | trade units/check | stock/nation | winners changed |
|---|---:|---:|---:|---:|---:|
| A-L | -.037 | +.71 | +.053 | +.158 | 1/4 |
| B-L | -.078 | +.52 | -.021 | +.016 | 1/4 |
| A-M | +.240 | -5.08 | +.469 | -1.490 | 2/4 |
| B-M | +.248 | -4.29 | +.156 | -1.390 | 1/4 |
| A-N | +.264 | -6.13 | +.368 | -1.492 | 3/4 |
| B-N | +.286 | -4.24 | +.153 | -1.344 | 0/4 |
Loop7's power/readiness contrast replicated; trade direction did not
(M/N higher than R on new maps and fixed policy). Do not assert that
geographical granularity necessarily reduces commerce. Same number of
physical objects but different pooling, route capacity and recipe grouping.
Native A/B retain different final crisis, standing and maintenance.
No causal attribution to any one mechanism within A/B.

## 2. Procurement vs stock ordering
Means pooled 8 pairs per cell (4 maps x A/B), relative own architecture
control on common horizon; absolute readiness in percentage points.
|model|overlay|power|readiness pp|trade|stock|paid reserve delivered/due|
|---|---|---:|---:|---:|---:|---:|
|L|depot|+.030|-0.28|+.117|+.117|11.62/35.15|
|L|stock|-.098|-0.90|-.812|-.232|—|
|L|both|+.001|-0.94|-.710|-.333|11.53/17.70|
|M|depot|+.023|-0.84|-.024|+.108|27.29/38.54|
|M|stock|-.042|-1.48|-.494|-.138|—|
|M|both|-.023|-1.14|-.396|-.046|25.80/35.40|
|N|depot|-.025|-0.41|-.395|+.128|24.87/38.69|
|N|stock|-.079|-0.51|-.325|-.162|—|
|N|both|-.093|-0.83|-.462|-.056|26.99/38.90|
Depot/both 48 normal games: 182 signed reserve terms, 128.10/204.38
units delivered against nominal checkpoint commitments, 34 campaigns
with actual volume, 36 with any terms. No automatic guarantee. Nominal
includes phases where storage filled or seller/route/cash constrained.
Reserve orders preserve ordinary demand, but signed reserve purchases may
substitute for ordinary firm proposals and cash/freight opportunity costs.
Commercial carrier partner counting remains inherited approximation.
Stock-first makes existing stocks serve immediate consumption before
foreign purchase. Less commerce, generally lower stocks and readiness,
not a compelling universal default. Explicit selective stock-priority is
an untested future option only if clear player need emerges.

## 3. Disruption (not a scripted crisis rule)
Cut the most exposed importer, measured before R17, for R17–19.
Same-trajectory shock mean power loss vs its own intact path:
L control -.974, depot -.984; M control -.426, depot -.814;
N control -.845, depot -.438. Targets/exposure can change between
variants; cannot interpret these as causal rankings. Restrict to same
target: L depot attenuation -.010 (4), M -.389 (4), N +.485 (3), the
N mean entirely driven by one case (+1.456). No robust protection.
Stock-first is not reliably better on same-target subset either.
Import cut is complete during three checkpoints for exposed targets.
Existing prior stocks, domestic input substitution, military readiness
and post-cut actions interact. Different trajectories cannot prove
why recovery occurred. Test actual stock placement and alternative routes
in human scenarios, not guarantee independent resilience.

## 4. Supply and infrastructure
Raw-fuel readiness <.99 among military fuel-consuming group checkpoints:
R 441/1467, L 428/1443, M 527/1659, N 532/1643. Of these, respectively
31/25/23/22 had >.1 oil stored in a different owned economic group at
checkpoint end. Storage elsewhere is indicative, not proof of usable
delivery or causal blockade: handling limits and actual domestic use
also matter. Most shortages do NOT coexist with substantial remote
end stock; do not simply bypass geography to solve readiness.
Policy uplift on paid plans/warehouses/links (same depot opening pairs):
L power -.129, readiness +.06 pp, stock +.772, 99 vs 92 link orders;
M +.129, +.89 pp, stock -.136, 76 vs 92 links;
N +.121, +1.39 pp, stock +.036, 75 vs 93 links.
More links not always better. This is policy, not a new rule or advice.
N compacts 3 vs 5, restrictions 10 vs 14 in four; L compacts 1 vs 7.
Stress response inconsistent. No universal infrastructure premium.

## 5. Acquisition architecture: important structural failure
Across first 176 games, ZERO facility physical starts and ZERO facility
research selections, despite many eligible offers. Existing catalogue
native 22 designs (not 24; prior bureau/institute removals retained).
Both Core and Public Engineering remove the nine facility designs from
contextual offers; Public makes the nine already eligible knowledge IDs
available at setup, but still charges all work/cash/time/maintenance.
Same 12 openings as normal depot. 
| |native|Core|Public|
|---|---:|---:|---:|
|offer appearances (incl carried)|1273|1261|1241|
|contextual paid selections|36|65|73|
|facility paid selections|0|0|4|
|captures|19|19|19|
|bound compacts|18|12|11|
|link orders|277|313|331|
|reserve deliveries|20.04|14.65|18.25|
Core increases contextual selections ~81%, Public ~103%, without a
new reward. Public four facility starts were identical drilling+oil
bundles, maritime 803, same actor/site/round under M/N and A/B;
not four independent discoveries. No confirmed completion metric in
these rows, only actual paid project selections. Neither demonstrates
the entire facility layer merits its complexity. Core viable simplest
teaching baseline; Public optional challenger, specifically deep
extraction evidence merits isolated targeted human evaluation. No
default advance for the other eight facilities until incremental
benefit vs ordinary works shown. This is not proof that no human
would use a facility; existing forecast and acquisition policy matter.
Small matched maps, correlated observations, offer realization dependent
on plan and RNG; not statistical proof of engagement or enjoyment.
Starter manifest exports all prior design IDs, precise recipe inputs,
facility base quotes and prerequisites, common formations; statuses clear.

## 6. Recommended package
Advance A-L/B-L (open commercial), A-M/B-M (geography default
challengers), A-N/B-N (same geography + sovereign coercion). For human
alpha use Core as main recommendation, but reserve contracts optional
experiment, not mandatory and not validated together with every
Core/no-depot variant. Preserve trade-first default. Test selective
export control only within N. No new score track for transit/stock/war.
Test human choices, particularly local physical bottlenecks,
agreement counterplay, worthwhile infrastructure, final-crisis autonomy,
and contextual surprise versus planned development. No human fun claim,
no 18-nation final population, no production port.
