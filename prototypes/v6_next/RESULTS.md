# V6 coupled mechanics falsification round

Status: isolated extension of previous Python labs, not the Godot game. Reproduce from this directory: `python campaign_lab.py` (all 18 variants at 22 checkpoints plus two variants at 14/30); `python civil_lab.py`, `python concessions.py`, `python estate_choices.py`, `python -m unittest -q`. Raw CSVs regenerate; summaries committed. No old source module edited. All quantities and combat are fictional game abstractions.

Final reported executions: 2,112 paired/mirrored campaign games (18*3 matchups*2 starts*8 seeds*2 mirrored seats at 22 checkpoints = 1,728, plus 384 horizon controls). 288 merchant cases, 192 institutional cases, 192 foreign investment cases, 192 estate choices. **2,976 total** configured runs; repeats of fixed control setups and shared geography mean not independent player observations. 11 new tests and 107 across all suites. Earlier controlled aftermath evaluations excluded. All variants retain the underlying economic material/gold conservation; new client-side payments are explicit transfers. This is a heuristic/scenario test, not human playtesting or a statistical proof of balance.

## Combat triangle diagnostic: starting situation, timing, policy and reversibility

**Design acceptance criterion:** the triangle is not a compulsory cyclic win rule or target win percentage. Attack, defense, investment, trade and waiting should each be advantageous in legible circumstances. Compare incremental payoff against actual feasible alternatives and changing states, including deliberate shifts between postures. Mirrored fixed-policy matchups diagnose blind spots, but are not the success metric. A dominant exchange or a mechanically mandatory response is undesirable even if the aggregate triangle appears balanced.

Same reference fast-footprint configuration and 8 new mirrored seeds (16 games per start/matchup). First named strategy's win percentage. Margin is its standing versus opponent, not military score.

| Variant | Defense > attack opening/developed | Greed > defense opening/developed | Attack > greed opening/developed | Captures/game |
| --- | --- | --- | --- | ---: |
| Reference | 81/19 | 56/62 | 44/81 | 2.06 |
| Fort modifier 2.5x | 75/25 | 56/62 | 31/75 | 1.42 |
| Local screen | 81/19 | 56/56 | 44/75 | 1.98 |
| Cohesion retreat | 81/19 | 62/56 | 38/75 | 1.82 |
| Screen + retreat | 81/19 | 62/56 | 38/75 | 1.82 |
| Regional muster | 50/38 | 56/56 | 50/81 | 2.06 |
| Distinct commitment policy | 62/31 | 94/56 | 31/88 | 1.78 |
| Reclaim/counter | 81/25 | 56/62 | 44/75 | 2.15 |
| Asset guard + screen + reclaim | 81/31 | 50/69 | 44/75 | 2.58 |
| Coupled screen/retreat/muster/commit | 44/31 | 88/50 | 31/81 | 1.59 |
| Coupled costly attack | 62/25 | 94/62 | 38/81 | 1.44 |

Opening-vs-developed difference survives stronger fortifications, screening and retreat. It also persists at 14/30 checkpoints: reference defense-aggression opening/developed 75/19 at 14, 69/25 at 30; aggression-greed 31/69 and 44/81. Starting developed-frontier formations at capital instead of border and standardizing one line formation increases defense-aggression to 31%, but greed-defense falls to 31%. Two line armies at home do not fix defense (19%). Six-checkpoint no-attack diagnostic improves defense-aggression to 25%, not a fix; do not add mandatory peace solely on evidence. Opening-force variants do not change original peaceful start, so duplicated controls not independent. Developed starts differ in assets, ownership, proximity and available troops; not causal proof of timing alone.

A discoverable structural bug: base option generator excludes enemy sites under integration, including recent enemy captures. New paid recapture options let a previously committed, ready reserve skip setup via a predeclared order, while unprepared forces need a setup order. Actual local combat still resolves; no free attacks. Reclaim lowers developed defender mean losing margin -8.34 -> -3.40; combined screen, selective asset guard and reclaim -> -2.60. Increased total territorial captures 198 -> 248 in 96 games; counter orders 76. Next test stable local ownership, contested economic access, actual support and preparation windows, selective reserve coverage, direct counterclaims, and adaptive transition policies. Not an established RPS equilibrium; current heuristics also imperfect. No universal attack or defense modifier candidate.

Recruitment: same paid budget as old actions, active connected capital or linked factory hub, 2 checkpoints preparation, one owned reachable land edge per checkpoint, reinforce existing units with moving destination, lost queue if source/transport location captured or destination formation destroyed, two concurrent jobs per actor. 685 orders, 583 arrived, 36 lost, 66 still pending, 553 delayed job-checkpoints (not unique jobs) in 96 muster games. Queued reinforcements use prior aggregate size, not individual persistent rosters; no equipment/manpower ledger beyond inherited costs, no actual competing network tonnage for transport, no fleet routes or local training throughput. Need both conserved equipment/personnel and prediction UI before accepting final logistics. Equal paid orders may reserve extra capacity from cash as in parent, never new money. 
Cohesion: persistent formation cohesion, recovery when not fighting, physical owned adjacent fallback with readiness lock. Screen loans one local contingent once; no cross-territory teleport. Paid explicit follow-through order can gain one additional connected hex only if defender withdrew and no other defender remains. 48 rout withdrawals and 5 exploits in screen+retreat variant; captures 175 vs 198 reference. Small incidence and no faster conquest overall. Reject using routing alone to fix movement. Current local geometry incomplete; fallback still macro territory, screen uses inferred template and support not a globally persisted shared roster, no separate attrition per constituent, simultaneous competition sequential approximation. Need local control of assets and regroup before further numerical sweeps.

## Commercial network economics and investment

Merchant fixture: actual conserved contract deliveries through linked territory; direct routes preferred and no forced exports of imports. Fixed demand and transit consent, broker fee bounded by buyer reservation price 1.5 (goods price 1), capacity cap from office network. Equal paid capital choice service office or factory; then broker invests in existing economy, other participants held fixed. No independent commercial standing added.

Example 12 matched seeds, capacity 1.5, fee 35%, no bypass:
| Project | Delivered fraction | Broker receipts | Broker standing | Buyer standing | Buyer cumulative output |
| --- | ---: | ---: | ---: | ---: | ---: |
| Industry | .600 | 6.30 | 14.65 | 16.45 | 28.59 |
| Service | .754 | 7.92 | 14.78 | 20.07 | 35.38 |
| Service, direct bypass | .768 | 0 | 14.78 | 20.07 | 36.00 |

At fee 65% the buyer rejects all brokered shipments (reservation price crossed); at 10% service fee receipts 2.26 with same throughput .754. Office investment clearly helps trade but own standing barely moves; client captures more developmental benefit. Direct route reduces broker income to zero in this fixture. Service fees are transfers (not new gold) and consume real route capacity; office cap applies only to transit, not domestic routing. Exogenous fixed reservations and willingness do not prove market-clearing price or autonomous commerce viability. Advance service capacity, competing routes, contract choice. Reject gross turnover/fee as direct VP; consider mature useful traffic infrastructure and foreign claims with current operation, not bilateral token trade. Need actual competing route prices and continued services demanded by others, market investment AI, and scoring calibration.

Foreign concession: investor pays same cost as domestic factory to finance host-owned factory; after activation receives capped share of actual attributable group output tax, explicit treasury transfer. Host consents only up to share .65, rejected deal falls back to domestic. Cancellation at checkpoint 8 stops royalties but not host ownership/production. At share .60 without input scarcity, domestic/foreign investor final standing 49.49/49.49, gold 36.63/39.74; host standing 23.25/25.15, royalties 2.30. Cancel reduces receipts .96 and gold 38.39. Under domestic oil scarcity, investor standing 19.05 domestic vs 17.78 foreign, royalties 2.30 cannot substitute for usable input or production. Host receives productive benefit; foreign investor's direct incentives weak with tax-only claims. Test physical offtake rights, finite foreign infrastructure ownership, consent/refusal/breach and compensation. Investment prices/returns provisional, investors follow heuristic and host willingness ceiling is exogenous, no general financial system.

## Institutions and estates

Paid institution (same project capital cost as factory) matures after two checkpoints, capacity one actual domestic integration support per checkpoint, or consensual foreign assistance when no domestic needs; paid service .6 treasury transfer only on eligible connected region, active pact. Exogenous consent prevents unwanted effect. Conditional estate endorsement of actual linked capital enables one local integration action (not direct standing); choosing link rather than another factory is real investment choice. Sixteen paired seeds per cell.
| Choice, estate conditional and partner consenting | Own standing | Partner cumulative output | Service |
| --- | ---: | ---: | --- |
| Industrial projects | 28.24 | 33.00 | none |
| Domestic institution | 26.64 | 32.85 | local |
| Shared institution | 26.68 | 35.95 | 2 foreign supports |

Without pact no external assistance. In simple institutional model, useful organizational action improves timing and external output but factory path still wins current score. Can create actual non-factory capabilities, but only integration tested; need independent institutional benefits, credible diplomacy choices and durable institutional maturity beyond industrial score rather than unconditional bonuses. Estate endorsement in this institution fixture is forced investment branch, not independent chooser. No proof of political game playability.

Separate territorial estate choice: one paid charter, two accessible neutral sites: estate completion vs richer oil region, equal sponsors and no direct estate VP. 8 shared seeds per cell, 2 integration times, two deposit values; forced choices plus a transparent heuristic. Endorsement advances incorporation one checkpoint once and is available only for matching territory. Under high oil (5.0) and slow integration (5), estate with support 19.87 standing vs oil 28.25; adaptive choice takes estate 50% without support, 75% with support, standing 23.71 -> 22.21. Under low oil (1.4), slow integration, supported estate 19.87 vs oil 16.36; adaptive takes estate 100% with support vs 62.5% without. Support does not always maximize economic payoff; rich resource remains attractive even though policy overweights endorsement. Incentive genuinely orthogonal, but an intentionally weak heuristic can make bad choices; no optimal decision claim. Test multiple estates, competing claimants, alternative bargains, changing constituency influence. No separate approval meters or generic quest points.

## Next design gate
- Preserve direct commands. Local control and exploitation need global-hex representation and persistent positions, exact reachable supply and legal partial occupation, not more flat bonuses. Compare prepared reserves and explicit reactive counterclaims, adaptive investment shifts, equal assets, actual opportunity/foregone growth. 
- Use regional muster queues with real local preparation and delivery, but test actual constituent replacement/manpower/equipment accounts next. Avoid making unit delivery a second micromanagement game.
- Prototype **physical commercial rights/foreign offtake** and voluntary shared services. Give active commercial capability a defensible scoring basis, but no reward for transaction count; compare profitability both sides and relative standing against neutral rivals.
- Institutions/estates should grant sustained non-industrial capabilities and negotiation options, with support changing from real investments and regional interests. Test real player/agent selection and conflicting priorities rather than scripted endorsement only. 
- Then reconnect active/mature/permanent milestones and multi-route common crisis. No production changes, no fully integrated endgame test here, no final card mechanics.
