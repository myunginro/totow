# Simultaneous turns, no timing mechanics (v1.1)

Decided by the user, 2026-12-19: no Reaction cards and no mechanics that depend on timing. Every seat plans at once and the whole round resolves together.

## Principles
1. Everyone plans against the same snapshot of the world (the start of the round).
2. Every card played is an order. There are no Now/Order tags, no initiative, no seat order, no "first come".
3. All orders reveal and resolve together. The engine applies them in a fixed sequence of steps by kind (below), but which player acts first never matters: inside a step everything happens at once.
4. When two orders want the same thing, a published contest rule decides, never timing. Ties go to the player lower in projected VP (the old "trailing first" lives on only as a tie-break).
5. Nothing interrupts the resolve. Decisions it creates (finds, peace offers, calls to arms, war measures) arrive as dispatches at the start of the next Plan.

## The round
| Phase | What happens |
|---|---|
| Dispatches | Answer last round's finds, offers and calls (part of Plan, same timer) |
| Plan | Simultaneous, hidden. Play cards, set postures, set market orders, assign Works. Ready locks you in. Timers: 120 s (rounds 1–3), 150 s after; Diet 90 s; 6-minute personal reserve |
| Reveal | All plans flip at once on the shared map |
| Resolve | The fixed steps below, watched together (30–60 s) |
| Upkeep | Ledger, Market, Seas, Realm, War, World, Diet, Standings (unchanged from round_flow §3.2, minus initiative) |

## Resolve steps (fixed, by kind)
1. **Home.** Everything that only touches your own realm: Work, Harvest, Build, Muster, Commission, Laws, rites on your own land, deck actions. Cannot conflict.
2. **Claims.** Settle and Land Grant into wild land, Survey/Delve sites, voyage launches. Contest: the higher Claim wins, where Claim = Works committed + 1 if adjacent to your existing land. Tie: nobody gets it; the region becomes Disputed (a Grievance for both).
3. **Influence.** All Sways, Envoys and rites on neutrals add up per region. Rival pushes cancel one for one; the net leader advances one step. Spy operations roll against the target's Security as set in its own Plan.
4. **Movement.** All armies and fleets move at once, one region per tick (Forced March gives an extra tick). Armies entering the same region, or swapping regions across one border, meet and fight there. Three or more sides form a melee: each side picks one enemy to target in its posture order.
5. **Battles.** Postures were chosen in Plan and are revealed together (the Assault/Flank vs Hold/Counter/Withdraw table is a simultaneous guess, not a timing trick). Sieges, Pillage and Bombardment apply after battles, only if the attacker still stands.
6. **Market.** All buy and sell orders net out; everyone trades at the round's single price, then the price moves by the net.

## Orders that fail
If a contest or a battle makes an order impossible (the region was claimed, the army died), the order fails. Its Gold and goods are refunded and the card returns to your hand next round (it gains Retain once). The Energy is spent.

## Card changes
- Reaction keyword: removed.
- Change of Orders: cut. Replaced by **Staff College** (Army, R, 1): an army of yours gains +1 edge in any posture this round; Retain.
- Black Chamber: rewritten to a planned defence (Chancery, C, 0): +3 Security until the end of next round; upgraded +5.
- Speculation: no limit order; buy or sell up to 3 at the round's single price (+1 sell bonus unchanged).
- Scout's call-off contingency: removed. Scouting an army reveals its strength now and gives +1 edge against it this round.
- Retain and Exhaust stay: they are hand management, not timing.

## Other rulings carried with this change
- 4th Energy: earnable from a round-6 Minister; Early Minister (2 Renown) lowers Support to 4; everyone has 4 from round 10 as catch-up.
- Loyalty "Hold"/"Order" renamed **Grip**.
- Diet votes and picks are secret and revealed together. Two nations wanting the same Minister: higher Support wins, tie to the trailing nation.

## Engine and CPU
- One code path for online, hot-seat and the sim batch: every seat (human or CPU) plans on the snapshot, then `rules.resolve_round(plans)` runs the six steps. Sequential mode is retired.
- Per-player RNG streams; the resolve is deterministic from (snapshot, plans, seed).
- CPU (`Brain.plan`) discounts contested targets by the rival Claim it can see from the snapshot, and bids Works on claims it cares about.
- New stats: `claims_contested`, `claims_tied`, `orders_failed`, `melees`, `swap_battles`.

## Risks
- Blind Claim bidding could waste Works; watch `claims_tied` and failed-order rates (target under 10% of orders).
- Swap battles may surprise players; the reveal animation must show both armies meeting at the border.
- Melees with three or more sides need a clear one-line readout.
