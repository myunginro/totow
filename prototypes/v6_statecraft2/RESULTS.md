# Statecraft II — physical economic participation, objectives, and limited settlements

Design round following section 9 of v6_statecraft/RESULTS.md. Python prototypes only. This is not a finalized ruleset, a human playtest or changes to Godot. Reproduce from this directory: python coupled.py; python fixtures.py; python choices.py; python -m unittest -q. Final configured executions: 264 campaign factorial (11 variants * 4 worlds * 6 seeds), 64 campaign commitment-cost sensitivity, 576 broker, 512 foreign-investment, 288 terms, 192 asset denial, 96 maritime, 128 paired commercial-institution investment = **2,120** (328 multi-nation campaigns; 1,792 controlled cases), excluding superseded exploratory executions and tests. Controlled seeds sometimes yield near-identical fixtures because geography and resource endowments deliberately overridden. Not independent players. 16 new tests; total 133 across all predecessor and new suites. Existing campaign kernel receives only optional legal-candidate target-cell callback (default previously selected center); new behavior opt-in, not a rewrite. Summary CSVs saved; raw regenerable.

## Commercial operator economics

All market shipments allocate real residual physical capacity, source surplus, buyer need and money. Domestic allocations first; existing route permissions, hostilities, market access apply. Dijkstra quote includes leg cost and unique transit-nation fees, actual charged bill reconciles. Source-only reference receives all freight charge except fixed intermediary fee. Leg operators split freight charge among non-buyer edge owners (buyer internal leg cost excluded); tariff variant charges fixed .14 per eligible leg plus fee. Actual unique end-user delivery counted, no artificial wash trade; merchant service quantity split among third-party carriers for maturity diagnostic, no VP. Infrastructure upgrades change real route capacity. Fee and freight are transfers, not real operator upkeep; no endogenous freight pricing or ownership of individual route enterprises. Controls not exact predecessor whole-game replay because updated routing chooses actual quote.

Four-actor fixture, 8 seeds/cell, equal 3 capital project, no bypass/no disruption, fee .12:
| Charge | Project | Delivered (12 checks) | Broker end cash | Broker service receipts |
|---|---|---:|---:|---:|
| source | industry |27.60|12.93|1.73|
| source | route |38.14|10.12|3.12|
| legs | industry |27.60|18.69|7.49|
| legs | route |38.14|16.63|9.63|
| tariff | industry |27.60|15.95|4.75|
| tariff | route |40.71|16.08|9.08|
At fee .25 fixed tariff route/industry delivers 37.94/27.6, end cash 18.89/17.82. Capacity-linked leg route/industry 35.76/13.2, end cash 19.09/11.20. The latter profit is mostly due to poor alternate service crossing price ceiling, not a universal profit advantage. No bypass and higher fee can reward infrastructure; bypass nullifies intermediary fees and route investment return. Compare actual cash with alternate income from finite outside customer budget; no arbitrary points. A relatively transparent service tariff plus operating expense is worth further exploration; capacity-linked freight charge creates perverse revenue from poor quality routes, reject as final pricing. Buyer cash limits actual usage. Need endogenous bids, operator maintenance and investment capacity/reinvestment. Across 24 matched campaigns per variant, leg payment increases mean broker fees .226 -> .739 and trade .300 -> .321; score falls 29.27 -> 28.58. Not proof commercial nation wins. Diagnostic mature third-party service (>=.5 unique shared delivered units and >=2 external parties for 3 consecutive checks at game end) rare (control .083 countries/game, coupled .167); no additional standing applied. Current small graphs, existing domestic trade priority and service choice heuristics poorly support mature merchant specialization.

## Foreign rights in the actual solver

Funding a host extraction increment (+.30 capped) costs same generic capacity and cash as a factory alternative. After preparation, host retains physical enhancement permanently; right priority delivery at .35 plus freight, or royalty transfer only on output exported from concession group, never new goods/money. Host domestic allocation protected; capacity shared with all spot flows. Under war, embargo, damaged/inactive site, capture or outage right does not guarantee delivery. Paid project and active entitlement recorded separately; promised qty includes outage during entitlement. Consent heuristic: host receives permanent enhancement, projected productive increment >.25 and basic welfare condition, investor actual oil need, potential route, no duplicate site. Simultaneous site claims rejected and budgets recomputed, no duplicate licenses. Still not market-optimized host autonomous choice, no independent foreign legal ownership or escrow/restitution, not game-final.
Matched investor scarce, rich host, 8 seeds per cell:
| Project | horizon of right | Investor ending standing (open / outage) | cumulative output (open / outage) | right delivery (open / outage) |
|---|---:|---:|---:|---:|
| industry | n/a |20.02 / 20.13|41.72 / 33.23|0|
| physical offtake |9|16.89 / 21.65|44.00 / 37.07|5.85 / 2.60|
| physical offtake |15|19.46 / 21.65|45.09 / 37.07|7.80 / 4.55|
| royalty |9|16.97 / 21.65|46.05 / 37.07|0|
| royalty |15|19.93 / 21.65|47.14 / 37.07|0|
Host ending standing 13.82 without investment vs 16.27 funded. In outage condition final score can increase while cumulative output falls (timing/cash reserves and return to market matter). Longer rights avoid artificial expiration immediately before fixed game end; no claim that term should be 15 checks universally. Royalty income 7.05 open, 4.11 outage at 15, valuable where actual imports remain available through regional markets. Physical right secures priority during contest for exportable surplus, but this fixture has little external competing demand, so no universal superiority over royalty. Campaign rights 3.05 delivered / 13.35 promised/game, coupled 4.72/17.71; large underdelivery. Do not treat paper access as standing. Need competing claims, insurance/reserve protection and real direct/foreign company choice.

## Institutional specialization and soft friction

Previous training academy unchanged. New commercial institution accelerates paid foreign development by one check and allows two active licenses instead of one in limit experiment. Friction variant permits multiple licenses without institutional cap, additional concurrent coordination increases maturation delay. Logistics institution permits one extra physically connected job step from remaining post-market regional edge freight (.5 reserved), no free units; ordinary training/transport remains legacy aggregate and does not yet compete on every step. Specialized logistics unused in most campaigns (0.125 extra checks/game); commercial acceleration 1.29 checks/game coupled. Targeted services alone mean projects 10.79 vs control 7.58, score 28.79 vs 29.27; AI overinvests. Current commercial/logistics offerings not aligned sufficiently with real bottlenecks; no direct standing granted.
Paired first investment then actual legal foreign projects r3-8, same seed/capital, scarce investor no outage:
| Rule | First investment | Rights delivered | Subsequent projects | Ending score | Cumulative output |
|---|---|---:|---:|---:|---:|
| limit | factory |5.85|1|19.36|53.46|
| limit | academy |13.00|2|16.66|53.00|
| friction | factory |11.05|2|19.38|56.78|
| friction | academy |13.00|2|16.66|53.00|
With outage physical rights 2.6/9.75 (limit) or 7.8/9.75 (friction) factory/academy. Academy raises entitlements, but factory option richer and generally more productive; soft friction removes artificial reason to buy institution. Prefer friction-based design, *reject* balancing institution by arbitrary cap unless actual constraint demonstrated. Need competence enabling genuinely distinct services (multi-party pooled guarantee, joint foreign construction, temporary assignment of skilled staff), rather than multi-deal limit and marginal speed. Institution government/estate control not implemented, no additional generic currency.

## National will and costly new commitments

Maintains contextual memory and direct commands. National will changes only treasury cost of new mobilization/reinforcement (not existing output/army strength or legal attack orders); military estate regional alignment mildly mitigates. Strength 0/.5/1.5/3 maximum cash surcharge, bounded by actual low will. 8 matched 4-actor aggressive seeds per start/strength, developed start:
| Max surcharge | Battles | Captures | Arrivals | Low-will mobilization orders | Final cash |
|---|---:|---:|---:|---:|---:|
|0|36.38|7.50|17.00|13.50|32.98|
|.5|36.63|7.75|16.75|13.00|32.06|
|1.5|36.00|7.38|15.50|11.63|31.46|
|3|38.00|7.75|12.75|9.25|29.86|
Strong surcharge cut arrivals ~25% while battle count not reduced. War remains possible. Opening starts arrivals 17.88 ->14.5, low-will orders 8.25 ->5.13. Not sufficient war-ending mechanism; worthwhile material expression of political willingness. Avoid global morale penalties and punitive spiral. High tuning could push armies to fight without sufficient replacements; need deliberate negotiation and explicit options to recover cooperation. The commitment cost is only a proxy, not actual estate-operated capacity. Compare player alternatives volunteer estate compact, compensated industrial conversion, emergency finance, demobilization and limited peace. Do not establish surcharge values as final.

## Objectives and peace

Explicit target at first selected prepare/attack/blockade. Access aim if oil shortage and rich target, otherwise territorial; defender holds initially attacked site. Objective progress actual controlled land/active accessible source, actual received oil under relevant active right, or recovery/retention of original defended site; progress delta rather than every battle or territory gain. Goal remains even after temporary truce (risk old goal persistence; later explicit renegotiation and multiple objectives). Defense can succeed without expansion; no VP. Goal-only mean battles 18.08 vs control 18.38; little macro change. Success counts nondefense goals only, current goal selection heuristic simple, not optimal.

Term variant intentionally replaces legacy peace policy, not added extra free ceasefires. Bilateral continuation estimate depends on unfulfilled objective, actual readiness, will; explicit two-party consent. Offer cadence 2-check cooldown; status quo 5-check truce, funded .75 transfer + temporary offtake if source has surplus and route accessible under prospective peace, or return captured site in exchange for truce if holder has legal adjacent withdrawal and both accept. No free assets, rights or arbitrary forced surrender. Return switches current macro owner, not separate legal title; controlled hex ownership not serialized independently. Defending forces cannot be teleported. Fixed utility heuristics provisional; terms no bargaining on price or permanent title.
Controlled matched 6 seeds per cell (scripted will/ready, directly linked map):
- Both high will .75: unmet territorial or access claim not settled even with available oil.
- Attacker .50, defender .75, territorial demand: no peace; access demand with surplus: all accepted; 3.25 actual oil delivered over 5 checks. With no exportable oil no deal.
- Attacker .75, defender .25: with resource available access terms all accepted; absent supply none.
- Attacker .25 with territorial aim: all status quo accepted at both defender .25/.75; no free territorial award.
Campaigns: terms variant ~2.21 agreements/game vs old policy control 2.75 pacts; ~19.92 battles vs18.38. Coupled ~2.38 agreements; mean .75 site-return terms, **zero access settlements** in full campaigns (controlled cases work but emergent offers rarely physically meet criteria). Not a proof better war pacing. Control and term variant differ pact duration and acceptance rules; retain both as alternatives, explicitly compare lifetime of particular wars and actual settled objectives next. Need negotiated borders, signed access and actual obligation fulfillment, end of war separate from short ceasefire, player controlled offers. Current partial occupation legal title remains incomplete.

## Specific asset cells and maritime fragility

Each synthetic territory's investment locations fixed on distinct hexes (industry central; separate designated resource, junction and port hex), uses existing persistent local foothold proxy. While occupied, deny production at specific resource cell without giving attacker output, deny central factory use or degrade edges associated with link/port (15% remaining capacity). All economic evaluation scoped, restores actual enhancements/owner after evaluation; no damage erasure. Control can deny use before whole territory capture. Prior damage model still central/other and does not yet track degradation per enhancement; foothold persistence requires nearby objective army, not actual persistent global formation footprint or separate title. Stops at synthetic map layer.
8-seed controlled denied cell: oil loses 3 raw oil, no food/ore loss; ore only 3 ore; industry 4 output; link ~2.16 shared capacity; island port ~4.03 capacity, land-only port no effect. Releasing hold restores access if damage unchanged. Actual local asset target optional hook selects only legal adjacent candidate, resource objective directs advance toward oil instead of always center. Occurred 4 times total in 24 targeted campaign games; no meaningful overall difference vs coupled. Need actual player-directed target asset orders and campaign geometry before claiming viable targeting.
Actual sea-lane economic fixture, 8 matched seeds, importer oil shortage, alternate independently accessible source:
| Access situation | Oil imported single route / bypass | Output single route / bypass |
|---|---:|---:|
| open |2.995 / 4.974|3.078 / 4.962|
| source port held |.567 / 2.709|.765 / 2.805|
| single sea lane denied (20% remaining) |.756 / 2.898|.945 / 2.985|
No physical new naval combat; prior abstract blockade rules used in campaigns, controlled lane factor explicitly imposed. Independent alternate port reduces but doesn't eliminate shortage. Interruption could benefit another supplier. Asset control denial proper is promising; protect stocks/civilian goods and logistics, not one global naval supremacy modifier. Need true global hex/water map, separate asset condition, neutral investment and legal sovereignty, naval movement & escort, actual freight competition with all reinforcement steps.

## Integrated campaign comparison

All 11 variants x 4 worlds x 6 seeds (2/4/6 actors; continent and sea shortcut; opening/developed, map width 2/3; starts/count/topology partially covary). 24 checkpoints, matched fixed heuristics. Control new freight quote source-only and old conditional will/peace, no new rights/services/asset access. New components compared individually (rights variants also leg payment). No direct extra VP or endgame.

| Variant | Standing | Trade/check/actor | Battles | Captures | Agreements |
|---|---:|---:|---:|---:|---:|
| control |29.27 |.300|18.38|3.46|2.75|
| carrier |28.58|.321|18.92|3.50|2.63|
| rights |29.05|.347|19.38|3.88|2.79|
| goal |29.40|.319|18.08|3.38|2.67|
| terms |28.94|.296|19.92|3.96|2.21|
| assets |28.84|.298|19.13|3.88|2.92|
| cooperation |29.37|.313|18.33|3.42|2.71|
| services |28.79|.322|18.29|3.46|2.67|
| coupled |28.27|.337|19.63|4.04|2.38|
| targeted |28.27|.337|19.63|4.04|2.38|

Coupled trade rises ~12%, conflict not suppressed; lower mean standing and food .970 vs .977, institutional overinvestment persists. This is not calibrated victory or evidence each variant balanced. Scope/count sensitivity small samples, not independent playtest; new settlement and market policy changes affect other decisions, do not infer a causal link from aggregate rank.

## Next design decisions

- Keep regional automatic markets, transparent service tariffs, and strategically negotiated rights; avoid artificially limiting access just to create profitable middlemen. Actual operating costs, competitive rates, route ownership and useful durable service standing next. Distinguish foreign rights from ownership/royalties and value realized delivery rather than signed paper.
- Reject hard commercial license cap as final rule and avoid generic action gate. Institution value should be new coordination options and meaningful distinct services that justify real investment; estate involvement should provide actual available services, not blanket will stat.
- Keep contextual will; costly extra commitments are an actual player-facing lever but not decisive enough to end war alone. Alternative domestic bargains/terms should provide recovery and agency.
- Specific objectives and terms add agency, but terms need explicit offer/counteroffer grounded in real future benefit and goal priority. Test actual selected objective from several same-state alternatives; distinguish war initiation and ending. Stop scoring repeated pacts as successes.
- Keep asset-specific disruption design; targeted prototype does not yet provide freely chosen map hex orders, needs persistent global formation positions and true sea geography. Existing regional and territorial hierarchy remains.
- No deck/card implementation, legal title/ownership transfer system, dedicated private industrial authority, actual estate reform, equipment/manpower ledger, or endgame reattachment completed. No balancing conclusions for five-route standing until these are sufficiently functional.
