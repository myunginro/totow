# Integration loop 4 — interrupted source/evidence recovery
Parent 3a47411. The executor disconnected after all 228 campaign rows
were observed complete (48+36+96+48), while running final test_loop.py.
No raw archive or Python source from v6_integrated4 had yet been pushed.
The observations below were computed directly from completed local
JSONL outputs before disconnect, not independently recoverable at this
checkpoint. Treat as provisional until source and raw evidence recovered.
Do not count final test output as passed. First recheck connection,
then inspect existing files/logs rather than rerunning unnecessarily.

## 48 paid limited operation experiments
Seeds 691–694 on developed, island_asym, maritime, eight; A/B/C each
four options: previous annex rule and baseline policy; annex rule with
focused pressure; independent denial rule with focused pressure; denial
rule available under baseline policy. 12 opening/model groups, identical
first 10 checkpoints within each group observed before disconnect.
New mechanic: existing paid attack, item deny:good, temporarily prevents
annex threshold, no free advance or output. Local actual held cell denies
host output, continuing hold order .85 work/.15 cash or signed peace/
withdrawal releases. Actual counterattack clear:claimant from owner
formation on contested site removes physically held cell and disconnected
cells using same local battle/casualty engine. No automatic title change.
Attack and hold selected through actual planner and recorded costs.
Peace preview temporarily releases only bilateral limited footholds;
real binding clear_pressure releases them before actual solver. Uses
existing simultaneous-order approximations, no newly independent
strategic resource. Conflicting deny/annex orders from same actor at
same site allow annex override; human UI should require one aim.
Generic availability only after R10 in paired test, not proposed opening
rule. Generic policy adds denial where actual shortage/prospective site
fit>=.35 and will<.83. This is a heuristic, not player forced choice.

|Model|Variant|Battles|Captures|Mean focus terminal margin delta vs baseline|Paid deny orders|Paid hold orders|
|---|---|---:|---:|---:|---:|---:|
|A|annex baseline|45|11|0|0|0|
|A|annex pressure|46|10|-5.48|0|0|
|A|denial pressure|44|9|-6.46|8|5|
|A|denial baseline|48|9|-9.09|3|10|
|B|annex baseline|54|11|0|0|0|
|B|annex pressure|50|10|+1.63|0|0|
|B|denial pressure|48|9|+2.31|6|0|
|B|denial baseline|59|10|-.98|7|0|
|C|annex baseline|57|13|0|0|0|
|C|annex pressure|55|14|-6.31|0|0|
|C|denial pressure|58|12|-7.88|10|0|
|C|denial baseline|64|11|-2.93|8|1|

Mean focus margin restricted to eligible natural cases; absence not
filled from outcomes. Paired targeted delivery total annex-pressure
1.72 in each model, denial-pressure 1.02 in each. Explicit denial
prevented actual annex of target in C focus where annex pressure one
captured. Observed advances, paid holds, and releases including 693
maritime A holding an oil asset through several checkpoints without
title transfer. No natural clear orders in these 48; controlled fixture
in final test not yet verified. Generic denial did not improve margin
and could consume work while helping neutral rivals. Keep limited
operations as optional research; no extra war reward, no new forced
occupation bureaucracy. A legal option whose heuristic never exercises
well is not validated strategic depth. Need adaptive distinct plan
branch, defender preparation and actual bargaining opportunity.

## 36 economic marginality experiments
Seeds 701–704 4 maps x A/B/C x priority/marginal/insurance. Compare
ordinary firm proposal to exact dry-run economic result with no new term
(or actual selected terms already bound); no pact added for ordinary
trade. Capture same-checkpoint cash deltas, power, food, ready, shortage.
No new currency; buyer policy values incremental outcomes, seller
independently evaluates; strict threshold refuses where either worse
than spot, insurance allows small buyer premium for forward continuity.
Firm cap, consent and physical legality remain authoritative, compact
binding bypasses marginal filter (certification remains).
Most offers merely displace cheaper spot or change supplier instead of
raising powered industry. Logs show:

|Model|Policy|Accepted firm terms (all)|Delivered / nominal|Winners across four|
|---|---|---:|---:|---|
|A|priority|64|49.28 / 92.0|1,0,2,4|
|A|marginal|27|20.21 / 34.22|1,0,1,4|
|A|insurance|48|46.46 / 63.92|1,0,2,4|
|B|priority|64|49.82 / 91.59|1,0,2,4|
|B|marginal|24|20.74 / 30.39|1,0,1,4|
|B|insurance|41|49.65 / 58.97|1,0,2,4|
|C|priority|79|68.47 /119.68|1,0,2,4|
|C|marginal|32|26.43 / 41.95|1,0,2,4|
|C|insurance|56|64.58 / 83.67|0,0,2,4|

Across strict ordinary screenings, 415/445 had no material change in
same-checkpoint buyer power within .001; 23 positive and 7 negative.
251/445 buyer cash worse by >.01 (A76 B83 C92). Most seller marginal
utility nonnegative. 194/445 strict screenings buyer utility < -.015.
Actual third-party cash loss on some terms. This compares each proposed
term individually; later simultaneous terms may conflict, and ratios
are acceptance-selected. No inference of optimal future policy.
Insurance roughly retains total firm delivery with less paper promise;
still need actual future resilience benefit. No forced reward.
Applied market cash residual max 5.38e-14 observed (ordinary trade).

## 96 fresh full bundle holdouts
Seeds 711–714, developed/island_asym (4 seats), maritime (6), eight (8).
A/B/C x baseline previous (old standing & annex), new complete bundle
(finished-output A/C; B secure functional standing), marginal trade,
clock swap, pure G control, legacy-score control, external route cut
(R17–19 actor0) and plant damage (R17 two actor0 plants to .7).
Exact identical first 16 checkpoints for full vs cut/damage observed.
Stress fixture is NOT a game rule or automatic Final Crisis shock.
Native authority A deliberate, B collective, C scheduled; clock swap
A/B scheduled C deliberate. Legacy control also uses swapped clock:
combined control, do not attribute changes to score alone.

|Full model|Lengths|Winner IDs|Battles|Captures|Special starts|Denied asset events|
|---|---|---|---|---:|---:|---:|
|A|22,25,26,22|0,2,1,2|40|4|15|1|
|B|22,22,26,22|1,2,1,2|28|5|15|0|
|C|26,26,26,26|1,2,1,2|55|8|14|3|

A clock swap winners [1,2,1,2], all 26; B clock swap same winners all
26; C clock swap [0,2,1,2] lengths [22,22,26,22]. Pure G winners
A [1,2,2,2], B [0,2,1,2], C [1,2,2,2], no specials. Legacy combined
A/B [1,2,1,2], C [0,2,1,2]. Different score/clock and acquisition
path can change actual winners but many common winners across openings;
not proof of equal strategic diversity. In four full cases per model,
2/12 final-state finished vs legacy read-only rank changes; not a
counterfactual game. No compacts in these full bundle runs, although
negotiation code exercised elsewhere. Do not present rare mechanisms
as obligatory, and do not conclude they never matter.
Actor0 score delta at common endpoint under cut: A +.08 mean
[-1.59,0,0,1.91]; B -1.62 [-5.52,-.31,0,-.63]; C -.86
[.21,0,0,-3.67]. Damage: A -1.05 [-2.56,-3.29,-.35,2.0];
B +.04 [1.41,-.11,-.79,-.36]; C -.84 [.95,0,-.35,-3.95].
An exogenous shock may lead to different player actions and sometimes
better terminal score; cannot call this a shock benefit. Observe actual
initial/local losses and recovery. Endgame can finish earlier or later
except fixed C; common checkpoint comparison matters.
New score formula removes current durable/active capability awards
and domestic intermediate raw co-score. A/C .35 active sites +1.55
power +.40 export local-origin proxy +.40 actual third-party service
+.70 whole regions. B uses inhabited/food/condition and secure region
value plus same actual finished output, capped trailing mean. Export
proxy not exact provenance/value added. Do not call physical score a
market value. A/B still differ meaningfully on new standing and ending
authority; C optional interdependence/territorial settlement. See separate
draft rules for exact definitions/teaching.

## 48 reserve contracts experiments
Seeds 721–724, 4 maps x A/B/C x control/reserve x no shock/route cut.
Uses same finished/secure metric, insurance contract policy, native clock.
New reserve term only after actual paid reserve-plan while current
commodity shortage small, warehouse room and actual post-spot supplier
surplus, lawful route and cash. Explicit consent, exact seller cap.
Deliver after current consumption and spot, to separate incoming pool
before storage; prevents immediate re-export. Reserve arrival uses finite
freight and actual payment, does not count toward current input need.
Actual remaining storage measured conservatively; unconsumed raw
mismatch can still become waste. Existing stock release later. In
controlled actual solver fixture, .5 food paid arrival caused .5 more
buyer raw stock and zero current food satisfaction change. No free stock.
In natural campaigns 42–55 reserve-plan actions per four-game cohort.
Computed before final two rows completed:
A no-shock 6 terms, 3.95 actual; cut 8 terms, 5.08.
B no-shock 13 terms, 7.8 actual; cut 9 terms, 6.07.
C first 3 maps no-shock 7 terms, 5.64; cut 6 terms, 4.44;
last map not included in these C totals. All 48 rows confirmed complete
afterward, full aggregates not recovered. A/B winner IDs unchanged
between reserve/control across all four, both shock states. C first
three same (cut changes winner only from shock). Need paired welfare,
stock draw and power delta during cut to establish insurance value,
not just contract creation. Reserve source and service partner join
uses max of prior/new count, may undercount combined unique partners;
actual freight-service quantity and cash accounted. Must resolve or
disclose before promotion. No extra score for storage.

## Local files and reproduction pending recovery
prototypes/v6_integrated4/operations.py, trade_lab.py, holdout.py,
reserves.py, test_loop.py. Corresponding JSONL/logs: operations (48),
trade (36), holdout (96), reserves (48), test_loop.log. All scripts
import v6_integrated3 and earlier Python modules. All rows completed.
Test suite intended: explicit denial prevents title even at low
threshold, counterclear reduces occupied cells in controlled test,
peace preview no mutation/release, reserve storage vs immediate
consumption, trade dry-run immutability, all 228 ledger checks and
paired histories, one whole-campaign deterministic replay. Final
test output NOT seen. Need recover and fix if failed; preserve evidence
and don't rewrite or rerun unnecessarily. See earlier branch checkpoint
for 234 verified previous campaigns and six passed tests.

## Next loop: finish decision-ready gate
1. Recover all source/JSONL, inspect test_loop.log, rerun if necessary.
   Commit exact sources, compressed evidence and analysis; no pretend
   executable branch for missing files.
2. Adaptive public-state policy experiment: at fixed checkpoint compute
   actual relevant shortage, projected domestic extraction/retrofit,
   marginal ordinary supplier, reserve stock and route, potential
   territorial output after integration time, estimated opposing readiness,
   available work/cash and deadline. Choose one plan ex ante, no
   hindsight. Compare against same-prefix peace, targeted capture,
   denial-and-bargain, commerce and directed growth. Evaluate actual
   material improvement, relative margin at common endpoint, neutral
   gains and plan abandonment. If no viable plan, log no case.
   Explicit defender policy chooses reposition/clear only if actual
   occupied asset causes concrete cost. Natural clear case still absent.
3. Actual reserve resilience analysis: same variant cut/none prefix,
   measure stock draw, shortage, power and relative margin during
   cut, exact opportunity cost, not only end-state. If no benefit,
   simplify/retain as optional. Foreign rights still weak, don't promote
   without actual incremental output.
4. Candidate A and B (and C challenger) are now well-defined in draft
   rules but need reproducible evidence and adaptive adversarial checks.
   Human teach-back/cooperative strategy depth still not verified;
   player-facing tutorial can be evaluated independently, no false
   human validation. Deliver two complete alternatives with tradeoffs,
   no-card and legacy controls; user selects, no production Godot edits.
