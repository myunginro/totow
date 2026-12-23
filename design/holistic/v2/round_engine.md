# Round engine v2: simultaneous turns, no timing

Domain: the round structure, resolve steps, contest framework, failed orders, dispatches, timers, reveal, information, parity, determinism, eras and the Diet schedule, catch-up. Builds on `../simultaneous.md` (v1.1) and `../round_flow.md`, and replaces both where they differ.

## 1. What simultaneity breaks or changes
1. **Initiative, the Now/Order tags, Armed Reactions, Scout call-off and limit orders go.** Every "first in initiative wins" becomes a contest rule.
2. **Sequential mode retires.** Hot-seat, online and sim share one path: plan on a snapshot, then `resolve_round(plans)`.
3. **The single shared RNG and lockstep broadcast break.** `game_state.rng` is drawn in call order, and `net.gd` sends each command to every peer as it is made, which would leak hidden plans.
4. **Mid-resolve decisions can't exist.** Peace, ally calls, finds, war measures and Diet picks become dispatches or Plan-time choices.
5. **Catch-up loses its main lever**, and a hidden declaration plus a same-round attack is a blind ambush.
6. **A round takes the same time at 4 and 8 seats.** That is the point.

## 2. Proposal

### 2.1 The round (confidence: high)

| Phase | What happens | Timer |
|---|---|---|
| **Plan** | Answer dispatches, then plan: play cards, assign Works, set postures and Security, set market orders, write offers. Hidden. Ready locks you in. | 120 s (rounds 1–3), 150 s after; 6-min personal reserve |
| **Reveal** | Every plan flips at once | ~5 s |
| **Resolve** | Steps 0–7 below, watched together | 30–60 s, skippable per client |
| **Upkeep** | Ledger, Seas, Realm, War, World, Standings (round_flow §3.2 minus initiative) | ~15 s of banners |
| **Diet** | Rounds 3, 6, 9, 12 and 15: secret picks, revealed together. Final Session at 18 (no picks) | 90 s |

- **Standing orders persist.** Postures, Security, market orders and Works assignments carry over until you change them. An empty plan is never a disaster, and an AFK seat still defends itself.
- **You see your own plan's effects as you build it.** Deck actions (draw, cycle, prepare) happen when you play them, because they touch only your private hand. Your own yields (Work → Works, Harvest → goods) are previewed in a **plan ledger**. You can spend a previewed yield later in the same plan. That's budgeting, not timing.
- **Legality is checked against the snapshot** when you plan, and again at the order's step. Cross-step chains on your own orders are not allowed. For example, you can't Settle Y on the strength of a claim on X that is still pending. Adjacency, reach and bonuses read the snapshot.
- **All costs are escrowed at Lock.** A rival's steal takes from what you have left after escrow.
- **Readying early earns nothing.** The Ready flag is shown but carries no bonus. Timer expiry locks whatever draft you have.

### 2.2 Resolve steps (confidence: high on the order, medium on step 4's position)

Inside each step, **gather, then apply**: compute every effect from the state the step started with, then apply them all together. No step ever reads seat order. Steps run in this fixed order; mnemonic: *agree, build, claim, persuade, scheme, march, fight, trade*.

| # | Step | Contents | Collision rule |
|---|---|---|---|
| 0 | **Accords** | Dispatch answers, matched offers (§2.5), declarations from last round take effect, alliances join, Diet effects | Status changes only. Every later step reads the new war/peace map |
| 1 | **Home** | Work, Harvest, Build, Muster, Commission, Laws, own-land rites. Your own orders run in the order you queued them | None possible |
| 2 | **Claims** | Settle, Land Grant, Survey/Delve sites, unique wonder completion | Exclusive contest (§2.3) |
| 3 | **Influence** | Sway, Envoys, rites on neutrals, Patron changes | Additive: pushes sum per region, rivals cancel 1 for 1, the net leader moves 1 step |
| 4 | **Covert** | Operations, against the Security the target set in its own plan | Each op rolls on its own. A second op on the same target is +2 harder, regardless of who sent it |
| 5 | **Movement** | All armies and fleets move one region per tick, all at once | Meeting engagements: armies that enter the same region, or swap across one border, stop and fight there |
| 6 | **Battles** | All battles at once, then sieges, Storm, Pillage, Bombard, landings, but only where the attacker still stands | One battle per army per round. Support reads the positions after Movement |
| 7 | **Market** | All buy and sell orders net out. Everyone trades at the snapshot price, then the price moves by the net | Additive, no contest |

Voyage landings and Landfall stay in the Seas beat of Upkeep and use the exclusive contest. Rift closing in Realm is additive and cooperative.

**Why Covert comes before Movement:** sabotage and wall-sapping then matter to the same round's battles, which gives spies a pre-war job. Dossiers can't reveal plans that are already committed (§2.7).

### 2.3 The contest framework (confidence: high)

Every collision is one of two kinds. Other domains plug their numbers in; they don't invent new kinds.

- **Additive** (Influence, Market, sieges, Rift closing): everything sums. Nothing is lost by being in a crowd.
- **Exclusive** (Claims, Landfall, unique wonders, two armies entering an empty neutral region): each contender has a published **Stake**. Highest Stake wins.

| Contest | Stake |
|---|---|
| Claim (Settle, Land Grant, site) | Works bid + 1 if adjacent to your land at the snapshot (+1 Charted) |
| Landfall | Transports landing + Marines |
| Unique wonder completed the same round | Commission overpaid above cost |
| Occupying an empty region | Army strength |

**Tie-break: the Underdog rule.** A tie goes to the player with lower projected VP at the snapshot (the last Standings beat). If still tied, it goes to the player with fewer regions. If still tied, it's a **stand-off**: nobody wins and everyone is refunded as for a failed order. There is no Grievance and no Disputed status (simultaneous.md's "nobody, Disputed" rule is replaced). Standings show the order, so you always know who wins a tie.

**Bids are first-price with a partial loss.** The winner spends its whole bid. A loser's bid Works convert to Gold at 3:1, the same rate as unspent Works. So losing a bid costs about two-thirds of it. That makes overbidding a real cost in buildings you didn't build, which stops "always bid max". Bidding zero beyond adjacency is allowed and cheap.

### 2.4 Failed orders (confidence: high)

An order **fails** if it loses a contest, or if an earlier step made it impossible (target claimed, army dead, peace signed at step 0).
- Gold and goods are refunded. Lost Works bids → Gold at 3:1.
- **Energy is spent.** That's the price of a guess, and it stops shotgun claiming.
- The card **comes back as one of your next draws** from its own deck. It doesn't add to hand size. A card that fails twice in a row is discarded instead.
- An order that is only partly carried out (an army stopped by a meeting engagement) is not a failure.
- The Resolve summary lists each failed order with a one-line reason.

### 2.5 Dispatches and offers (confidence: high)

Everything that would interrupt arrives at the top of the next Plan. You answer it on the same timer.

| Dispatch | Default if unanswered |
|---|---|
| Find: pick 1 of 2–3 (or Retire) | Leftmost |
| Peace offer | Refuse (forced Accept at weariness 10) |
| Ally's call to war | Join |
| War-measure offer | None taken |
| Declaration against you | Notice only |

- **Offers are plan orders.** There are no live offers during Plan, which hot-seat couldn't support anyway. Chat is allowed online and binds nothing.
- **Matched offers execute at once.** If both sides submit compatible offers in the same Plan (white peace, identical terms, both proposing an alliance), they take effect at step 0 of that same round. Otherwise the recipient answers next Plan, and an accepted deal takes effect at that round's step 0. That handshake is the simultaneity-native way to deal.
- **Declarations take effect one round later.** A declaration is revealed at Reveal and war begins at step 0 of the next round. The target gets one full Plan, with the declaration known, to reposition, set postures, call its ally or offer terms. This removes blind ambush, helps the v1 problem of attackers winning 97%, and is a fixed delay rather than a race. Cost: about one round per war. (Confidence: medium. Military may prefer instant war; if so, the defender needs some other compensation.)

### 2.6 Timers and pacing (confidence: medium)

- **Online:** worst case about 18 × (150 + 45 + 15) s + 5 × 90 s ≈ 70 min of timers. Observed play should land at 75–100 min, because tables run under their timers but spend their reserves. Seat count barely matters.
- A seat that misses two timers in a row is played by the CPU until its player acts again.
- The next Plan timer starts when every client has watched or skipped the Resolve, or after 60 s at most.
- **Hot-seat:** each human plans in turn behind a "pass the device" screen, with 90 s each. Then the Reveal plays on the shared screen. Rules are identical, but wall time grows with the number of humans: about 2 h for 4 humans. Recommend at most 4 humans, with CPUs filling the other seats.
- **18 rounds stays.** A 12-round Quick game is a later option.

### 2.7 Hidden and public information (confidence: medium-high)

| Public (snapshot) | Hidden |
|---|---|
| Map, owners, armies (unit count and type), fleets, walls, Influence pips | Hand contents |
| Gold, goods, Renown, Energy maximum, deck and hand sizes | Postures and Security settings |
| **Works capacity**: the most Works a rival could raise this round | Market orders, offers, the whole plan until Reveal |
| Wars, alliances, relations, pending declarations, projected VP by source | Agents abroad (Intrigue's rules) |

- **Contested markers.** When you target something, the UI shows which rivals could reach it this round and their maximum Stake. That's enough to plan, while intent stays a real guess.
- **Dossier** is the one legal peek: it shows the target's hand and standing postures at the snapshot, never its committed plan.
- **Reveal shows everything except Covert orders.** Covert orders flip face-down; you see only their effects. Attribution happens only when an operation is Exposed.

### 2.8 The Reveal presentation (confidence: medium)
1. **Plan board (3 s):** one row per nation, its cards face up.
2. **Map intent layer:** claim flags, influence arrows, army paths; contested targets pulse.
3. **Steps play in order** under one-line banners; empty steps are skipped. Contests show a chip ("Hollmark: Rhenwald 3 vs Vantaro 2 → Rhenwald"). Battles highlight their cell of the approach/posture card. Swaps animate at the border. A melee gets one line per side.
4. **Your ledger card:** what succeeded, what failed and why, refunds, dispatches waiting. It stays open into the next Plan.

### 2.9 Determinism, RNG, parity (confidence: high)

- **`resolve_round(snapshot, plans, round_seed)` is pure.** The same inputs always give the same state on every peer, in hot-seat and in the sim.
- **Keyed RNG streams replace the single `rng`.** Each random draw is `hash(game_seed, round, purpose, key)`, keyed by battle region, (op owner, target), (seat, deck), or haven. Adding a draw anywhere then never shifts the others, so sim batches stay comparable across versions.
- **Order independence is enforced** by gather-then-apply, plus a test: permute the seat ids and the outcome must be identical up to relabelling.
- **Online uses commit-reveal.**
  - At Ready, each client sends `hash(plan + salt)`.
  - Once all commitments are in, the host included, every client sends its plaintext plan. Peers verify the plans against the hashes, and then all resolve locally.
  - The per-round state hash check stays.
  - CPU randomness is seeded from a host secret that is committed at round start and revealed at Reveal, so a modified client can't precompute CPU plans.
- **CPU (`Brain.plan(snapshot, seat)`)** never sees rival plans. For each contestable target, it predicts rivals' likely targets by running a cheap one-ply version of their own Brain on the snapshot. It then best-responds: bid the predicted rival Stake + 1 when the target is worth it, otherwise go elsewhere. It mixes postures and bids with noise from its own seat stream, so it can't be read.

### 2.10 Eras, Diet, Energy (confidence: medium)

- **Eras stay:** Dawn 1–3, Ambition 4–9, Iron 10–15, Twilight 16–18. The Dawn truce stays: no declarations can be planned before round 3, so the earliest war starts at step 0 of round 4.
- **The Diet stays its own phase** after Upkeep. Picks only touch your own estates, so there is no contest. simultaneous.md's "two nations want the same Minister" case can't occur unless Society makes Ministers a shared pool.
- **4th Energy:**
  - It comes from your first Minister, from Diet 6, or earlier through Early Minister (2 Renown).
  - I keep the **round-10 floor** (everyone has 4 from Iron). That disagrees with the v1 review, but trailing-first initiative is gone and the floor is the cheapest remaining catch-up.
  - Society owns the final call.

### 2.11 Catch-up without initiative (confidence: medium)
The Underdog tie-break; the Concert of Powers (a Balance casus belli against a leader 5+ VP ahead at a Diet); two-front relief and Last Bastion (round_flow §3.4); the one-round declaration notice; the round-10 Energy floor; and a public snapshot, so a coalition can read the leader's capacity and coordinate by chat and matched offers. Not added: a Stake bonus for trailing nations. It would distort every contest, and the tie-break is enough.

## 3. Interfaces

- **Military:**
  - I give: the step order, meeting engagements, one battle per army per round, one-round declarations, matched peace.
  - I need: a melee rule that doesn't depend on order. Default proposal: each side deals damage split across its enemies in proportion to their strength.
  - I need: a swap rule (loser returns to its origin; winner enters).
  - I need: standing postures that persist.
- **Economy:** the market nets in step 7 at the snapshot price. Costs are escrowed. Lost Works bids → Gold 3:1. Works capacity is a public number.
- **Growth/map:** I need the Claim Stake formula confirmed, the Charted bonus, and the Landfall Stake.
- **Arcane/intrigue:** I give the Covert step 4, face-down reveal, Security set in Plan, keyed op RNG, and Dossier showing the hand but not the plan.
- **Society:** the Diet phase, the 4th-Energy floor (contested), Final Session at 18.
- **Scoring:** a projected-VP function at the snapshot, used by the tie-break, the Concert and the HUD.
- **Cards:** no tags; failed cards come back as a next draw; deck actions happen at once in Plan.
- **Nations:** any power that says "first", "before others", "on another's turn" or uses initiative must be rewritten as a Stake bonus or a Plan-time choice.

## 4. Offsets

| Mechanic | A non-pursuer… | Against an all-in player… |
|---|---|---|
| Claim bidding | Takes uncontested land; adjacency +1 already beats an equal bid from afar | A heavy bidder's Works show in its capacity: let it overpay, and build meanwhile |
| Declarations | Gets a full Plan's notice | Set Hold postures, call an ally, offer matched white peace |
| Covert | Sets Security in Plan; it persists | A second op on you is +2 harder |
| Dispatches | Defaults are safe | — |
| Underdog rule | Leaders avoid contested targets | Trailing players can contest at equal Stake and win |

## 5. Cuts and simplifications

- Cut: initiative and seat rotation, the Now/Order/Armed tags, Armed Reactions, the Scout call-off, limit orders, live offers during Plan, sequential mode.
- Cut: "nobody/Disputed" ties with their Grievance; the stand-off is now only the last fallback.
- Cut: melee target picking (a fixed rule replaces it); "Prepare 1" on fizzle (the card comes back instead).
- Merged: the 25 silent end-round sub-steps into 6 Upkeep beats.

## 6. Test targets for the sim

| Stat | Target |
|---|---|
| `orders_failed` / orders | 5–12% |
| Claims contested (rounds 1–8, 6 seats) | 15–30% of claims |
| Contests settled by tie-break | under 15%; stand-offs under 3% |
| Lost-bid Works per nation per game | 3–10 |
| Home-only plans (nothing contestable) | 20–45% of seat-rounds; over 60% means turtling dominates |
| Seat-permutation invariance | 100% |
| Replay hash match | 100% |
| Melees per game | under 1.5; swap battles 1–4 |
| Peaces by matched offer | 30–60% |
| Attacker battle wins | 60–70% (with notice) |
| Winner within 4 VP of second | at least 50% |
| Round-12 leader wins (4 seats) | 45–60% |
| Lead changes after round 6 | 2–4 |
| Human tests: median Plan time | 70–110 s; game 75–100 min at 6 seats |

New stats: `claims_contested`, `ties_underdog`, `standoffs`, `bid_works_lost`, `orders_failed_by_reason`, `matched_offers`, `home_only_plans`, `melees`, `swap_battles`, `decl_to_first_battle`.

## 7. Risks and open questions

1. **One-round declaration notice vs instant war** (medium). Notice slows wars and favours the defender. Watch attacker win rate and wars per game (v1: 1.7). If wars drop below 1.2, allow instant war at the cost of a Grievance.
2. **Bid discipline.** If the CPU or players always bid capacity, raise the loss: lost Works → Gold at 4:1, or nothing.
3. **Covert before Movement** might let sabotage decide too many sieges. Fallback: move Covert to after Battles.
4. **Underdog round 1:** everyone is at 0 VP, so ties fall to region count and then stand-off. Watch round 1–2 stand-offs.
5. **Hot-seat length** at 5+ humans. That's a format limit, not a rule fix.
6. **Plan load at 150 s** with dispatches, postures, market and cards. Standing orders are the relief valve; measure in human tests.
7. **The 4th-Energy floor** is contested with Society and the v1 review.
