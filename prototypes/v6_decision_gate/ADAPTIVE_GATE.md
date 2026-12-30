# Adaptive strategy gate — research protocol and test oracle
Status: independent work while simulation executor is unavailable.
Parent 7579c6c. No new integrated gameplay results. The 228 completed
iteration-4 rows, Python source and test output still need recovery.
Use this protocol after that, not as a replacement for actual evidence.
No production changes. The goal is a choice between at least two complete
game models, not a new AI subsystem or optimal-play claim.

## Question
Can a player infer from public material conditions which plan is worth
pursuing, adjust when circumstances change, and improve realized national
position relative to all rivals? Earlier tests rewarded focus on desired
asset but did not force intelligent consideration of alternatives, and
generic commerce often replaced cheaper spot. Denial/annex differences
worked physically but generic pressure often made neutral rivals richer.
The missing comparison is a bounded, intelligible plan rather than
arbitrary aggression multipliers or artificially awarded VP.

## Distinguish the experiment from the game
The plan is a player/policy aid only. No new mission slot, action, reward,
currency or compulsory economic forecast UI. A person can change course.
The same shared physical commands, capacity/cash costs, settlement consent
and development legality must be used. No test can force an action or
invent physical supply. Heuristic estimates are allowed to be wrong.
No knowledge of opponents' hidden choices or future random draws. No
choosing the best actual outcome after simulation and calling it a
player strategy. Alternatives are played ex ante from matched state.
The goal is strategically meaningful distinct options in context, not
equal win percentages or every mechanism selected each game.

## Forecast schema and independent oracle
plan_selector.mjs is an executable isolated decision oracle. Inputs:
- scenario ID, positive public hypothesis weight, common comparison
  checkpoint end. Multiple hypotheses can have different end checkpoints
  (earliest legal crisis closure, ordinary horizon, route interruption)
  but ALL candidate plans within that hypothesis use same end.
- actual actor count and focus actor; no pair-only victory calculation.
- each plan ID stable by semantics, legal, affordable, precise consent
  if signed agreement required, legal route if needed. Forecasts are
  per-scenario vectors of all nations' estimated standing at the stated
  common end. Closed/illegal/unaffordable choices removed.
- forecasts approximate actual selected candidate formula, include
  time for integration and construction and opportunity costs of
  capacity/treasury, and ALL rival outcomes. A signed promise or held
  claim alone is never standing. Costs affect projected future capacity
  rather than an extra artificial score deduction.
- For prospective negotiations the plan may be an offer contingent on
  mutual consent, but branch must include refusal fallback; it cannot
  be treated as a bound pact or guaranteed revenue before agreement.
  The current oracle accepts a plan only when expressly labelled legal
  and agreed if it requires consent. To forecast an *attempt*, model
  refusal as an explicit alternative path with its own conditional
  transition, not an assumed consent flag.

For each hypothesis, compute focus score minus max other score at same
endpoint. Compare mean, lower-tail risk, and minimax regret policies:
1. Expected: public weights, average relative margin.
2. Downside: .75 expected + .25 worst hypothesis margin (trial).
3. Minimax regret: minimizes worst regret against other feasible plans.
Tie by expected, worst, then stable semantic ID. Compare independently;
no first-in-list preference. Plans have different actual cost/time;
reject a forecast with wrong scenario horizon, unknown scores or invalid
consent. No scoring based on enemy alone, no hidden true forecast.

Thirty isolated assertions passed in the available JS runtime:
immutability, plan order invariance, horizon validation, no illegality/
unfunded/unagreed choices and changed preferences when public scenario
weights change. Five synthetic cases represent importer, exporter, border
defense, third-party externality, consent/route guard. All three policies
agree on these intentionally separated synthetic cases. This is not
evidence of actual choice diversity or good game forecasts. The tests
are a decision criterion oracle only; forecast data in it are invented
for verification and must NOT be cited as V6 simulation results.

## Integrated adapter to implement in recovered Python workspace
Build subclass of v6_integrated4 OperationLab/TradeLab/ReserveLab
(choose after evidence). Reuse prior ObjectiveLab.select_case and
matched history, not new map generator. Set all branches same opening
through checkpoint 10 (and verify state, RNG/missions, target, public
facts, proposals and realized history). Candidate settings across models
must be exact, not silently use different industry/maintenance.
Public snapshot:
  own gold, actual short/inputs, known designs, active/pending projects,
  local deposits and built plants/condition, own army composition,
  readiness, known route/warehouse, active signed agreements, remaining
  public crisis window. Visible rival standing and scout/known adjacent
  defense estimates, public map ownership and current legal rights.
  Hidden opponent stock, secret orders and future RNG are not public.
Selection harness may choose the test focus using actual prebranch state
of each nation as its own knowledge, not future outcome. If no material
opportunity, log none. Actor with no viable action remains baseline.

Generate feasible candidate plans USING actual legal action variants:
- DIRECT: extraction, retrofit, new operating industry or link; distinguish
  known designs from contextual temp authorization and paid research.
  Choose only a useful site, actual planned paid work/time, route to
  need, remaining horizon. Assess project completion not installed
  idle plants. If direct extraction blocked by deposits, alternatives
  are different, not an arbitrary bonus.
- TRADE: legal current ordinary spot baseline vs firm offer. Preview
  exact goods/price/freight with normal market solver, use marginal
  current power, food, readiness and own cash. Check actual seller
  assent after receipt of exact offer. If no improvement now, only
  credible future insurance may justify premium; do not guarantee it.
- RESERVE: real paid reserve-plan, warehouse space, future route risk/
  demand, actual residual source and freight. Compare ordinary local
  stock management and alternative source. No reserve stock appears
  in immediate consumed goods or standing. Reject when warehouse full.
- NEGOTIATED ACCESS: exact compact/return, both consent, real preview.
  A proposal may be rejected, so maintain fallback. Include cost of
  truce (foregone military objective), seller's own opportunity cost
  and third-party routes. No paper goal reward.
- FULL CAPTURE: actual legal prepare/capture from observed formation
  location, cost of readiness and replacements, route, condition,
  estimated opposition, probability of reaching control threshold,
  connection and integration delay. Candidate target selected for own
  material fit. Captured site may never be active by deadline. Do not
  force attack; willingness to abandon when no viable.
- LIMITED: actual deny/hold, one paid commitment and threat effect,
  possible recovery by owner, actual compact route after agreed release.
  No direct claimant resource until paid supply or actual active
  ownership. If merely hurts one rival and neutral gains, may reject.
- DEFEND/RECOVER: fortify, relocate actual formation, clear held cell,
  maintain route, repair/replace, protect working asset from likely
  attack; ordinary defense not automatic immunity.
- BASELINE/WAIT: allocate actual ordinary development, preserve option
  to change; can be optimal. No mandatory warfare/negotiation.

Every plan forecast should be a small fixed public scenario set, e.g.:
normal, stronger observed resistance or refusal, transport disrupted,
earliest legal deadline. Weights based on public state and fixed
preregistered calibration, not prior test outcome. Produce forecast
from actual work/cash quotes and conservative physical approximation:
if possible run exact one-checkpoint dry solver with temporary
hypothetical legal asset/route/contract change, rollback no mutation;
do not pretend this is full paid future performance. Project effect
only at legal completion, charge expected work and cash in capacity
plan, use ranges for defense/route availability. For future rollouts
use PUBLIC reconstructed approximate opponent states, not real
hidden simulator clone or seeded true future. This distinction matters:
a perfect-info rollout is a separate upper-bound diagnostic, never the
player-like policy. Use three public hypotheses before increasing count.
Forecast explanation: "why this plan, which alternative was next,
what facts would change decision, cost if forecast wrong."

Pick plan once at R10 then actual policy can re-evaluate every 2
checkpoints or on public rupture (route cut, rejected contract, lost
formation). Pre-register abort/continue/replan limits to avoid
continually changing to noisy value. No forced order: modify finite
selection values or explicit legal choice and let actual planner pay.
When real delivery/ownership meets objective, stop and return to normal
policy rather than make more war for reward. Replan under exact same
rules as other branches. Record actual selected actions vs recommended
plan; absence of legal action after commitment is itself meaningful.
Include concrete defender policy conditioned on actual held resource,
available defending formation and opportunity cost. Defender may relocate
from adjacent owned site or accept release/peace; no teleport.

## Paired experiment and fresh holdouts
Stage I debug 3 scenarios, four regimes (baseline, adaptive expected,
adaptive downside, minimax regret), all three models; exact matched
R10. Validate legality, budget, state not mutated by forecasting,
horizon and info guard, no actual RNG draw advanced by preview.
Stage II fresh maps 4/6/8, 4–6 seeds/maps, A/B/C × baseline, fixed
targeted capture, fixed peace/develop, targeted bargain, explicit limited,
adaptive expected/downside (shared prefix), costs same. If computation
large use two-stage design: adaptive vs baseline all groups, focused
alternatives on preregistered subset incl high- and low-shortage openings.
Do not replace missing case with later winner. Preserve pure G and legacy
controls from prior cohorts; rerun same holdout for two finalists with
G and legacy when bundle changes. Keep alternate clock/standing ablation.
Holdout seeds beyond 724 only (e.g. 731–738, rotated actual nation types
and different automated policy styles, no tuning on holdout). Same seed
does not guarantee same later RNG draws after divergent actions; random
stream should depend on checkpoint and semantic engagement if possible;
measure seed sensitivity, distinguish policy from stochastic signal.
Stage III exogenous route/damage stress unchanged from prior, plus
actual adversarial refusal or blockade/counteroccupation with legal
paid orders, not free shock treated as player choice. Same prefix.

Report:
- actual final leader IDs and focus relative margin vs strongest rival,
  and same earlier common checkpoint where clocks differ; distribution,
  not just mean. Compare all other nations' score/welfare shifts.
- expected and actual plan selection, regret where fixed comparator
  was run, adaptive reversals with reasons, thresholds not outcome tuned.
- actual goods delivered, buyer price/freight, power/food/will, stock
  draw during cut, capacity/cash/work and time, readiness, casualties,
  ownership/operational sites, actual mature regions and crisis timing.
- target objective success vs strategic success (both distinct).
- did each material nation type choose different plan, what public
  evidence caused change? Do not claim role diversity from different
  map wins or different card use alone.
- no claim of statistical independence from correlated same opening;
  record paired results, invariant failures, missing data, shock fixture
  versus player action, exact replay, limitation of forecasting.
- Compare number of actionable choices, learning cost and how often
  command is relevant. A branch that cannot exercise a feature may
  indicate removal/optional advanced inclusion, not a need for reward.

## Stop condition
The existing goal requires two coherent executable full models, verified
invariant/regression and fresh multi-seat holdout through victory, rules/
tutorial/decision comparison and research checkpoints pushed.
Iteration-4 already ran fresh full bundles and test fixtures, but raw
source and final regression are unavailable. If recovered and checked,
two models can qualify even if perfect balance or human fun not proven.
The adaptive comparison is the final high-value investigation to make the
decision informed rather than selecting a favourite because it exists.
If evidence shows a subsystem is weak, classify it explicitly as
optional/deferred/discarded, don't keep looping number tuning without a
concrete structural hypothesis. Human teach-back and actual competitive
human play are real later validation; no synthetic policy can substitute.
