# Synthetic playtest 04 — National Ascendancy, defense, and trade commitments

## Scope

Three independent subagents played A (industrial), B (military), and C (commercial) to win. A facilitator adjudicated simultaneous orders and trades. Three complete games: X/Y were played in parallel from identical positions, with variable vs fixed end timing; Z deliberately changed the starting state and one military option. This is three games, not nine independent trials; the same agents saw both paired scenarios. No human playtest, no token-cost measurement, and no claim of statistical inference. Full public information, deterministic compact mechanics, no actual deck, naval units, fog, resource storage, or alternate fronts beyond two fields. Numbers are diagnostic.

## Shared rules for X/Y

R1 starts in a developed frontier. A owns Basin (2 oil, 2 standing), B has 1 oil, C owns Harbor (2 oil, its 2 site standing included in base). A and B each produce 2 ore; C produces no ore. All adjacent, only domestic production exportable, no stocks. Gold6 per nation +1 per resolved order round. Each checkpoint includes proposal/acceptance and actual resource delivery, then score and eligibility, public declaration if applicable, then simultaneous private orders unless final checkpoint. One offer per partner; reciprocal exchanges or gold prices negotiable. One-round binding nonaggression pacts prohibit prepare/assault against partner. No resale. If incompatible offers accepted, one per pair; resolve B-C before A-B then A-C to accommodate the stated fallback. No such ambiguous allocation changed the realized deals.

Standing: A base9 + Basin2 + existing refinery5 if oil>=2; B base10; C base10 + existing commerce engine4 after two consecutive checks receiving >=2 ore. New development max2 per nation, costs4, scores +3 each after two supplied checks after build; no separate military VP. A projects require oil2, B oil1, C ore2. Lost supply interrupts mature standing; projects need two supplied checkpoints after interruption. Captured fields score +2 and provide oil after two checkpoints, original owner immediately loses site standing. No extra orders after final checkpoint. Ties shared.

Cap A6 if oil2 else4, B5 if oil1 else3, C6 if ore2 else5. Two orders per player. Build4; repair2 clears field damage next checkpoint; fortify3 grants permanent +1 site defense from next checkpoint (max1); guard2 +2 defense; reinforce2 +2 defense requires guard. Prepare3 specifies enemy field, ready next round; assault3 strength3, optional support2 +2, requires prepared target and oil1 (or B oil2 in Z). Base defense2, ties defend. Successful breach damages field (oil2 becomes1); second consecutive success captures; failed/no assault resets breach; capture clears preparation and damage persists. Concurrent assaults resolve separately against same defense; no pooled allied force. B starts prepared against Basin, A/C unprepared. R1 A refinery already mature; A/C qualification streak0, B has two prior supported readiness checkpoints. A qualifies after two supplied checks; C after two ore2 deliveries; B if supplied and prepared. X any eligible nation can voluntarily declare one global non-resettable three-order-round countdown; otherwise auto-start R3 (final R6). Y fixed final checkpoint R5, no declaration.

## Actual paired X/Y games

| Checkpoint | Realized trade in both | A orders | B orders | C orders |
| --- | --- | --- | --- | --- |
| R1 | B 2 ore for C 2 oil, pact | guard Basin, fortify Basin | build1 | build1 |
| R2 | none | guard Basin, build1 | build2 | prepare Basin, guard Harbor |
| R3 X | none | guard, reinforce Basin | assault Basin+support | assault Basin+support |
| R3 Y | none | guard Basin, build2 | assault Basin+support | assault Basin+support |
| R4 X | none, final | — | — | — |
| R4 Y | none | guard, reinforce Basin | assault Basin+support | pass |
| R5 Y | none, final | — | — | — |

R1 X B declares from behind 10 vs A16 (C10); Y fixed. B deliberately builds rather than attacking, seeking to bluff pressure on Basin and mature two projects. A's fortification activates R2. C's offer to trade ore for gold without exporting oil was superseded by its acceptance of B reciprocal pact; A's attempted purchase of ore from B bundled with a pact was rejected. R2 A seeks purchase of all B ore/pact; B refuses it and refuses C's offer of 2 oil + 2 gold for ore2. A refuses C's fallback ore offer. R3 A offers C 2 gold for oil1+pact, C insists on ore; A refuses ore export, B rejects all. R4/R5 no mutually accepted offers.

R3 each attacker strength5. In X A defense7 (base2+fort1+guard2+reinforce2); Y defense5 (tie defends). Y R4 B assault5 fails against defense7. No breach, damage, capture or supply interruption in these two games. C abandons attack in Y R4 because it cannot win and attacking would only select another winner. A builds while guaranteeing defense with one guard order on R2 and in Y R3.

| Checkpoint | A X/Y | B X/Y | C X/Y |
| --- | ---: | ---: | ---: |
| R1 | 16 | 10 | 10 |
| R2 | 16 | 10 | 10 |
| R3 | 16 | 13 | 10 |
| R4 | 19 | 16 | 10 |
| R5 Y only | 22 | 16 | 10 |

Five assaults in paired games, all fail. X winner A19; Y winner A22. Fixed extra order cycle allowed second A project to mature; neither deadline solved B's inability to contest a fort+guard and C's lack of alternate input access. Scores and deterministic actions adjudicated by facilitator, not an automated simulation.

## Actual stressed game Z

Reset same players. Deliberate modifications: Basin already damaged (output1), fortified1, prior B breach. A has one mature project, B two, C one plus mature engine. All supplied at prior checkpoint. B needs oil2 for readiness/projects, produces1; C domestic ore1, needs ore2, produces oil2. A needs oil2; C can split exports to A/B, trade all to one, or withhold. C qualifies with total ore2 (one imported). All can qualify at R1 if supplied (and B prepared). B gets a one-use siege support tactic: total assault6 rather than5; same orders and cost, announced with orders. All other rules unchanged, except two-order-round shared countdown, automatic R2 if nobody declares. Any loss of supply deactivates projects and C engine; two supplied checks restore them. A's existing refinery5 resumes immediately once oil2 available, per original rule. A has at most one further project available, B no further projects, C one.

| Checkpoint | Realized trade | A orders | B orders | C orders |
| --- | --- | --- | --- | --- |
| R1 | B 1 ore for C 1 oil + pact | guard+reinforce Basin | assault+siege support | build2+guard Harbor |
| R2 | A 1 ore for C 1 oil + pact | repair Basin+guard | pass (unsupplied) | guard+pass |
| R3 | none (final) | — | — | — |

R1 A and B bid for C's entire oil output with ore and gold. C prefers B one-for-one with pact (B's accepted fallback); retains spare oil and withholds A supply. Standing A11 B16 C17. Both B and C independently declare, one shared final R3; C leads and B aims to capture already-breached Basin. A commits both orders to defense7, defeats siege6; B breach resets; no new damage or capture, siege expended.

R2 B offers C 3 gold for oil1+pact, refuses to supply C's ore. C rejects, supplies A instead (one-for-one pact; both accept). Standing A16 (refinery restored, project supplied check1), B10 (projects inactive due oil1), C17 (second project first supplied check). A's repair is safe because B is unsupplied and C bound by pact. R3 repaired Basin produces2, so A needs no C oil. C bids oil plus all available gold for ore1 from B, fallback A. A offers to buy B ore for 7 gold and refuses all C ore deals; B rejects every trade, stating it cannot win and won't choose the victor by giving a resource away. No deal. A19, B10, C10 (C's engine and both projects inactive). B had no mature standing possible from an R3 resupply alone. C's second project would have matured to C20 if ore delivered. No final orders. A wins.

## Supplemental decision vignette (not replayed)

At Z R2, C can demand a binding two-checkpoint agreement delivering one oil for one ore at R2 and R3, valid if domestic supplies exist. Asked agents independently:
- A rejects: known C20 beats A19; refusing and self-repair could beat both if B also withholds.
- B rejects: B16 would lose to C20; accepting removes any hope of altering result.
- C insists on two deliveries and offers a gold premium if needed. Accepting would guarantee C20 under frozen other decisions, but C predicts both rivals reject.

This demonstrates credibility alone cannot create a mutually beneficial deal under a terminal scoring cliff. It does NOT establish that longer contracts normally fail in a richer economy or that C would have lost under redesigned mechanics.

## Critical reading

1. **Defense is too cheap relative to attacking** in this miniature. A fortification+guard exactly matches maximum conventional attack, guarantees protection (ties defend), and leaves one order+4 capacity for development. Separate allied assaults cannot help. The one-use siege forced A to spend both orders and abandon repair/build for R1, a real opportunity cost; but one predictable tactic isn't enough for a whole warfare model. Preserve advantage of prepared defense, not permanent invulnerability paired with maximum growth. Test persistent siege pressure, multiple defended objectives, localized rather than universal protection, logistical cost, and credible economies of concentration; no direct VP for battles.
2. **Economic dependencies are too binary and concentrated.** C's entire economy depends on one missing ore unit or two imports; both rivals can deny all sources, at no domestic cost to themselves. In X/Y ore exports were not valuable enough to sellers after R1; in Z mutual oil dependency briefly created credible bargaining. When A repaired, leverage vanished. Trade should be mutually consequential, not a perpetual obligation or free standing bonus. Preserve refusal, alternatives and shifting alliances. Test partial production, resource substitution, alternative trade partners and access to scarce map deposits; stockpiles may bridge short interruptions but recurring supply should remain valuable.
3. **Final-checkpoint discontinuity and kingmaking risk.** C led at Z R2 (17 vs16), but a single final denial removed 7 mature standing and prevented a further +3. B could no longer win and could choose whether to deliver the ore that would let C win. B refused rather than gift. Gold was only useful to trade and therefore practically worthless at the last checkpoint. Trade should enable actual operation, not a separate VP payout. Test finite physical reserves procured beforehand, supply buffers, gradual shutdown/restart, contract commitments spanning lead times, and other useful spending options. Do not make trade automatically available or lock opponents into losing agreements. Final evaluation must still reflect actual degraded capability. A binding contract alone failed the independent R2 decision probe.
4. **Ascendancy timing itself had real decisions:** military declared from behind in X, while in Z a behind military and leading broker independently declared together; both legitimately triggered the same window. Yet the outcome depended more on the underlying war/supply rules than the countdown. The fixed control did not fix these problems. Keep common score, voluntary routes, non-resettable shared window and clock fallback as working hypothesis, not balanced system. Neither trial tested an actual choice to delay (all qualified participants chose declaration where it mattered); other tests needed.
5. **Agency and limits:** 6 assaults across 3 games; zero new damage/captures. The only field damage was pre-seeded in Z. No evidence of the desired sustained large conflict yet. A defended and developed, B threatened and attacked, C traded and eventually threatened, but B/C had few viable fallback decisions. Model had exact complete information, single guarded bottleneck, identical conventional assault ceilings, no fatigue, no reserves, gold low utility, no independent sourcing, no real decks. These constraints are deliberately coarse and may exaggerate dominant defense and embargo. Longer window alone not the next tuning lever.

## Next test proposal

Keep the ascendancy architecture. Before adding broad deck/card families, test a tiny shared economy with 3–4 economically differentiated vulnerable objectives, partial/alternative inputs, finite stockpiles procured at real opportunity cost, and trade partners with genuinely conflicting needs. Defender can protect a particular objective, not every approach with one cheap order; aggression needs persistent economic support. Test siege/attrition and maneuver separately. Use the same games in variants (A) local defense/cost plus alternative threat only, (B) supply buffering and alternate access only, (C) combined, with explicit matched order budgets and no extra score for warfare. Compare not just winners but whether each actor can threaten a rival, adapt to loss of supply, and choose among meaningful investments while preserving peaceful defense as a viable but not dominant strategy. Then revisit actual endgame timing and fog. No production changes recommended yet.
