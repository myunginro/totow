# V6 minimal integrated ruleset — experiment results

## Matrix and reproducibility

1,536 completed synthetic campaigns in the final recorded matrix:
- 576 first-pass campaigns: 12 variants × 12 seeds × 4 map scopes (2 developed duel, 3 frontier continent, 4 developed corridor, 6 frontier maritime). Map size, count, opening and topology covary between those families; compare within maps.
- 144 seat-swapped duels: 12 seeds × 3 matchups × 2 opening states × 2 seat permutations. Same cost and combat rules; differing AI policies.
- 288 resource dilemma cases: 12 seeds × 4 oil conditions × 2 access conditions × 3 buyer policies, 3 developed nations. (The exploratory earlier two-level run is superseded, not counted.)
- 288 individual module/endgame refinement runs: 12 seeds × 4 scopes × 6 variants.
- 144 neutral frontier pacing runs: 12 seeds × 2 frontier scopes × 6 variants.
- 96 final combined candidate runs: 12 seeds × 4 scopes × fixed/crisis.

Raw records compressed as CSV, summary tables readable directly. Reproduce with Python 3: run `experiments.py`, `experiments.py duel`, `dilemmas.py`, `refinement.py`, `frontier.py`, `candidate.py` in this folder. `python reference.py --seed 2 --actors 4 --trace` runs the final reference preset; `--fixed` selects calibration horizon. The sample trace is an actual 24-checkpoint campaign with 92 nation-plans and 71 logged events. Not a human or LLM player test.

## 1. Equal-horizon minimality

All rows 48 paired fixed 26-checkpoint campaigns; output, trade and battle rate normalized per nation/checkpoint. Raw generated options are site-level candidates, not independent UI buttons. Selected orders include rejected proposals; actual captures/battles recorded separately.

| Variant | Standing* | Output | Trade | Battle rate | Captures/game | Candidate action kinds | Orders/nation/turn |
|---|---:|---:|---:|---:|---:|---:|---:|
| full reference |31.36|6.04|.525|.216|5.21|12.23|4.04|
| lean (no tech, academies, foreign concessions) |32.04|6.09|.514|.200|4.85|9.98|4.01|
| technology only |32.11|6.11|.502|.197|4.88|11.04|4.03|
| institutions only |31.49|6.00|.480|.205|4.96|10.93|4.02|
| concessions only |32.57|6.16|.603|.204|4.94|10.13|4.04|
| negotiated market access (lean) |31.99|6.08|.457|.200|4.85|10.00|4.00|
| final candidate (lean + cost) |31.83|6.07|.493|.186|4.40|9.95|3.89|
| peace-only full control |35.48|6.60|.876|0|0|10.33|3.61|
| closed trade full control, concessions off |29.59|5.73|0|.200|4.44|10.38|3.88|

*Operating score; legacy-fixed uses another formula and cannot compare point totals. The bundled lean test removes three dispensable modules and reduces raw candidate count 110 to 94, and kind count ~18%, with comparable output/trade/war. Choosing about four orders per nation-turn is encouraging but not proof of low player cognitive load; about 92 raw site-specific alternatives still too many to show flat.

Concessions alone are the most promising optional module: ~17% more trade vs lean and little extra action-family count, but actual automatic rights solicitations can be frequent in the scarcity cases. Keep it for a high-leverage commercial/development opportunity rather than a mandatory general project. Measured knowledge projects (~7.7 acquired methods/game with tech only) do not yield a large average benefit; prior controlled adaptation cases justify a place in development cards later. Academy-only builds ~8.5 projects/game, no clear aggregate improvement. Do not add another authority choice. Negotiated access reduces actual trade ~11%, not a compelling economic reason to block all trade absent an agreement; default open nonhostile contact, meaningful transit/access agreements as options.

Other matched ablations, full 26 checkpoints: no asset denial -> zero denial events vs 21.08/game and modestly higher output/standing; it removes a concrete local target. No retreat -> zero routes/exploits vs .81/.13 per game, very similar capture totals; rare occurrence warrants focused battle tests, keep provisional physical retreat but do not claim robust exploitation. No raids -> 25.71 actual battles vs 18.92 and trade virtually unchanged; denial can replace some territorial fights, not evidence that fewer fights are better. Old planner -> 9.40 academies vs 7.85 and lower output; comparison also removes the prospective institution-need policy weight, so not a pure planner ablation. Use explicit conflict-free planner rather than duplicating orders and refunding them.

Peace-only world produces more standing and trade globally, as desired since warfare is costly; it is not a player-optimal strategy proof, because unilateral aggression changes relative outcomes. Trade shutdown reduces output and standing but does not automatically increase actual fighting. Conflict must be locally profitable, not merely globally destructive.

## 2. Strategic triangle is conditional, not settled

Win share per role 24 seat-swapped games/cell (12 maps, both assignments):
| Matchup | Frontier | Developed borders |
|---|---:|---:|
| Industrial vs fortress |87.5% / 12.5%|41.7% / 58.3%|
| Industrial vs maneuver |87.5% / 12.5%|45.8% / 54.2%|
| Fortress vs maneuver |54.2% / 45.8%|37.5% / 62.5%|

Frontier greed thrives; on developed borders direct military action becomes competitive, even though the expected defense-beats-assault edge is not universal. On these maps the opening and developed states change initial owned holdings and adjacency; this is a geography/state comparison, not isolation of only one variable. Fortress invests in defenses, maneuver in mobile formations. They are heuristics, not policies optimized via adversarial learning.

Final candidate crisis role results (30 nation appearances per role across differently sized games; do not interpret 50% as the fraction of games for an exclusively present faction):
| Role | Win share | Average relative final standing | Mean selected recruit mobile / siege |
|---|---:|---:|---:|
| industrial |50%|+5.11|.13 / 0|
| expansion |36.7%|+4.88|.20 / .97|
| commercial |23.3%|-.50|.40 / .97|
| siege |20%|-1.49|.50 / 2.70|
| maneuver |16.7%|-3.71|2.27 / .43|
| fortress |13.3%|-4.30|.03 / .03|

All role policies sometimes win, and invest differently. Industrial and expansion dominate this pooled sample; no claim of parity. Fortress/maneuver too weak in multiplayer average despite close duels on developed maps. Commerce is a hybrid economy policy, not a separately scored trading nation. Naval doctrine, exact global hex footprints, direct player scouting, tactical choices and knowledge of opponents still not fully tested.

## 3. Oil scarcity: a serious failure mode

Same developed fictional 3-nation map, three buyer motor factories, food/ore viable, only domestic oil and access changed. Domestic deposit .06 scarce, .45 moderate, 2.5 abundant. Buffered extreme scarcity adds 7 oil to same warehouse capacity at start. Gold/production still accounted, no magical resource creation.

Industrial buyer mean actual powered output:
| Supply condition | Closed markets | Open markets |
|---|---:|---:|
| extreme shortage |.98|5.02|
| extreme + finite buffer |1.28|4.36|
| moderate shortage |4.52|8.64|
| abundant |16.12|16.40|

Moderate open industrial policy wins 7/12 games; extreme scarce open or closed industrial policy wins none (other extreme policies nearly none). Maneuver buyer actual battles per game for scarce closed .42, moderate closed 4.25, abundant closed 6.75; severe fuel lockout inhibits the force needed to challenge the resource shortage. Trade materially helps and provides a reason to keep it open; finite stock alone insufficient to make extreme starting scarcity viable. Concession-rich fixture can generate ~9–13 selected concession orders across 26 turns in scarce open economies; too repetitive to default everywhere. No proof of viable conquest-based recovery: few enemy oil sites gained by the constrained actor.

Design consequence: guarantee a minimum opening **viable material basis**, not identical geology. Test explicit low-fuel procurement/production and limited alternative supply in future; don't allow oil to be both impossibly scarce and absolutely required by every army and factory from the start. Fuel disruption after mobilization must be reversible through actions. No new readiness floor or free oil introduced by these experiments.

## 4. Expansion: tune real cost before adding orders

Neutral territory claimed by checkpoint 12:
| Policy | 3-nation continent | 6-nation maritime |
|---|---:|---:|
| conditional baseline |98.2%|93.1%|
| +30% expansion cost |88.4%|81.7%|
| +55% cost |88.4%|76.4%|
| one expansion project |93.5%|86.6%|
| four-checkpoint integration |91.7%|84.7%|
| always staged |85.2%|78.0%|

Baseline completes neutral acquisition around checkpoints 11.3/13.3; +30% cost around 14.7/15.8 among completed cases (one maritime game unfinished; reported full_at includes zero when unfinished, so 15.8 is all-game average with that zero rather than conditional mean). Always staged approximately doubles claim orders (43.6 vs 21.0 and 89.3 vs 40.9) without much further delay. Keep conditional fast charters, adopt +30% trial cost rather than arbitrary additional clicking. +55% cost reduces contested claim incidence and larger-map captures. It doesn't solve the underlying finite neutral reservoir: nearly all land claimed by end. Real differentiated land quality and inhabited neutral states, not extra steps, are the next levers. Do not claim expansion is solved.

## 5. Standing and endgame

Current candidate score neither points per turn nor raw assets alone. Durable points ~5.2% of active+durable total on the final candidate. Dropping a capability removes its current score; its first achievement stays. The new standing weight is unvalidated and can favor already integrated industrial engines. Legacy fixed and operating fixed produce similar macro conditions (output 6.028 vs 6.035), but differ slightly in negotiation/relative position; don't compare absolute scores.

| Ending model | Avg game length | Player-policy declared | Games with leader overtaken after crisis began** | Battles/game | Captures/game |
|---|---:|---:|---:|---:|---:|
| early full crisis |17.52|97.9%|39.6%|11.23|3.00|
| later full crisis |22.75|93.8%|29.2%|15.77|4.21|
| refined lean crisis |23.40|87.5%|31.3%|see refined summary|4.31|
| final candidate crisis (+30% expansion cost) |23.33|83.3%|35.4%|14.77|3.98|
| final candidate fixed |26|0|27.1%**|16.56|4.40|

**For fixed length, measure midpoint change instead of crisis-start change; not exactly comparable. Declarations simultaneous possible; eligibility routes overlap.

Final candidate crisis: 60.4% of games included an industrial declaration, 39.6% territorial, 2.1% commercial, 12.5% military. Some games qualify on multiple routes, and 16.7% hit fallback. Industry and territory still strongly dominate declaration. Commerce qualification remains scarce under actual war; do not artificially force equal qualification or add a pure commercial VP track. At least some military powers declare; behind-policy declarations in 12.5% of games (mean .125/game). Crisis initiator win credit .563/game, without a score bonus. The later window makes room for material commitments rather than almost universal checkpoint-11 declaration. Treat exact eligibility values and score as tuning subjects after pacing/card tests.

## 6. Recommendation and things not proven

Adopt the `minimal_config()` candidate for the next constrained interactive prototype: existing market/material ledger, conditional charter +30% cost, regional recruitment, composition/footprint, asset denial, explicit orders, national will, operating standing, optional later crisis. Fixed-mode is the calibration control. Keep concession projects, knowledge and institutional projects as individually tested, optional future card/investment modules. No separate estate, science, culture resource or bonus; read-only profiles. Retain tactical retreat and material denial provisionally, not as proven balanced doctrine.

**Critical outstanding:** opening starvation/lockout; too-fast frontier depletion; military/fortress multiplayer results; broad economic scoring dominance; few commerce declarations; no access settlements in integrated samples despite functional controlled offers; will is mainly AI preference/settlement logic, not a final human-facing war constraint; 90+ raw site candidates for ~4 selected orders; no human playtests or actual deck. Need viable low-fuel pathways and much better information/choice framing before claiming playable strategy balance. Scope/map choices, resource coefficients, action limits, score coefficients, policy weights and crisis timings are provisional design decisions. This is Python reuse, not new production game code.

Next: test a small card/opportunity vocabulary against the same candidate with open base actions: e.g., industrial conversion, transportation network, concessional investment, low-input production, or training/shipping capacity. Compare draft-to-tableau, small circulating opportunity deck and no-card control using paired starting states and limited choice counts. Use specific card situations and manual/synthetic decision traces; do not design huge card pools until these are meaningful.
