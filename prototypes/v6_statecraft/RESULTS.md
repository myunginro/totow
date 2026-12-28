# Statecraft focused round: markets, specialization and national will

Status: Python experiment, not production mechanics. Builds on DESIGN.md, v6_next and earlier conserved solver. User preference update: regional market access/rights rather than negotiating each shipment; domain expertise and estate alignment rather than command-point blockers; national will as a durable measure of willingness to continue collective commitments/war; direct army orders, quiet institutional friction. Test against alternatives, don't assume preferences are proven.

Reproduction from this directory: python focused.py; python fixtures.py; python specialized.py; python will_effects.py; python institution_choices.py; python -m unittest -q. Raw CSVs regenerate. Summary CSVs committed. Final configuration counts: 384 main campaigns (288 factorial plus 96 intensity/geography controls), 72 specialized comparison, 96 will consequence games, 128 paired project choice campaigns = 680 campaign executions. 576 network flow, 512 foreign resource rights accounting, 144 scripted will trajectories = 1,232 isolated fixture executions. **1,912 configured executions** excluding superseded exploratory runs and unit tests; shared seeds and repeated controls are not independent players. 10 new tests. Campaigns use 2/4 actors, opening/developed starts, fixed heuristics and 24 checkpoints unless stated. Actor count and opening state covary in the factorial; intensity control crosses starts with four actors. No human playtest. No actual deck or endgame change.

## Regional market compared to contract and hybrid

Regional clearing on actual groups with physical edge capacity shared with domestic flows. Local domestic consumption first; allocate unmet demand from surplus via route-weighted delivered ask, choose cheapest available and rotate ties, recalculate when edge saturates. All cash transfers and end-use deliveries conserved. Third-country route requires consenting transit, direct enemy/embargo denies access. Default ordinary trade allowed between peaceful reachable participants; separate rights-gated fixture. No reserve buying/firm supply deals in this first regional version; contract/hybrid control includes them. Direct price = source quote (dependent on stock) + freight proxy + transit fee. Freight proxy currently paid to source, not modeled as a real carrier cost/use; broker fees actual transfer, no new money. No endogenous seller/price optimization; automated transit consent permissive. Contract comparator's fee accounting and commercial negotiation differ; not clean isolation of only price mechanism. Regional negotiation retains basic ceasefire, omits other contract-linked pacts/claim deals, so campaign outcomes cannot be causally attributed to clearing alone. Compare physical routing fixture to isolate.

Factorial 96 campaigns per commerce model (across same expertise and will cells):
| Market | Trade per actor per check | Food fulfillment | Output | Standing | Battles/game | Territory captures | Contract offers |
|---|---:|---:|---:|---:|---:|---:|---:|
| contracts | .242 | .970 | 5.600 | 33.910 | 15.583 | 2.875 | 16.052 |
| hybrid | .280 | .972 | 5.669 | 34.998 | 17.010 | 3.250 | 15.688 |
| regional | .289 | .977 | 5.739 | 34.491 | 17.010 | 3.417 | 0 |
No contract offers by construction, not observed human action reduction. Regional does not eliminate conflict here, but differences in institutions and diplomatic rule changes matter. Standing slightly lower than hybrid, higher than contracts. Regional not a guaranteed universal improvement.

Four-actor controlled trade: equal 3 capital cost; broker route capacity 1.2 -> 3 or outside productive investment earning .35/check from finite customer budget. Buyer has finite 40 cash, 3.5 average demand; two suppliers, optional bypass; outage r5-8. Regional, open access, fee .12, 6 seeds:
| Project, bypass, outage | Delivered over 12 | During r5-8 | Broker final cash | Broker fees |
|---|---:|---:|---:|---:|
| Industry, no, yes |22.80|4.40|12.35|1.15|
| Route, no, yes |30.81|4.40|9.12|2.12|
| Industry, yes, yes |36.40|13.94|11.20|0|
| Route, yes, yes |36.40|13.94|7.00|0|
With no bypass/outage, .12 fee industry/route delivery 27.6/30.53, broker cash 12.93/9.47; at .40 fee industry/route delivery 13.2/26.73, broker cash 11.2/14.14. Infrastructure makes trade viable under higher fee but buyer cash runs out; commercial operator can profit in this specific fee/route configuration. Bypass makes broker investment redundant. Denying seller 2 market access (embargo) reduces regional delivery to 13.2 for both investments even with bypass. Trade route is not an autonomous source of VP. Prior baseline fixture lacks identical fee implementation, so use within-regional contrasts. Need income/reinvestment, freight operators and multi-region markets with actual bid/ask, rights refusal, no circular flows, not forced deals. Prefer regional as default + scarce opt-in strategic guarantees/offtake, rather than ordinary bilateral offers.

Foreign rights isolated two-party ledger, equal 4 capital, 12 checks, no royalties unless actually sold; new deposit commissioned after 2 rounds, protected host minimum, delivery constrained by actual yield/access/cash. Scarcity, host need 1, entitlement .75, 8 matched seeds:
| Project | Unmet investor oil (no outage / outage) | Right delivery (no outage / outage) |
|---|---:|---:|
| domestic | 5.4 / 6.6 | 0/0 |
| offtake | 3.4 / 11.4 | 25/17 |
| owned | 3.4 / 11.4 | 25/17 |
| royalty | 3.4 / 11.4 | 0/0 |
Rights and royalties make acquisition feasible only if usable transport and exportable output exist. Host uses 10 oil from new field across horizon. With host need 3, smaller offtake physically available. The offtake/ownership fixture intentionally shows identical results in the high-need case because no residual sale remains for ownership revenue; not evidence equivalence of rights. Investor cheaper payment for entitlement not free resources; protected host share. Host acceptance not optimized, cost of local project vs foreign project output differs deliberately; no actual host-side autonomous development economy or full consent game. All accounting conserved, not an integrated rights system. Next implement actual escrow/prepaid offtake and owner revenue separate from ownership in existing group solver.

## Expertise and alignment, not hard blockers

Paid development at same nominal cost as factory; two-check maturity. Existing ordinary military actions are never removed by institutional state; basic control remains. Flat vs aligned domain cost reductions: 20% flat or .08-.28 (scaled by competence and domain-alignment). Civil alignment proxy industrial utilization plus food, military alignment actual region estate interest satisfaction. These are intentionally simple proxy measures; not a real estate control ledger or estate approval UI. Discount generic planning capacity (not physical input), not global output/stats. Experience from meaningful chosen actions raises competence, but chosen actions not all necessarily executed successfully; this needs tightening before a deck system. AI adaptive project value based on evidence, no separate action budget. Institutional projects do not add standing directly.
| Expertise | Score | Output | Recruits delivered | Captures | Projects | Expert orders |
|---|---:|---:|---:|---:|---:|---:|
| none |35.574|5.941|9.177|3.083|0|0|
| flat |33.758|5.527|11.167|3.167|5.656|54.104|
| aligned |34.066|5.539|10.521|3.292|5.656|55.167|
Aligned outperforms flat in standing slightly, neither outperforms no projects on average. AI over-investment plausible: about 5.66 projects per game across 2/4 actors. Institutional direct capabilities useful but economic opportunity cost real. No reason to guarantee institutional route competitiveness via extra VP.

Separate regional specialized comparison 24 games each: specialization removes cost discount, cuts preparation by one checkpoint if aligned expertise sufficient, after already-paid mobilization job created; same physical travel. Civil specialist can accelerate actual eligible administration order (zero times in these runs, so this specific capability is a dead candidate). No new army size.
| Expert | Mean score | Output | Arrivals | Preparation checks saved |
|---|---:|---:|---:|---:|
| none |34.77|5.78|8.38|0|
| aligned |33.62|5.40|10.21|0|
| specialized |33.69|5.50|10.04|2.50|
Specialization more tangible than generic discount; current version similar performance but not magic. Paired one first-turn paid choice (factory vs military academy, extra institutional projects disabled), low/high estate alignment, close/far horizon, aggressive/defender against aggression, 8 shared seeds per cell. Example highly aligned aggressive at 12: academy score 34.90 vs factory 34.94; margin 8.47 vs 6.13; prep saved 2.875. At 30 academy score 40.77 vs 42.64, margin 9.08 vs 9.98; prep saved 5.375. Highly aligned defender at 12 academy 33.46 vs factory 31.76, margin 2.41 vs .36; at 30 academy 41.18 vs factory 41.15, margin -1.15 vs -.88. Low alignment aggressive at 12 academy 33.36 vs 35.38, margin 5.79 vs 6.73, no prep saved. Aggregate factory score 37.76 vs academy 37.08, academy 8.11 arrivals vs 7.31. Thus plausible context for choosing academy, not established optimal strategy. Estate priority itself influences inherited territorial action valuation, visible in factory controls; compare within alignment, not across as causal effect. Academy is a narrow logistical expertise; test operational alternatives, multiple forms of institutional competence, not generic 20% bonus. Actual constituent/equipment/manpower conservation beyond prior aggregate muster not implemented.

## National will

Model national durable willingness distinct from army readiness and local site will (already in base economic efficiency). Snapshot = direct mix of welfare, alignment, actual recent losses, actual commitment and gains. Accumulated adds bounded exhaustion stock, recover during peace, no reset on war declaration. Contextual: recovery depends on food/welfare, persistent civilian shortage increases strain, mature aligned institution can modestly absorb some burden (max measured efficiency*.7), gains mitigate it. Recent gains only territorial transfers, not actual declared war objective progress yet. Direct military orders legal in all models; AI values aggression lower at very low will, peace offers only with recent conflict and will below .48, counterpart must accept. Existing bilateral ceasefire separate. Real player still can ignore will if only AI behavior used.

Factorial matched 72 games per will model:
| Will | Battles | Captures | Will-driven pacts/game | Rejected offers/game | Trade | Standing |
|---|---:|---:|---:|---:|---:|---:|
| none|18.49|3.47|0|0|.241|34.46|
| snapshot|18.57|3.46|0|0|.239|34.32|
| accumulated|14.32|2.85|1.125|.236|.301|34.65|
| contextual|14.76|2.94|1.139|.542|.300|34.44|
No mandate for peace; can be refused. Temporary ceasefire controls, not negotiated settlement. National will reduced combat count about 20-23% from no-will; no proof better gameplay, possible too much peace. Stronger pressure coefficient 0.5/1/1.5 in four-actor developed high-aggression games with contextual: battles 36.9/27.9/23.3; captures 6.88/5.13/4.38; will pacts .25/3.875/6; low-will fraction 1.0%/18.6%/34.5%. Recommend middle candidate/sensitivity, not finalize. Higher pressure can strongly suppress war. Start/stop incentives must be separated, avoid permanent peace or perpetual repeated short pacts.

Controlled 16 checkpoint trajectories (4 seeds each; inputs scripted, not human behavior), strength 1:
| Situation | snapshot min | accumulated min | contextual min | contextual at 16 |
|---|---:|---:|---:|---:|
| 8 attritional wartime checks |.87|.42|.42|.74|
| 2-check shock |.87|.85|.85|1.00|
| winning war (periodic gains) |.93|.85|.84|1.00|
| 8 checks at 50% food |.80|.82|.22|.74|
First accumulated model incorrectly recovered during acute peacetime shortage. Contextual fixes but may make severe shortage punitive; no global production multiplier added, local base will remains separately influential. Repeated winning territorial advance cushions exhaustion, not automatic unity bonus. Test defensive war stakes & costly victories where progress disputed; no absolute threshold surrender.

Player-facing leashes: compare policy-only vs one extra prep checkpoint for new mobilization at low will vs up to 40% slower fatigue recovery (actual recovery only), both deterministic and no action blocked. 32 matched four-actor games each (strength 1 and 1.5, both starts). policy 20.56 battles/4.47 captures/14.19 arrivals; muster 20.59/4.50/13.84, 1.59 jobs delayed; recovery 20.66/4.50/14.13, .94 summed fatigue recovery units deferred. Neither soft physical effect materially changed overall behavior at this tuning. Policy-only difference is AI behavior, not sufficient for human game. Prefer will tied to credible domestic mobilization/cooperation, transparent opportunity costs, peace terms and negotiating willingness; don't inflate global debuffs just to force peace. Need best-alternative player choice tests, opposing objectives, long-term replenishment and recovery. Real war termination requires meaningful settlement terms beyond current pacts.

## Next gates and incomplete scope

Regional market with strategic guarantees best direction, not a settled final implementation. Market access policies should be at border/country or route level, not per shipment, plus visible trade dependencies and commercial infrastructure. Need richer broker operator incentives, protected real foreign rights and market price sensitivity. Keep institution-to-domain service effects visible and bounded; specialized earlier readiness is stronger candidate than universal capacity/command ration. Develop competing estate offers and varying national government channels; current alignments proxies (not a full estate mechanic), no private factory authority or transition test yet. National will contextual accumulation promising but not complete player-facing leash. Don't add an economy-wide multiplier, automatic surrender or mandatory action denial. Preserve army direct control.

This round does not complete all seven original fixtures: tests intermediation/access, foreign physical rights accounting, estate-conditioned specialization/first investment, mobilization and war fatigue. Actual industrial private control, reform/estate power redistribution, new global hex control/legal sovereignty, full contested maritime routing/settlement and integrated endgame remain unimplemented (existing campaign geometry/aggregate roster unchanged). Keep these distinct future work items. No changes to Godot code. Next add actual end-to-end contract rights + commercial value standing, real staffing and reform choices, and player-controlled wartime settlement before reconnecting the crisis endgame. Test same state with multiple possible actions and adversarial/opportunistic responses. No desired fixed rock-paper-scissors cycle or forced conflict quota.
