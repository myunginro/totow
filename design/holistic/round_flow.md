# Round flow, pacing and currencies: holistic pass, round 2

Designer: round flow, pacing, currencies. This builds on MERGED_v1.md and changes none of its decisions. It adds one light module that the merged doc deferred (§3.6, the great powers' decline) and flags it. It also renames four terms because the merged doc uses each of them for two different things (§3.8).

## 1. Current state

**Turn structure** (`match.gd: _begin_round / next_turn`, `rules.gd: start_turn / end_turn / end_round`). Turns are strictly sequential. The first seat rotates each round (`r0 = (turn-1) % seats`). A turn draws to 5 cards, sets Energy (3, or 4 once `p.fourth` is set), refills mages, and gives passive Works. At end of turn, issues bite, the hand is discarded and leftover Works convert to Gold at 3:1. That conversion is large: `works_to_gold` is about 173 Gold per game, roughly 2.4 Gold per nation per round. Networking is lockstep over ENet: commands are relayed and a state hash is checked each turn (`net.gd`).

**End of round** (`rules.gd: end_round`) runs about 25 silent sub-steps (per-player economy, estates and petitions, then market, voyages, Veil, pirates, unrest, war, garrisons, award reveal, final scoring at 18), with no beat a player can feel.

**Stats** (Python reference, 4 seats, per game):

| Measure | Value |
|---|---|
| Turns | 72 |
| Energy spent | 2.8 per turn |
| Wars declared | 1.7 |
| War length | 3.1 rounds |
| Contact (neighbours of 3 possible) | 2.2 at round 6, 3.4 at round 12, 3.6 at round 18 |
| Land per nation | 7.5 at round 4, 10.6 at round 8, 12.6 at round 12, 14 at round 16 |
| Pirate brigs alive | 1 at round 4, 2.5 at round 10, 3.8 at round 16 |
| Pirate skim | 0.36 Gold per game |

Pirates are decor: skim is 0.36 Gold per game and the Godot build sinks about 4.7 pirate ships a game. Renown spending is `renown_cure` 3.4 plus `renown_estate` 1.7 per game in total, about 4 Renown per nation. No stat records final margins, lead changes or VP by round, so the merged doc's close-game targets can't be checked yet.

**World generation** (`worldgen.gd`, exported worlds). Regions: 4 seats 108 (27 per seat), 6 seats 151 (25), 8 seats 190 (24). Far-shore regions: 32, 36 and 35, which is 8, 6 and 4.4 per seat, so far land shrinks sharply at 8 seats. Wild home land per seat falls from 14 to 11.5. Great-power regions (14 at 4 seats, 21 at 6–8) sit inert for the whole game.

## 2. Problems (scored against the six criteria)

1. **Sequential turns don't fit online play at 4–8 seats** (comprehensible: yes; integrated: no, because the format breaks). Two hours over 18 rounds is about 6.5 minutes a round. At 8 seats that leaves about 45 seconds per turn, and each player waits more than 5 minutes between turns. Even at 4 seats it's 90 seconds of play against 4.5 minutes of waiting. This is the single biggest risk to the game's feel.
2. **The round has no shape.** About 25 sub-steps run silently. The player sees "End of round, VP: …" and never feels a harvest, a market, a Diet or a reckoning.
3. **Pacing is a list of unrelated unlock rounds**: 4 (units, neutral attacks), 5 (Monitor, annex), 10 (Landship, Ironclad), Diets at 3/6/9/12/15, and a 4th Energy whenever it comes. Nobody can hold that in their head (fails comprehensible).
4. **The Diet at 15 has no successor.** Petitions are "due by the next Diet", but there is no Diet after 15, so the last petitions never resolve.
5. **Brakes are piecemeal.** Embargo (only against traders), Grievance (only against aggressors), the alliance break and caps exist, but there's no general answer to "one nation is winning". There's also nothing for a nation that has been crippled, for example capital lost or ground down by weariness, which is practically eliminated with 8 rounds left.
6. **Renown is a currency with no design.** About 12 sources and 6 sinks were added ad hoc, the cap is 15, and it has no identity (fails interesting and decision space).
7. **Pirates and the great powers do nothing for pacing** (fail impactful).
8. **Name collisions** in the merged doc: Works is both a resource and a Ledger; Support is both an estate score and an army posture; Grievance is both a casus belli and an estate's −1 agenda; Hold is both a posture and loyalty's defence value; strain is both Veil strain and loyalty strain.

## 3. Proposal

### 3.1 Simultaneous planning with ordered resolution (confidence: high on the idea, medium on the timers)

Every round has three phases.

**Plan (simultaneous, everyone at once).** You play your hand against a snapshot of the world at the start of the round. Every card face carries one of two timing tags:
- **Now**: affects only you and resolves immediately in your own view. Examples: Work, Harvest, Build, Muster, Commission, Laws, prepare/draw, most rites, setting postures and standing market orders.
- **Order**: touches something another player could also touch. It is queued with its target and resolves later. Examples: Settle into wild land, Sail (launch), Sway, Survey/Delve, march and attack, Invest a siege, Pillage, Infiltrate and operations, Embargo, rites that target a rival, and opening a route to a rival.

Energy is paid when you queue the card. When you press Ready the round locks your plan. When everyone is ready, or the timer runs out, the round moves on.

**Resolve (watched together, about 30–60 seconds).**
1. All Now plays apply, in seat order. They cannot interact, so the order doesn't matter, which keeps lockstep deterministic.
2. Orders resolve in **passes**: each pass, every player in initiative order resolves their next Order (your own Orders keep the order you queued them in).
3. An Order whose target is gone or illegal **fizzles**. Its Gold and goods are refunded and you Prepare 1 card next round. Two settlers racing for the same wild region is the normal case: the first in initiative wins.
4. Battles play out on the shared camera. Postures were set during Plan, which is exactly what the merged posture system needs: hidden, pre-committed, revealed on contact.

**Rule: resolution never waits for a human.** Every choice that today would interrupt arrives as a **dispatch** at the start of the next Plan phase:
- exploration finds (pick 1 of 2–3)
- an ally's call to join a war
- peace offers to accept or refuse
- war-measure offers

The Scout call-off becomes a contingency set while planning: "call off if they Hold / Counter / Withdraw". If the attack is called off, the Energy is lost but the Order counts as fizzled.

**Initiative: the lowest projected VP goes first; ties go to the higher Renown, then rotation.** It's a visible, two-word catch-up rule ("trailing first") that only matters when targets are contested. It replaces `match.gd`'s rotation.

**Timers.**

| Phase | Time |
|---|---|
| Plan, rounds 1–3 | 120 s |
| Plan, later rounds | 150 s |
| Diet | 75 s |
| Personal reserve | 6 min per game, a chess-clock bank for big turns |

Players who miss two timers in a row are taken over by the CPU until they act again.

**Estimated length:** 18 × (150 s Plan + 45 s Resolve + 20 s end of round) plus 5 × 75 s Diets plus reserve and setup ≈ 85–100 minutes at any seat count. That's inside 2 hours, with slack for an 8-seat table that uses its reserves.

**While waiting:** early finishers read dossiers, set market orders, draft proposals or chat; seats show a Ready banner.

**Sequential mode stays** for local hot-seat and the sim batch. It's the same code path: one player's Plan, then their Resolve. Sim batches stay comparable.

### 3.2 The round, in order (replaces `end_round`)

Each numbered beat gets a one-line banner and at most one animation. Steps with nothing to show are skipped silently.

| # | Beat | Contents |
|---|---|---|
| 1 | **Orders** | §3.1 passes and battles |
| 2 | **Ledger** | Grain upkeep (armies, people), admin, colony upkeep, Homestead tokens, leftover Works → Gold (3:1, at end of Plan) |
| 3 | **Market** | Standing orders sell and buy, overflow dumped at half price, prices move |
| 4 | **Seas** | Voyages advance and land (Landfall), fleets on Patrol or Blockade, pirates move and strike (§3.7) |
| 5 | **Realm** | Veil (strain ≥ 4 tears into a Rift, Horrors act), the loyalty ladder (Pressure and Relief, then Unrest defects or riots) |
| 6 | **War** | War score, weariness, peace offers and war measures queued as dispatches |
| 7 | **World** | Neutral garrisons, era events (§3.3), the Concert check at a Diet (§3.4) |
| 8 | **Diet** | Rounds 3, 6, 9, 12, 15; a **Final Session** at 18 |
| 9 | **Standings** | Projected VP updates; next round's initiative is set |

### 3.3 Four eras, each opened by a Diet (confidence: high)

Unlock rounds collapse into four eras. Each era starts the round after a Diet, so "what unlocks when" becomes "the Diet turns the page".

| Era | Rounds | Opens | Feel |
|---|---|---|---|
| **Dawn** | 1–3 | Core roster and ships, Settle, Sail, Sway, routes. **No wars between nations** (the Concert holds); Zaporova may already raid neutrals | Settle race, first routes, voyages launched |
| **Ambition** | 4–9 | Guards, Heavy Cavalry, Engineers, Monitor (moved from 5), attacks on neutrals, annexing (moved from 5), spy operations | Landfall arrives (rounds 3–6), first wars at rounds 5–7, Patron contests; wild land runs out around round 8 (contact 2.2 → 3.4 neighbours) |
| **Iron** | 10–15 | Landship, Ironclad; the great powers decline (§3.6); **every nation has 4 Energy** from round 10 | Wars for land, wonders, Rifts. Round 15 is the last capture that can score Conquest (held 3 rounds) |
| **Twilight** | 16–18 | No unlocks. Pirates at full strength | Hold and deny: retake your land (Liberation) to erase rival Conquests, contest awards, Patrons and relics, spend Gold down (Gold scores nothing) |

- **The 4th Energy floor.** The first Minister still grants the 4th Energy, usually at Diet 3 or 6. From round 10 everyone has it, so a nation whose estates collapsed is never stuck on 3 Energy all game. It's a catch-up floor, not a reward.
- **The Final Session (end of round 18).** Petitions drawn at Diet 15 are checked and scored. There is no Audience, no Laws and no Minister. It also hosts the final scoring reveal (§3.5).
- **Is 18 rounds right? Yes.** A simultaneous round is about 3.5–4 minutes at any seat count, so 18 fits 2 hours. A 12-round Quick game can come later.
- **Dawn truce.** The war plan over-wins (1.2–1.5×) and an early aggressor can cripple a neighbour; three truce rounds cost war little, since neutral land opens at round 4.

### 3.4 Catch-up and anti-runaway (confidence: medium)

**Audit of the merged design:**

| Risk | Existing brake | Verdict |
|---|---|---|
| Runaway trader | Embargo, Commerce cap 8, pirates follow route wealth | Fine (pirates fixed in §3.7) |
| Runaway conqueror | Conquest cap 6, Grievance, weariness, Defensive Alliance, the 3-round hold | Fine |
| Runaway builder | Works cap 8, enhancements cap 3, **wonders uncapped (3 VP each)** | **Gap:** cap at 2 wonders per nation, or a 3rd scores 1. Scoring domain to decide |
| Runaway explorer | Bounded by coasts, relics and landmarks | Fine |
| Two-nation bloc | Alliance ends when the allies are 1st and 2nd | Fine |
| No general brake on "whoever leads" | none | **Add the Concert** |
| A crippled nation | Unprovoked victim skips weariness for 3 rounds | **Add Last Bastion and two-front relief** |
| Dogpile on one victim | none | **Add two-front relief** |

New rules, each comprehensible in one sentence:

1. **Concert of Powers.** At each Diet, if the projected leader is 5 or more VP ahead of second place, every other nation holds a **Balance** casus belli against the leader until the next Diet. A Balance war gives no Grievance, and peace terms against the leader may not cede its capital. It's thematic and public, and it only switches on when the lead is real. It also gives late wars a reason that isn't kingmaking: the target is whoever is winning.
2. **Two-front relief.** While at war with two or more nations, you skip the per-round +1 war weariness and get Levee en Masse's free Militia (1 a round) at your capital. A dogpile is expensive to start and slow to finish.
3. **Last Bastion.** A nation with 4 or fewer regions has +2 Walls at its capital, and no peace term may leave it with fewer than 3 regions. If its capital is taken, its largest region becomes the capital at once. The aim is no practical elimination.
4. **Trailing first** (initiative, §3.1).
5. **No gifting channel.** There is no transfer of Gold, goods or regions between players except peace terms, which only the side ahead imposes. White peace stays. Chat is allowed, but nothing in the game lets a losing player hand the win to someone.
6. **Placement matters.** Online rating should use full placement (1st to 8th), not win or lose, so a player who can't win still fights for 3rd instead of kingmaking.

**Rejected:** hidden scores and free resources for last place.

### 3.5 End game and scoring display (confidence: medium-high)

- **Live projected score, always.** Each nation's VP if the game ended now, by source, as the merged doc already wants. Initiative and the Concert use it.
- **Twilight has its own tension** because end-held items are contestable in the last rounds:
  - Commerce partners must be live at game end (war or Embargo cuts them, at a cost to both sides).
  - Patron flags, relics (Steal Great) and landmarks can change hands.
  - Awards are scored at the end, with a live leader marker.
  - Your own former land retaken erases a rival's Conquest.
  - Because of the 3-round hold, aggression after round 15 can only deny, never score.
- **The final reveal is a ceremony:** petitions, then awards, then Ledger bars, then the ranking.
- **Close-game targets** (added to the merged list):

| Measure | Target |
|---|---|
| Winner within 4 VP of second | At least 50% of games |
| Leader at round 12 wins | 45–60% (4 seats) |
| Last-placed nation's VP | At least 60% of the winner's, in 80% of games |
| Nation reduced below 5 regions | Under 10% of nation-games |
| Contested Orders fizzled | 1–3 per round at 6 seats |

### 3.6 The great powers decline (light module, confidence: medium; flagged)

The merged doc defers the Partition. This is a much lighter step that uses only existing rules. From round 10 (Iron), the great-power regions decline:
- their garrisons never grow and lose 1 Line every 3 rounds
- they can be Swayed, made Patron of and annexed like a neutral kingdom (at double cost)
- they can be attacked under the neutral-kingdom rules

GP land counts toward Dominion and Realm, but not Conquest (it isn't a rival nation's). This turns 13–20% of the map from scenery into a late second frontier, which is the game's title made literal, and it gives land-starved or trailing nations a comeback route that doesn't require beating a rival. **VP impact:** about +0.5–1 Dominion per nation; the scoring domain should check it against the 110–118 budget. If the budget is tight, GP regions can count half toward Dominion.

### 3.7 Pirates and world generation as pacing tools (confidence: medium)

**Pirates follow money and scale with the era.**
- There is one **pirate haven** per two seats, on an unclaimed island or far-shore region.
- Each round a haven adds a brig while its local sea wealth (route Gold through nearby seas) exceeds 4 per brig at sea. The cap per fleet is 2 in Dawn and Ambition, 4 in Iron and 6 in Twilight.
- Fleets move toward the sea carrying the most route Gold.
- **Effect:**
  - each route through a pirate-held sea pays 1 less Gold that round (the old 5% skim is cut)
  - from Iron, a fleet of 3+ next to an unpatrolled coastal region with no army there **raids** it (Ravaged)
  - Patrol prevents both
- **Rewards:** sinking a pirate fleet gives +1 Renown and 2 Gold. **Taking a haven** (landing against a pirate garrison of 3 Line) ends its spawns and gives +2 Renown.
- A visible wealth tax on the trade leader and a Renown job for navies. **No VP.**

**World generation targets per seat** (growth/map to implement):

| Target | Why |
|---|---|
| ~13 wild home regions per seat at every seat count (today it drops from 14 to 11.5) | The Settle race should end around round 8, the Ambition→Iron seam, at any table size |
| **One far coast per seat**, 4–7 regions each, about 6 far regions per seat (raise `far_frac` with seats; today 8 seats gets 4.4) | Every seat has an outlet; Landfall contested |
| Each coast's nearest launch is 3–5 legs from at least two capitals | Landfall is a race, not a seat gift, arriving rounds 3–6 |
| At least one city-state and one neutral kingdom within 3 regions of every capital | Sway and Patron are open to everyone early |
| At least one circle marker within 3 regions of every capital (within 2 for the arcane nations); about 3 circles per seat in total | Magic is a local option for every seat |
| Kingdom garrisons grow 1 Line every 5 rounds (cap 4) | Early neutral attacks are cheap, late ones need guns: neutral land is an Ambition-era prize |

### 3.8 Currencies and gauges

**Renown, designed.** Renown is political standing: it buys exceptions in dealings with people (estates, rivals, the public), never goods or VP.
- **Cap 10** (was 15).
- **Target:** 8–12 earned per nation per game, mostly spent at Diets.
- **Earn:**

| Source | Renown |
|---|---|
| A battle won against a nation | +1 (max 1 a round) |
| Sinking a pirate fleet | +1 |
| A Rift closed | +2 |
| A wonder completed | +2 |
| Landfall | +1 |
| Becoming Patron | +1 |
| The Honours term | +1 |
| A haven taken | +2 |
| Signature cards, Patriotic Appeal, the Ancient Wall, the Crown petition | as listed in the merged doc |

- **Lose:**

| Event | Renown |
|---|---|
| Attacking without a casus belli | −2 |
| Declining an ally's call | −2 |
| An operation Exposed | −1 |
| Losing your capital | −3 |

- **Spend (one fixed menu on a single HUD popover):**

| Spend | Cost |
|---|---|
| Champion both estates at a Diet | 2 |
| Early Minister: appoint at Support 4 instead of 5 | 2 |
| Summit: +2 relations with a rival nation, once a round (the only peaceful route to the 8+ alliance besides trade routes, since Sway on rival nations was cut) | 2 |
| Rally: −2 war weariness, once per war | 2 |
| Resolve Scandal | 3 |
| Resolve the War Weariness issue | 1 + 1 Energy |
| Circle demands | as listed |

- **Tie-breaks:** higher Renown wins ties for initiative and for final placement.
- **The decision:** hold for the Diet, insure against Scandal, or spend now on an alliance or a war. No conversion to Gold or VP.

**Other gauges.**

| Gauge | Scope | Decision |
|---|---|---|
| Gold (cap 25; Vantaro 35) | nation | Keep. Scores 0 at the end, so Twilight is a spend-down |
| Works | **turn-scoped** | **No bank.** Spend it in the turn or it converts to Gold 3:1. Wonders already bank progress as a Commission, so a pool adds nothing. This answers the merged doc's "pool overshoot" question |
| Energy, mages | turn-scoped | Keep (mages shown as pips on the Energy orb) |
| Grain, Materiel, Luxuries + warehouse | nation | Keep |
| Homestead tokens (0–2) | nation | Keep as pips on Grain |
| Renown (0–10) | nation | As above |
| Spies (home / abroad) | nation | Intrigue panel only |
| Support × 5 (0–6) | estate | Estate drawer; changes only at Diets |
| War weariness (0–10) | nation | Shown only while at war or above 0 |
| War score | per war | Peace screen only |
| Relations | per pair | Shown in bands on portraits: Hostile ≤2, Cordial 3–7, Friendly 8+ (number on hover) |
| Influence | per region | Map pip (0–3), not a player gauge |
| Loyalty step, Veil strain | per region | Map lenses |
| Circle favour | per circle | On the circle marker |
| Projected VP by source | nation | Standings |

**Renames (fix the name collisions in §2):**
- Works Ledger → **Grandeur Ledger**
- army posture Support → **Reinforce**
- estate Grievance (−1 agenda) → **Complaint** (casus-belli Grievance stays)
- loyalty "strain" → **Pressure**
- loyalty "Hold" → **Order** (Order vs Pull)

**HUD (Bad North minimal).** A player always sees at most 7 numbers:
- **Bottom-left:** Energy orb, with mage pips on its ring.
- **Bottom:** hand, draw and discard piles, Ready button with the timer.
- **Top-left strip:** Gold n/25 · Works (this turn) · Grain / Materiel / Luxuries with one warehouse fill bar · Renown.
- **Top-right:** the standings, one line per nation: projected VP, Ready flag, a war banner (weariness flame), a Concert crown on the leader when active, initiative order as small numerals.
- **Under the standings, one line:** the era name and Diet countdown pips ("Iron · Diet in 2").
- **Contextual chips** appear only when relevant: petitions due, dispatches waiting, Homestead.
- **Three map lenses**, one button: Realm (loyalty, Lean, Influence), Veil (strain, Rifts), Seas (routes, pirates, patrols).
- **Drawers:** estates, intrigue, diplomacy, market.

## 4. Interfaces

- **Card engine (needs):** every face tagged **Now** or **Order**; no off-turn plays (reactions = postures, contingencies, standing orders); Energy paid at queue, fizzle refunds Gold/goods + Prepare 1; hand drawn from a **per-player RNG stream**; Now plays read rivals only from the round-start snapshot; 4th Energy floor at round 10.
- **Military:** postures and Scout contingencies set in Plan; peace offers, ally calls, war measures as next-round dispatches; Support posture → Reinforce; Dawn truce; Monitor from round 4; two-front relief, Last Bastion, Balance casus belli.
- **Economy:** market orders entered in Plan, cleared at beat 3; Works turn-scoped; Embargo is an Order; pirate skim = −1 Gold per route per pirate-held sea.
- **Growth/map:** worldgen targets and havens (§3.7); great powers' decline (§3.6, flagged); annex from round 4; Pressure/Order renames; Settle and Sway are Orders.
- **Scoring/society:** Final Session at 18; a projected-VP function per source (initiative, Concert, HUD); Grandeur and Complaint renames; Early Minister for Renown; **flag: wonder cap**.
- **Arcane/intrigue:** finds arrive as dispatches; rival-targeting rites are Orders; operations from Ambition (Infiltrate in Dawn).
- **Nations:** Kaisen "round-4 units from round 1" → "Ambition units in Dawn"; Zaporova keeps Dawn raids on neutrals.
- **VP touches:** great powers' decline about +2–4 per 4-seat table (halve if tight); Final Session petitions already in the Petitions estimate; Renown, pirates, Concert 0 VP.
- **Instrumentation** (sim_record.gd): projected VP per nation per round, lead changes after round 6, final margin, round-9/12 leader's win rate, last place's share of winner's VP, nations below 5 regions, Orders fizzled/contested, pirate skim by VP rank, Renown by source; Plan durations in human tests.
- **CPU:** plans on the snapshot like humans (`Brain.take_turn` → `Brain.plan`); discounts Settle/Sway targets a rival earlier in initiative can reach; adds Balance targets; Renown priority: Diet, then hold 3 for Scandal, then Summit/Rally.

## 5. Offsets

| Mechanic | A non-pursuer… |
|---|---|
| Initiative (trailing first) | Only matters for contested targets; a leader avoids them by picking uncontested land |
| Concert | The leader keeps a lead under 5, takes an alliance (it ends only if both allies are 1st and 2nd), and relies on Last Bastion and Walls; Balance wars cannot take the capital |
| Renown | Never needed: every Renown spend has a non-Renown route (Laws for Support, Energy for issues, trade routes for relations) |
| Pirates | Patrol, or route around them; non-traders are barely touched |
| Great powers' decline | Ignoring it costs about 1 Dominion step; a neighbour taking GP land is checked by the 3-round hold and Pressure |
| Dawn truce | Affects only nation-against-nation wars |
| Eras | Universal (core) |

## 6. Risks and open questions

1. **Ordering exploits** (medium risk). Sandbagging to stay "trailing" for initiative should be pointless, since initiative only settles contested targets. Watch the CPU.
2. **The Concert over-correcting.** It could turn every late game into a dogpile on the leader. The 5-VP threshold, Diet-only checks, Last Bastion and two-front relief are the dampers. Test that the round-12 leader wins at least 45%.
3. **Dispatch latency.** Peace and alliance answers arrive one round later, so wars may run one round longer than today's 3.1. That's acceptable, because weariness already accounts for it.
4. **Planning on a snapshot.** Players may be surprised when a target vanishes. The fizzle refund plus a "contested" marker on targets that other nations can also reach in the current round should cover it.
5. **The great powers' decline** reopens a deferred topic, lightly. Drop it if the VP budget is tight.
6. **Timers** are guesses until people play. The personal reserve is the safety valve.
7. **Lockstep determinism** needs per-player RNG streams and the Now/Order split enforced in code (`rules.legal_plays` must reject Now plays that touch other seats).
