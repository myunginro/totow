# Iteration 4 recovered and verified
The prior provisional report in v6_integrated4_recovery/ITERATION4_RECOVERY.md
is now supported by these exact recovered Python sources and JSONL evidence.
All 228 rows intact (48 operations, 36 trade, 96 holdout, 48 reserves).
Six test_loop tests passed on rerun (test_loop.log): all campaign invariants,
matched prefix and target, exact deterministic replay of one campaign,
actual denial and counterclear controlled fixture, peace-preview and trade
dry-run immutability, reserve actual storage and not current consumption.
The controlled counterclear uses a setup fixture, not a natural player
action. No claim of human learnability or strategically optimal policy.

Complete reserve aggregates (four games per row):
|Model|Stress|Terms|Paid actual|Promised|Winner IDs|
|---|---|---:|---:|---:|---|
|A|none|6|3.95|7.12|0,1,2,5|
|A|cut|8|5.08|8.92|0,1,2,5|
|B|none|13|7.80|13.38|0,1,2,5|
|B|cut|9|6.07|9.86|0,1,2,5|
|C|none|17|13.18|19.66|0,1,2,5|
|C|cut|16|9.82|17.76|1,1,2,5|

Relative to matched no-reserve variant, A/B/C mean actor0 absolute
standing changes at common end under cut +.439,+.252,+.381 (not relative
victory margin); no-cut -.395,+.139,-.160. Mean actor0 actual powered
output difference over R17–19 under cut +.611,+.620,+.369, no-cut
+.634,+.634,0. These are policy trajectories, not isolated effects of
stock use; no claim the reserve mechanism prevents all route loss or
is uniquely advantageous. Same winning IDs across reserve/no-reserve
for each model and stress. No extra score for stored commodity.
This strengthens conditional physical stock acquisition as optional
choice over gross priority agreements, but not proof of future value
or a required default. Actual service unique-partner count approximation
and other limitations recorded in provisional report remain.

Reproduce: from this directory run operations.py, trade_lab.py,
holdout.py, reserves.py; or unzip corresponding archives, concatenate
holdout.part1.jsonl and holdout.part2.jsonl in order to holdout.jsonl,
reserves similarly. Then python -m unittest -v test_loop.
Archives include exact local raw traces. User explicitly approved
export of these generated records to this research branch. No production edits.
