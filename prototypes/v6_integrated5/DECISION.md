# Iteration 5 — integrated candidate decision gate

Research branch only; no production changes. Continue from verified
iteration 4 (24f910ba). This gate distinguishes executable alpha
architecture, policy performance, and still-unvalidated human experience.
It does not authorize a final model selection.

## Experiment: public-state competing plans

126 fresh actual full-game campaigns, 6 openings x 3 models x 7
policies (baseline, directed extraction, bargaining, capture, limited
pressure, adaptive, expected-only). Seed/map pairs: 731 developed, 732
island_asym, 733 maritime, 734 eight, 735 fuel, 736 frontier. The existing
native crisis clock, real physical assets, diplomacy and market, G +
contextual A hybrid, roster, politics, ordinary paid work, region
integration and standing remain active. Insurance policy and paid
reserves enabled in all seven branches as held-constant challengers.
No scripted successful occupations or deliveries.

Identical histories through R10 and identical target within each group.
Target rule specified before outcome: existing legal local military
option, actual shortage >= .25, relevant target potential >= .25,
ranked by physical fit and readiness. 13/18 groups qualified; all
35 campaigns in 5 nonqualifying groups remain identical. Focus roles
among qualifying groups: 5 maneuver, 3 commercial, 3 industrial,
2 siege. Cases across models share seeds and are correlated.

At R10 and every second decision checkpoint, forecast possible named
extraction, lawful firm supply, reserve, defense, capture, pressure,
and ordinary policy, only when current public information admits such a
plan. For extraction and firm terms, use reversible current economy
solver preview; other choices use bounded explicit estimates. Compare
projected focus standing minus strongest other nation, under normal
conditions (.50), adverse supply/resistance (.25), and earlier finish
(.25). Adaptive ranks 75% expected + 25% worst; expected-only ranks
expected, same tie-break. This is not a lookahead against real future
seeds. Exact existing paid planner, consent, constraints, and order
resolution remain authoritative. Forecasts do not enter game rules.

### Observations

Mean paired relative standing margin change at EARLIER common terminal
checkpoint, conditioning only on pre-outcome legal resource objective:

|Policy|A n=5|B n=4|C n=4|
|---|---:|---:|---:|
|Develop|-3.506|-2.377|-2.013|
|Bargain|-1.011|-.454|-3.513|
|Capture|-.625|-.374|-.998|
|Pressure|-1.058|-3.510|-2.745|
|Adaptive|-.976|-.524|-2.261|
|Expected|-.976|-.524|-1.010|

Adaptive improved 2/5 A, 2/4 B, 1/4 C; focus won 1 each versus baseline
1/0/0. No consistent policy superiority, nor an automatic premium for
risk aversion: A and B risk/expected chose exactly the same policies;
C differed in one opening, larger expected gain. Across adaptive
checkpoints, 106 choices: 56 baseline, 19 capture, 15 develop, 9 reserve,
4 defend, 3 bargain, zero pressure. 49 switches. These are intentions,
not achieved actions. All selected types compete with other paid orders;
e.g. generic denial can still substitute for capture in raw legal options.
Named reserve plans need not cause same-good delivery and negotiated firm
terms can be refused by actual policy. The forecast is coarse, not an
exact legal multi-round optimization (opportunity cost, uncertain response
and final persistence are approximations). No inference of optimal human
choice, causal individual rule effect, or win-rate balance.

Concrete cases:
- 732 island A: oil shortage 2.48 at R10, rival asset potential .39.
  Adaptive chose capture three decision windows, then domestic extraction
  twice, then baseline. Focus margin +4.52 against its matched baseline,
  ends at +4.86, original rival still owns target, no target delivery.
  Shortage zero. A pivot can work even without achieving territorial aim;
  cannot attribute isolated benefit to capture or extraction.
- 736 frontier B: adaptive +.48 relative and flips loss into narrow win
  (+.157 margin). Target owned and active by final, actual named-rival
  deliveries 2.13; food shortage remains 2.47. Same opening A/C adaptive
  worsens margin by roughly five. Different terminal valuation/clock,
  maintenance and accord mechanisms make outcomes differ, not a single
  known cause.
- 735 fuel A: choice begins with bargain then reserve; adaptive -4.02
  vs baseline, no named-target delivery; no terminal shortage does not
  imply a competitive national position. Do not add trade score for
  merely meeting needs.
- 733 maritime all models: target focus starts well behind at end under
  baseline (~29-31 margin); none of these localized choices makes it a
  contender. Good material fit is not enough to justify conflict.

Three regression tests passed: exact matched prefix/target including
negative controls, all 126 conservation audits and computed forecast
rankings, deterministic replay and physical-state snapshot immutability
while previewing. Largest audited numerical residual 1.73e-13.
See summary.txt for every group's result and analyze.py for derivation.
The source and tests, not a new strategic autopilot, are research value.

## Promote two executable reference bundles to controlled human alpha

Use exactly the tested holdout.py "full" configuration, not the adaptive
variant. A and B share the same directed + opportunistic acquisition loop,
real economy and trade priority, political/welfare constraints, paid
formation roster, limited operations with counterclear, physical
territorial integration and operating standing. This is a coherent
experimental ruleset, not a shipping ruleset. C remains reproducible.
Use candidate rules in ../v6_integrated4_recovery/CANDIDATE_RULESETS.md
(which is on the research branch) and ../v6_integrated3/starter_designs.json
as content source. The document's provisional recovery language is
superseded by ../v6_integrated4/RECOVERED.md.

|Choice|A Industrial Sovereignty|B Secured Commonwealth|C Negotiated Transition (challenger)|
|---|---|---|---|
|Ending authority|Qualified player's explicit call|Two independently qualified powers|Known schedule|
|Timing|15-19 start; 7 checkpoints after call|15-19 automatic start; 7 checkpoints after trigger|19 start, 26 end|
|Standing|Current finished output, mature land, actual external trade/service|Current secured inhabited value capped by trailing 3-checkpoint mean|A current finished formula|
|Maintenance|Aggregate physical supply|Typed heavy/light maintenance|Typed|
|Peace-access|Certified first delivery preview|Certified 2-checkpoint trial|Certified trial|
|Foreign investment|Off|Off|Host consent, experimental|
|Conditional handback|Off|Off|Trial and physical safe return|
|Ordinary firms|Priority before spot, real constraints|Same|Same|
|Paid forward reserve|Not in reference; optional challenger|Not in reference; optional challenger|Not in reference; optional challenger|

A formula .35 mature site units + 1.55 powered output + .4 external
export proxy + .4 actual service proxy + .7 whole region units. B uses
inhabited site units and secured region units instead, then
min(current, mean(last 3 including current)). No free VP for military
influence, stocks or political agreements. Service proxy and export
proxy deliberately coarse; require player-facing attribution. The
qualification implementation is unchanged from the established alpha;
four successive qualifying checkpoints for a route, distinct qualifying
nations for B. R10 focus gating in research is a bot policy setting,
not a player rule. Four full holdouts/model: A finish 22,25,26,22;
B 22,22,26,22; C 26,26,26,26. A/B/C special orders 15/15/14;
captures 4/5/8; compacts 18/15/45. Different winner identities across
A/B in one of four, A versus pure G in two, B versus G in one.
Small correlated sample; no claim of replay quality from victory IDs.

Retain common architecture: ordinary construction available, nationally
directed knowledge, occasional contextual offer with limited retention,
real paid local inputs and route throughput, diplomacy as enforceable
bounded physical terms, opportunity cost of military readiness/upkeep,
limited denial of specific assets without free goods and owner counterplay,
integration before mature territorial value, a shared continuing final
crisis without suddenly disabling existing systems.

Refine: show timing-to-operation, actual supply/route/cash/consent risks,
current and persistent standing side-by-side, explicit cost and what the
project displaces, forecast as a range not hidden scripted score.
In B especially test legitimate late recovery punished by trailing mean.
In A test when a leading or trailing power rationally chooses to declare.
Do not advertise final balance, adaptive autopilot or guaranteed supply.
Avoid an extra independent trade, diplomacy or war reward track.
No new special event deck before real teaching demonstrates a need.
Do not make reserve contracts compulsory, typed supply micro-management
manual, or weakly delivered foreign rights a required A/B subsystem.

## Teaching and content gate

Shared tutorial: "Build a working nation. Every checkpoint produces
actual materials and work; supplies need legal routes. Spend this work
on development, your armed forces or expansion; direct knowledge is
always available. A visiting specialist may let you do something
temporarily or learn it faster, not for free. Negotiate actual deliveries.
At the final checkpoint compare working national standing, not holdings
of cards or military trophies."

A follow-up: "The first qualified player can choose when the seven-round
finish starts, or wait. Build things which become useful before then."
B follow-up: "Two qualified powers start the final countdown. Keep sites
connected, habitable and productive; lasting results count, temporary
peaks do not."
C follow-up: "Everyone knows the end date, so you can negotiate about
how much time a project or settlement has to pay off. An agreement only
matters when you can deliver it."

Use the 24-design catalogue for initial actual physical contents, not new
effect decks. For each design write a common card with known knowledge
requirements, legal physical target, ordinary price quote, paid work
duration, actual input/maintenance, and direct mechanical effect;
temporary project or engineering mission is a contextual overlay, not a
second copy. Use the existing food/oil/ore, works/arms/naval supply,
map assets, formed rosters, agreements and project-queue tokens. Prices
vary with legal quote; avoid publishing an inconsistent physical card
price. Initial physical content is a prototype, not art/print-ready.

Suggested human crossover test: 2 tables, same island and frontier
opening fixtures, switch A/B order to mitigate learning. Use same
catalogue, state readout and no advisor forecast ranking. At three
checkpoint interruptions, ask the player to (1) identify the current
physical bottleneck; (2) name two viable alternatives, costs and likely
time until effect; (3) predict what happens if contract route or
integration fails and when crisis can end. Record choice changes,
reason, actual effects and unaided repeat-back; do not treat verbal
preference as causal proof. Repeat with commercial and military
starting positions and pure G control if routine knowledge is unclear.
Use existing decision gate HUMAN_TEACHBACK_CASES.md for cases. No actual
human sessions yet. Human alpha is the next decision gate; systematic
asymmetry dominance, user-facing order legality/quotes, exact conflict
resolution UX, final tuning and production port remain open.
