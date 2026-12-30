# Iteration 7 — competing full economy/territory/diplomacy architectures
Parent b5ef688. Full tested rules in RULESETS.md. No production changes.
168 completed campaigns: 96 wide/control/lean, 48 selective, 24 addressed
route stress (4 maps, 4/6/8 seats, A/B native final rules). Seven regression
tests pass across three invocations: control parity, deterministic replay
+ forecast snapshot immutability, selective group topology, paid reserve
contract priority, commodity-restricted spot not firm, 144 cohort and
24 targeted cut cohort invariants. All campaign numerical residuals
<=1.46e-13. Actual player counts: 4/6/8.
Cut pairs and adaptive policy same prefix through R16/R6 respectively.
No contextual specialist starts in G comparator. Raw traces local only,
regenerate via bundles.py, selective.py, stress.py, analyze.py; run
python -m unittest -v test_bundles after these. This is research.

## Full normal hybrid campaign results, adaptive policy
Four opening groups per model. Mean difference vs own matched R same
policy at earlier terminal checkpoint. Power & readiness per-nation
per-checkpoint (readiness fraction is local aggregate proxy, not exact
type-specific military fighting power); trade total/checkpoint.
Winner changes across 4 matched groups not evidence of fun or balance.

|Bundle|A power|B power|A trade|B trade|A readiness|B readiness|A/B winner changes|
|---|---:|---:|---:|---:|---:|---:|---:|
|L|-.008|+.005|-.001|-.047|+.002|-.002|0/1|
|H|+.233|+.244|-.328|-.442|-.039|-.040|2/2|
|S|+.256|+.266|-.307|-.379|-.039|-.040|3/3|
|M|+.249|+.291|-.087|-.232|-.058|-.059|0/0|
|N|+.295|+.308|-.171|-.247|-.057|-.060|1/1|

Groups H/S about +27 relative R, M/N +14. Mean inventories per nation
drop ~2.9 H/S, ~1.8-2.0 M/N. M/N shortages up, especially B (+.126/+.166)
and readiness down by ~6 percentage points. Higher industry does not
imply stronger navy, defense, trade or welfare. Group subdivision changes
actual market and greedy local recipe allocation, not isolated edge
capacity. Selective is less complex and maintains output gains; cannot
claim nodes alone cause power or cognitive burden. Relative to H, M
recovers +.221/+.164 trade per checkpoint, ~1.1 stock/nation, ~1%
food, and removes 13.2 groups, but readiness falls another .020.
M vs H no automatic dominance.

Normal adaptive full-game totals across A/B, eight games each,
differing durations:
|Bundle|Captures|Compact trace entries (incl refusal)|Bound compacts|Ordinary firm accepted|Paid firm volume|Special starts|Narrow restrictions|
|---|---:|---:|---:|---:|---:|---:|---:|
|R|49|93|12|143|116.26|38|0|
|L|47|73|11|149|128.03|30|0|
|H|46|135|11|156|128.21|24|0|
|S|44|148|9|147|123.68|25|13|
|M|36|90|15|133|127.69|18|0|
|N|29|89|12|126|133.26|21|22|

Narrow action was actually selected, unlike full sanction in these
normal games (zero full-sanction orders for all variants). Does not
justify deleting full sanction: limited measure more accessible but
potentially less effective. Wide corridor H/S has many attempted/refused
compacts, not more successful treaty seals. L has most nearly unchanged
material/force performance; opportunity for trading nation, no proven
dominance. M/N shift military capture totals and temporary offers lower:
could be a genuine alternative of national priorities, or undesirable
sensitivities to existing policy. Need fresh asymmetry holdouts.
Pure G 24 matched campaigns, four/bundle: winner changes relative to A
hybrid R/L/H/S/M/N 1/0/3/1/0/1. M industrial delta G-hybrid -.015,
N +.007 over 4, no evidence offers are critical to new bundle.
Retain hybrid as earlier provisional candidate and pure G comparator.

## Direct public marginal infrastructure policy
863 normal adaptive link previews across R/L/H/S/M/N (109/132/166/163/
143/150); only 12 positive bonuses (6/2/2/2/0/0). 361 had any nonzero
difference in powered output or cash (60/63/65/64/52/57). Same-site
paid link on quoted checkpoint only 2 cases, both R (proxy; not future
choices). Policy rarely changes selected orders; A winner no change
across all matched same-bundle fixed vs adaptive, B only H one.
No proof there are no useful links: this observes current snapshot with
only one selected legal quote and near-term effect, while actual
investment affects future trade, deployment, territorial integration,
and alternative network paths. Negative estimate includes cost and
rival benefit; it does not mean physical throughput has zero value.
**Reject this forecast policy as a player adviser or evidence of
competent investment strategy.** Its dry-run immutability/regression
useful; future work compare two or three legal link/terminal projects
at real matched decision snapshots with a multi-checkpoint continuation,
not inflated positive bonuses or free capacity. No new scoring rule.

## Sovereign-access externalities: actually paid orders
35 orders across eight normal adaptive S and eight N campaigns.
For each first paid restriction compare matched H/M sibling. All 15
qualifying pairs share exact history through first paid order checkpoint.
Previous 3 checkpoint recorded spot volume existed, next 3 is zero for
named seller, buyer, good; existing firm delivery sometimes survives.
These are exact policy-prefix matches but subsequent choices differ
and quote alternatives can be displaced by the paid restriction;
do not claim isolated causal effects.

- Developed 751 N A and B: seat1 maneuver restricts oil to seat3 commercial
  after R4, preceded by 4.623 actual spot units. Next three spot 0,
  actual firm .6 retained. Buyer mean powered output -.134 vs unrestricted
  M. Restricting nation's mean gold +1.192 over adjacent 3 checkpoints,
  yet terminal common-horizon relative standing margin -9.99 (A) / -6.15
  (B). Previously winning seller loses to seat2. Same case S A/B seller
  margin -9.49/-4.44 despite no measured buyer power loss. Economic
  deterrence can help a third nation more than the restricting nation.
- Eight-seat 754 N, both A/B: seller seat5 restricts oil to maneuver
  seat4 R7. Buyer actual powered output -.383, imports -.556, seller
  average gold -1.418 in following 3 checkpoints. Seller common-end
  margin +.76 A/+.06 B, winner remains seat2. Selective pressure sometimes
  offers a trade-off rather than a meaningless action.
- Maritime 753 N, fortress seat4 restricts industrial seat3 ore after
  R9, previous .995 spot, next zero spot, actual firm 1.281. No measured
  buyer power loss relative M after 3 checkpoints, seller small terminal
  margin improvement A/B +.23/.05. Legal agreement can matter more than
  coercion, as hoped, but action cost may not pay off.
- Island 752 N A seller seat3 restricts ore to expansion seat1 late;
  buyer imports fall -.63 but power unchanged; seller loses powered output
  -.233 in following 3. B no action in that opening.
Do not use automatic punishment of leading nations or extra "sanction
VP" to make restriction desirable. Its value should come from actual
competitive dependency; player must see available substitutes, contracts
and how important the lost revenue/work is. N viable as research
challenger, not required feature; humans need to judge interesting
bargaining vs trivial kingmaking. No real player playtest yet.

## Exposure stress refinement
Actor0 cut R17-19 frequently no exposure; four R/M baseline comparisons
had zero actual imports in no-cut horizon; preserve as negative controls.
24 new targetcut trials, paired exact prefix through R16, exposure-target
chosen from public last 3 actual imports (> .05). Four groups/model
pair (two maps x A/B) per bundle, though H two and S three qualifying.
All targeted imports zero during cut, as audited. Mean actual exposure
before cut, power and relative standing at common finish (not causal
cross-model comparison; actor and exposure vary per bundle):

|Bundle|Qualifying/4|Prior imports/check|R17–19 power delta|Import delta|Relative margin delta|
|---|---:|---:|---:|---:|---:|
|R|4|1.898|-.485|-1.532|-.097|
|L|4|.476|-.243|-.883|+.370|
|H|2|1.411|-.724|-.593|+.788|
|S|3|.719|-.023|-.515|-.627|
|M|4|.996|-.347|-1.895|+.156|
|N|4|1.336|-.006|-1.127|+.841|

No robust resilience ordering; N near-zero actual power loss despite
import cut in tested cases, not proof of resilience (prior exposure differs,
some inputs not limiting power, substitutions/reserves and other actors
change trajectories). H one changed winner, all others zero. Prior imports
are R14-16; paired import delta R17-19 can exceed prior if no-cut would
have increased. Stress fixtures not part of final crisis rules.

## Decision
Retain R as exact control, L as lean economic alpha overlay, M as
geographic alpha overlay. N as deliberately more conflict/diplomacy
oriented challenger, test alongside M (not preselect). H/S as
high-friction comparison, do not promote universal crossing-level
splitting; underlying per-site detail not necessarily gameplay.
A/B core endings both remain viable; no evidence yet one new economy
requires one clock. Role signal: M/N expansion seats avg centered margin
vs matched R +2.59/+3.70, industrial -0.99/-1.74, commercial -.52/-.48,
maneuver -.83/-2.24 (normal adaptive, A/B pooled, 4-10 role-observations
correlated). L commercial +1.02, industrial -3.99. This is small
seed/role confounded, not nationality causal effect or balance target.
Need deliberate seat/role rotations and opening-specific alternatives.
Human teaching RULESETS.md includes cross-system player cases. Next high
value: unilateral live corridor project counterfactual with equal paid
work/time, diplomacy opponent response and alternative resource routes,
coercive vs negotiated access, fresh multi-seat rotation, narrow
restriction learnability/kingmaking and legible preview. Preserve G control.
Do not introduce additional card categories or pricing micro-management
merely because topology is more detailed.

Human-facing recommendation: teach common core, then compare L vs M,
N as optional layer. Do not combine H/S complexity into incumbent.
Promote neither final V6 ruleset yet; no production or content migration.
