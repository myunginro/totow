# Review 1: rules economy and elegance

## Who I am

A eurogame designer in the Rosenberg / Chvátil / Feld school. I care whether rules earn their place, whether systems share currencies and verbs, and how much exception-handling a player has to carry in their head.

## Verdict

At its heart *Twilight of the Old World* is a strong design: secret simultaneous plans, a deck that *is* your nation, contests you set up and then roll with visible odds. Around that heart it has grown roughly thirty currencies, tracks and meters, and many of them do the same job under different names. The simulations show what that costs: the race never triggers, alliances never form, disputes never happen, and the Veil never runs dry. That is more than a balance problem. Too many systems are each too weak to matter, so the cheapest one to play (trade) takes over.

## Strengths (protect these)

- **"One deck runs your nation"** (§5). Region cards are permanent and grow as you develop them, while court cards are spent. That split is a real deckbuilding idea, and it ties the map and the hand together. It is the best rule in the book.
- **Four region actions** (§5, *Region cards: four actions*). Produce / Muster / Trade / Expand is a clean worker-placement-style verb set. Merging Work+Harvest and Settle+Voyage was exactly the right instinct. Keep pushing in that direction.
- **"How every contest works"** (§10): add up visible factors, show odds, roll. It is one procedure for seven kinds of contest. And the line "setting up an advantage before the fight is the real decision" is the design thesis in a sentence.
- **Peace talks** (§11): offer, one counter, one counter back, then accept or refuse. It is bounded, quick, and fits inside the round.
- **The finite Veil Reserve** (§13) as a commons that never refills is thematically superb. Nations disagreeing about it (hoard, sell, suppress, ignore) is the most flavourful asymmetry you have.
- **Organic blockades** (§6) are a clear win for rules economy. A warship next to a port *is* the blockade, with no extra action needed.

## Clunky

- **Storage** (§3, *Storage*). Three separate limits, seven modifier rows and three single-purpose buildings (Granary, Depot, Bonded Warehouse), all to stop hoarding. A computer hides this, but a player still has to reason "can I hold 2 more Materiel?" every round.
- **Two trade limits.** The *trade cap* (§6, *The market*: 2 + routes + Market Towns, max 8) and *route slots* (§6, *Trade routes*: 2 + Harbours + tier-3 Market Towns, max 6) are two numbers built from nearly the same inputs.
- **Draft skip table** (§4, *The draft*): five deck-size bands with a "+1 per 4 cards more" tail. That is bookkeeping posing as a decision. A flat "skip: +1 Gold; decks over 20 pay 1 to take" would do the same work.
- **Formation changes** (§9): "Changing formation takes a round. Exceptions: cavalry and Light Infantry…, Column to Line on a road…, a General card or the Staff College card…". Add Drillmaster and Dyspek's Speaker Spires and you have five ways round one rule. A rule with that many bypasses isn't doing its job.
- **Caps everywhere in scoring** (§16): max 24 ÷ players, max 3, max 2, max 7, max 8, max 2 again. Each cap is a patch over a runaway that the underlying rule allowed.
- **Documents disagree.** The target is 30/28 in §1 and §16, 40/36 in V3_STATUS, and 42 in the simulations. §3 says "four estates plus one of its own", §1 says "5 of the 10 estates" and §17 is titled "The 16 nations" when there are 18. The Mari Dorion are a forest people in §17 and horse clans in the mechanics proposal. A rulebook that contradicts itself is the clunkiest thing of all.

## Too complex

Here is the full count of what a player tracks: Gold, Grain, Materiel, Luxuries, Works, Energy, Spies, agents, mages, Renown, VP, Standing; Support ×5; region loyalty (3 steps) plus Grip, Pull, Lean and pushes; relations per nation and per kingdom, Patron status, Grievances; war score, weariness, morale, edge; works levels and siege progress; Veil Reserve, local strain and circle favour; Security, Pressure and Watchers; Global Unrest; Debt Due; tiers; storage ×3. That comes to **over 30**. Feld would stop at 8.

The specific redundancies:

- **Three disorder meters doing one job.** Weariness (§11), territory Loyalty (§14) and Global Unrest (§14) all mean "things are falling apart", and each has its own inputs and thresholds. Unhappy estates add Issue cards, weariness at 7 drains Support, and Unrest triggers Summits. The penalties all point at the same place by different roads.
- **Three magic currencies.** A rite costs mages (local, refilling), Veil Reserve (global, finite) and strain (local, tearing Rifts). Below half the Reserve it costs an extra mage, and below a quarter overchannelling is banned. That is three meters plus two threshold exceptions for what is mostly a 1-Energy card play.
- **Three prestige currencies.** Renown, Support and VP each reward "doing what is expected of you". Renown is spent on votes, a veto and a Rally, and it breaks ties. It is a second VP track that also acts as a third resource.
- **Intrigue as its own sub-game** (§12): spies, busy spies, agents (max 3 per rival), Watchers, Security by location, Pressure, difficulty, and four margin bands. It is a complete game bolted onto the side, with its own currency in place of Energy.
- **Twenty-eight 4th-Energy roads** (§14 plus the nations in §17). Each is a bespoke achievement. One condition would do.
- **The unique-mechanics proposal adds about 18 new currencies**: Oath Seals, share price, Waste marks, Kin, Records, Favours, charge, Fervour, Acclaim, cohorts, trophies, court seasons, and more. At that point the shared game becomes the minority of the rules.

## Too simple

- **Trade routes need no consent** (§6). Opening a route is a free, unblockable annuity that also scores directly as Commerce VP (§16). One action pays twice, and nothing in the rules makes it risky or interactive, which explains the 1.5–2× win rate. That is not depth. It is a dominant line.
- **The market can't be outbid** (§6, "nobody is ever outbid"). With depth equal to the player count, prices barely move, so the market is a currency converter with a fee.
- **Battles are a single roll.** That fits the contest thesis, but war's payoff runs through war score and then a peace deal and then 3 held rounds before it becomes VP. The cost is immediate and the reward slow, which is why war scores about 0.6×.
- **Relations between nations have no verb.** Envoy works on old kingdoms only. With nothing player-to-player to raise relations, an alliance threshold of 7+ is unreachable, and the simulations confirm it.

## Poorly integrated

- **The Veil commons doesn't bite.** About 35 of 64 Veil gets spent in a 4-player game, and half the nations never cast. The thresholds at ½ and ¼ barely come into play, and the end-of-Veil rules for Khasadar, Sirepis, Qolla and the Emperor almost never fire. Most of the magic stance text in §17 is dead text.
- **Border disputes** (§7) depend on a 1-in-6 per-hex chance of settlers drifting into a rival's territory. Then there are three ways to settle them, one bespoke contest with five factors, and a Claim Dispute card. That is a lot of rules for an event that doesn't happen.
- **Road destruction** is wear after 3 battles on a hex. It is invisible and almost never triggers.
- **Petitions** happen in rounds 4/8/12/16 only and come from the lowest estate. They run on a separate clock from the round's other rhythms, the draft and Summits.
- **The Summit** depends on Global Unrest, so it fires only after war or Rifts. In peaceful, trade-heavy games (the dominant pattern) the political layer never shows up.
- **The Ambition plan** sends you toward a source "you can score from every source" anyway. Explore and War plans underperform because they point at the weakest-paying subsystems.

## Top 7 suggestions (ranked)

1. **Make Issues the single disorder currency.** Weariness, failed petitions, famine, Restless land and Debt Due all add Issue cards to your deck. Global Unrest stops being its own counter: it is simply *the number of Issues across all decks*. You cut three meters and a Debt card type, and the penalty runs through the deckbuilding engine, which is your best system. Loyalty can stay as just "a region with an Issue attached".
2. **Fix trade by making it shared and consensual.** A route to a nation is an offer the other side must accept (reuse the peace-talk offer step). Both ends get the same income, and **routes score no VP directly**. Commerce VP should come from goods *delivered* (for example, a public Market award). Merge trade cap and route slots into one **Trade** stat.
3. **Collapse magic to one cost.** A rite costs Energy plus Veil Reserve, and strain is just the Veil spent in that territory (a territory tears into a Rift at 4 spent). Delete mages and both threshold exceptions. Shrink the Reserve to about 4 per player, so that it actually runs out around round 15 and the nation stances matter.
4. **Replace 28 roads with one rule.** The 4th Energy goes to whoever first has any one estate at Support 6, or seats a Minister. National flavour lives in what that estate's Minister does, not in 18 achievement lists.
5. **Fold Renown into VP and Support.** Summit votes are paid in Support from your Crown, Clergy or Merchants (the estates that like Summits), and tiebreakers use Standing. That is one prestige economy instead of three.
6. **One storage number.** Base 8 total goods, +3 per Market Town, Harbour or City, plus a single Warehouse building. Delete the per-good table and two of the three buildings.
7. **Cut or redesign border disputes and road wear.** Either make disputes the *normal* outcome of expansion meeting a rival (settlers always contest a rival's partial territory) or delete them, along with the Claim Dispute card and same-hex settling. Road wear goes the same way: if fighting should destroy roads, do it in **every** battle, visibly.

And a standing rule for the unique-mechanics doc: **no nation may introduce a currency the shared game lacks.** Aurebor's princes can use Support and Issues; Gyomori's Waste can be Issues on a territory; Amoridad's charge can be Works; Kahedriya's Kin can be pushes. Several proposals already nearly do this. Enforce it.

## One bold idea

**The deck *is* the state.** Make every meter a card. Estate Support becomes the number of that estate's cards in your deck: a happy estate has three, a sullen one has none. Every disorder (weariness, debt, famine, unrest, decadence) is an Issue card. Renown becomes Laurel cards that score at the end and can be *spent* for Summit votes, which trims your deck. Global Unrest is the table's Issue count. The 4th Energy is simply drawing a sixth card. Suddenly the "roguelike deckbuilder" half of the pitch carries the civ half. Every system reads off the same physical object, and a player learns one verb, *what's in my deck and what will I draw*, instead of thirty tracks. You would lose roughly a third of the rulebook and gain the identity the first page promises.
