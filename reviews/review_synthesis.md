# Twilight of the Old World: rules review synthesis

Dec 23, 2026 · @daniel

Six reviewers (three Opus, three Sonnet) read rulebook v3, the status notes and the nation mechanics proposal, then each read and answered the other five. They agree on the diagnosis: the game’s points reward avoiding other players, and the end condition has never actually been tested. They split on the cure: cut systems into the deck, make the failing Veil the clock, or harden competition.

## The panel

Each reviewer wrote a full review, then a cross-review of the other five. The full texts are in the repo’s `reviews/` folder.

| Reviewer | Model | Lens | Verdict in one line | “The game is about…” |
| --- | --- | --- | --- | --- |
| Eurogame designer | Opus | Rules economy, currencies, exceptions | A strong core inside about 30 overlapping tracks, each too weak to matter | A nation’s deck becoming the record of a dying age |
| Grand strategist | Opus | Interaction, diplomacy, war and peace, strategic arc | A 24-round solitaire race: the shortest path to winning avoids other players | Inheriting a dying world |
| Deckbuilder | Opus | The deck as an engine | The deck is a Works faucet with a menu; trade bypasses it | A nation whose deck is its state |
| New-player researcher | Sonnet | Learnability, terms, session length | The hook teaches in five minutes; about 100 terms make a first game 3+ hours | Reading your neighbours while the old world runs out |
| Balance analyst | Sonnet | Dominant lines, kingmaking, end timing | The race never fires because about 45% of points are only added at game end | Inheriting a dying age by holding what rivals can take back |
| Narrative designer | Sonnet | Theme, the Veil, the bible | The twilight is a side meter and several nations contradict the bible | Who inherits a dying world, and what they use up to get there |

## What everyone agrees on

These findings came up in four or more reviews and survived every cross-review. They are the foundation for any direction.

1. **The end condition has never been tested.** Awards, Development and Dominion, about 45% of all points, are added only at final scoring, so the race-to-target check can’t see them and every game runs to round 24. The target is also 30/28 in the rulebook, 40/36 in the status notes and 42 in the code. Fix: score every source live, delete the near-automatic Enhancement and Development points, then set the target from simulation.
2. **Trade pays twice and asks nothing.** One Trade play opens a route that pays every round outside the deck, needs no consent, and scores Commerce points. That is why trade wins 1.5–2× its fair share. The most-endorsed fix (four of six): a route pays only when the region card that opened it is Produced.
3. **War pays too late.** Ceded land scores only after 3 more held rounds, occupations lapse, and the countdown cuts off any late war. Fix: cession scores at signing and is lost if the land is lost.
4. **The documents disagree.** Rulebook §17 lists 16 nations, not 18. Estates are “5 of 10” in one section and “4 plus 1” in another. The deal is 2 nations in the book and 3 in the code. Aio fell 150 years ago in the book but centuries ago in the bible. The Mari Dorion, Amoridad, Pashar and Jubal entries contradict the bible. Signatures and nation estate cards in the data are leftovers or clones.
5. **No nation may add a currency the shared game lacks.** Five reviewers adopted this standing rule for the unique mechanics. The most popular version is that each nation’s axis lives as cards, Issues or Support rather than a new meter.
6. **Issues need teeth.** You draw 5 and play 3, so dead slots absorb Issues for free, and the book never says how to resolve one. Fix: every Issue prints a penalty if unresolved and a cost to resolve.
7. **Too much bookkeeping that never creates interaction.** Storage (7 sources, 3 buildings), two trade limits, 28 separate 4th-Energy roads, five draft-skip bands, three magic costs. Every reviewer would cut most of these.
8. **Dead systems are bugs, not balance.** Alliances never form, border disputes and road destruction almost never happen, the Veil rarely bites, and CPUs rarely raise national units.

### Strengths to protect

All six named most of these, unprompted.

- **Simultaneous secret planning with fog.** Diplomacy-style bluffing for free, and no seat-order advantage.
- **One deck runs your nation.** Region cards persist and grow; court cards are spent. Everyone called this the best rule in the book.
- **The four region actions** (Produce, Muster, Trade, Expand). The clearest, best-taught part of the game.
- **Contests show odds, then roll.** One procedure for every contest; the setup is the decision.
- **Peace talks inside the round.** Offer, one counter each, then yes or no.
- **The finite Veil Reserve.** A shared commons that never refills, felt differently by every nation.
- **Old kingdoms built to decline.** Frontiers that open without fighting a player.
- **Land changes hands only by peace**, plus Last Bastion: no early elimination.
- **Organic blockades and Cordon.** A warship or a cordon *is* the blockade, which is the natural link between war and trade.

## Where they disagree

Twelve real splits came out of the cross-reviews. The right-hand column is my recommended call; the ones marked **yours** depend on what you want the game to be.

| Question | For | Against | Recommended call |
| --- | --- | --- | --- |
| Do trade routes need the partner’s consent? | Euro, strategist, deckbuilder, narrative: trade becomes diplomacy | Balance: consent becomes a boycott of the leader and a cartel between friends | Ship region-card income first and simulate. Add consent only if trade still leads, using one-tap accept at Reveal |
| Should the Veil running out end the game? | Strategist, narrative, euro, deckbuilder | Balance: unequal lever, a points leader burns it to end early. UX: hard to predict and teach | **Yours.** Middle path: Veil thresholds flip eras; the VP target (plus a round backstop) ends the game |
| Should industry drain the Veil? | Narrative, strategist, euro | Deckbuilder: only if visible, on Produce of an industrial region, not a passive count | Yes, as a visible cost when an industrial region is Produced |
| A leader-targeting endgame (“Claim the Century”)? | Strategist, narrative, balance (its author) | UX and euro: breaks the “no leader brake” decision | **Yours.** It reverses decision 6. “Censure the leader” was vetoed by five of six |
| “The deck is the state” (every meter becomes cards) | Euro, deckbuilder | UX: hides state in a shuffled pile. Balance: prototype first | Start small: Issues as the single disorder currency, then prototype two-faced estate cards for one nation |
| Global Unrest = Issues across all decks? | Euro, deckbuilder | Strategist: cuts the Summit off from wars and Rifts | Keep Unrest fed by shared events (wars, Rifts, broken treaties), not estate bookkeeping |
| Fold Renown into VP and Support? | Euro | Strategist: Renown is the only public reputation currency | Keep Renown; make breaking a treaty cost it |
| A treaty menu (pacts, trade treaties, guarantees) | Strategist | Euro: one offer verb, not three systems. Deckbuilder: treaties as cards in both decks | One offer/accept screen that carries any term; a signed treaty puts a card in both decks |
| The 4th Energy | Euro: one generic rule | Narrative: keep a national face | One rule, national condition: your own estate’s demand at Support 5+ or a Minister |
| Cut to 3 starting formations | UX | Strategist: Cordon is the war–trade hinge | Keep Cordon; hide formations only in a learning preset |
| Testimonies (named cards from game events) | Narrative, deckbuilder | Euro, UX: generated card text mid-plan is bloat | End-of-game chronicle now; Testimony cards later, as an option |
| How long should a game be? | Balance, strategist: trigger around round 18–20 | UX: round 12–14 for human tables | **Yours.** Time a human game before tuning; CPU runs can’t measure table time |

## Four directions

The reviewers’ packages cluster into four directions. They are not exclusive: the recommended version below takes the foundation from all four and the spine from two.

### A. The deck is the state

*Backed by the euro designer and the deckbuilder.* Everything a nation is (its estates, grievances, debts and treaties) lives as cards. A hand of five is an honest picture of your country. Meters disappear into cards: Issues are the only form of disorder, estates are two-faced cards that flip into their Issue when neglected, treaties put a card in both decks, and the deck grows to about 10 cards that actually shuffle.

- **Feels like:** Slay the Spire meets Twilight Struggle. Tight, legible, card-forward.
- **Gains:** cuts about a third of the rulebook; nation mechanics become card content; the roguelike half of the pitch carries the civ half.
- **Risks:** state hidden in a shuffled pile is harder to read at a glance; a large rewrite of every meter at once.

### B. The age clock and the inheritance

*Backed by the grand strategist and the narrative designer.* Every nation draws down the same failing Veil, by rite or by smokestack. Thresholds flip public eras that bring new units, measures and old-kingdom decay. The old kingdoms are the estate being divided: Patron, conqueror or liberator inherits their Aio titles when the Veil fails.

- **Feels like:** Twilight Imperium’s politics with Frostpunk’s clock. Epic, narrative, the transition is the plot.
- **Gains:** the Veil becomes central for all 18 nations; casters and suppressors get real reasons to fight factories; the mid-game has a shared battleground.
- **Risks:** a Veil ending is an unequal lever and harder to predict; the clock and a leader-targeting endgame together could make finishes swingy.

### C. Contestable points

*Backed by the balance analyst.* Every important source of points is public, on the map, and open to a rival’s action: a route that can be cut, a province that can be retaken, a wonder that can be raced. Anything that scores quietly at home or only at the end is cut. A Claimant endgame makes whoever reaches the target defend their sources for three rounds.

- **Feels like:** a tight competitive FFA where you can always see what the leader stands to lose.
- **Gains:** testable, tunable, resistant to kingmaking; the acceptance test is every plan between 0.8× and 1.25× fair share.
- **Risks:** the Claimant reverses the “no leader brake” decision; less flavour on its own.

### D. Reading your neighbours

*Backed by the new-player researcher.* Depth comes from guessing people, not remembering subsystems. One name per thing, about 4 pages of core rules, tables moved into in-game reference, a scripted first round, an order preview before you commit, and systems that arrive in eras so a first game teaches itself.

- **Feels like:** a modern digital strategy game with a smooth first hour.
- **Gains:** realistic two-hour sessions; a game people can teach to friends.
- **Risks:** cutting too deep removes the texture (Cordon, the arcane) that the other reviewers want to keep.

## Change packages by mechanic

Every suggestion from the twelve reviews, grouped into packages that make sense to build and test together. Each package lists what it changes and who backed it.

### 1. Scoring and the end (foundation)

- Score every source live at each Standings, identically in rulebook and code. (All six)
- Delete Enhancement and Development points; keep the visible tier-3 and City scoring. (Balance, euro, strategist)
- Set the target from simulation so the countdown triggers around a chosen round, with a hard round backstop. (Balance, strategist, euro)
- A route counts at the end only if it paid in 2 of the last 3 Ledgers; no points-granting measures during the countdown. (Balance)
- Give Explore a predictable track: +1 per first landing, +1 per 2 Charts, max 3 each. (Balance)

### 2. Trade (foundation)

- A route pays only when its region card is Produced or Traded. (Deckbuilder, endorsed by euro, strategist, balance, narrative)
- Nation routes score +1, not +2; one scoring route per partner; Commerce cap 5. (Balance, strategist)
- Merge the trade cap and route slots into one Trade number. (Euro)
- Optional, if trade still leads: routes need one-tap consent at Reveal and pay both sides equally. (Strategist, euro, narrative)

### 3. War and diplomacy

- Cession scores at signing and is lost if the land is lost; land still arrives Restless. (All six)
- Occupation holds while you keep an adjacent territory or a siege ring. (Strategist)
- Expand can aim at a chosen neighbouring territory, so border disputes happen on purpose. (Strategist, balance)
- One offer/accept screen for peace, routes, alliances, loans and contracts; a signed treaty puts a card in both decks; breaking it costs Renown and gives a Grievance. (Euro, deckbuilder, strategist)
- Defensive Alliances at relations 5 with no upkeep. (Strategist, euro)
- Honours and cession points only after a fought battle, to stop staged wars. (Balance)

### 4. The Veil and the age

- Producing an industrial region (Foundry, Mill Town at tier 2+) spends 1 Veil, visibly. (Narrative, deckbuilder’s version)
- Resize the Reserve by simulation so it actually runs low. (Euro, narrative)
- Thresholds at two-thirds and one-third flip public eras: new units, measures, old-kingdom decay, and new cards in the draft. (Narrative, strategist, deckbuilder, UX for teaching)
- Losing the Veil takes away things everyone uses, such as Cathedral calming and blessed harvests. (Narrative)
- Old kingdoms carry an Aio title inherited by Patron, conqueror or liberator. (Strategist, narrative)
- Contested: Veil at 0 starts the countdown. (Strategist, narrative vs balance, UX)

### 5. The deck as the court

- Issues become the single disorder currency: weariness, debt, famine and failed petitions all add Issues, each with a printed penalty and exit. (Euro, deckbuilder, UX)
- Two-faced estate cards replace the Support dots; petitions become demands printed on them, sometimes with an estate that loses. (Deckbuilder, narrative)
- Start with about 10 cards (split the capital), make the four basics and half the court pool Keep commons, and flatten the draft skip. (Deckbuilder, euro, UX)
- Plain draw becomes Prepare or Scry; about 20 trigger cards keyed to region types. (Deckbuilder)
- Finish the data: real Signatures and own-estate card lists for all 18 nations. (Deckbuilder)

### 6. The cut pass

- One storage cap; one 4th-Energy rule with a national condition; flat draft skip. (All but narrative)
- Rites cost Energy plus Veil; delete mages and the two cost exceptions. (Euro, UX)
- Intrigue costs Energy, so Energy is the single tempo. (Deckbuilder, euro)
- 8 general specialties instead of 16. (Strategist)
- Keep Cordon and Renown. (Strategist, against cuts proposed by UX and euro)

### 7. Teaching and the table

- One name per thing across book, cards and panels, checked by a test. (UX)
- A learning preset of the same rules: intro nations, scripted round 1, lower target. (UX, balance)
- An order summary before you seal, with costs and warnings, and a reveal that says why an order failed. (UX)
- Core rulebook of about 4 pages; tables move to in-game reference. (UX)
- Hot-seat capped at 4 players, with a shorter timer. (UX)

### 8. Endgame politics

- Claim the Century: reaching the target makes you the Claimant; rivals challenge your revocable sources for 3 rounds. (Balance, strategist, narrative; vetoed by UX and euro under decision 6)
- Rejected by five of six: a standing “Censure the leader” Summit measure.
- A Summit agenda about the century (the Veil Accord, flight bans, common gauge), where passed measures persist. (Narrative)

### 9. Nation mechanics, re-ranked

- Build only after packages 1–3 are tested, four at a time, each kept between 0.8× and 1.25× fair share.
- Strongest proposals: Aurebor, Kahedriya, Qolla, then Haus. Built as cards wherever possible (princes as estate cards).
- Rework before building: Savona (a rotating +1), Adrora (a lucky dip), Dyspek (a calendar), Mari Dorion scout contracts (help rivals for 3 Gold), Haus loans (no sensible human borrows at +50%).
- Balance watch: Savona and Qolla look too strong; Delavresse snowballs; Gyomori overworks every Spire in the last 3 rounds; Adrora’s vault choice is lopsided.

## Recommended version 3.1

My recommendation: build the foundation, use direction B (the age clock) as the game’s identity, and borrow direction A’s discipline so it adds no new meters. The one-line pitch: **who inherits a dying world, and what they are willing to use up to get there.** Every major action either spends the shared Veil or depends on a promise to a named rival.

Build in three steps, simulating after each:

1. **Foundation.** Reconcile canon and documents. Package 1 (live scoring, target from simulation, round backstop), the region-card half of package 2, and cession at signing from package 3. Acceptance: every plan between 0.8× and 1.25× fair share at 4, 6 and 8 seats, and under 10% of games reaching the backstop.
2. **The age and the court.** Package 4 without the Veil-0 ending (industrial drain on Produce, eras at thresholds, the Aio inheritance), Issues as the single disorder currency, the offer/accept screen with treaty cards, and the cut pass.
3. **Nations and teaching.** Aurebor, Kahedriya, Qolla and Haus as cards; the learning preset, order summary and one-name-per-thing pass. Then two-faced estate cards, tried first on Aurebor’s princes.

This keeps every protected strength, delivers four reviewers’ most-endorsed fixes, and leaves the two riskiest ideas (a Veil ending and a Claimant) as later options rather than foundations.

## Decisions taken

The direction is A, the deck is the state, plus wonders as contested map points from C. The model is Twilight Imperium: each mechanic simple on its own, with depth coming from many simple systems pulling players different ways.

| Question | Decision |
| --- | --- |
| No leader brake | Stays a rule; open to alternatives |
| Veil ending the game | No. The fading Veil is setting and a resource, never a game end |
| Game length | Target 2 hours; round count set by simulation |
| Trade consent | Proposed below |
| Canon | The world bible wins over the rulebook; a new rulebook is coming anyway |
| How far the deck goes | Issues and estate cards enter the deck; nothing further for now |

### Proposed: trade routes

A route between two nations needs both to agree, and both earn the same income from it. This is one simple rule that makes trade a diplomatic act, like trade agreements in Twilight Imperium.

- Anyone can always trade with the Bazaar alone, without consent, at a worse rate.
- An enemy army or fleet on the route cuts it until removed.
- Breaking a route is allowed but costs Support, so it is a real betrayal.

### Proposed: wonders as contested points

Wonders start hidden in neutral or remote territories and are found by exploring. A wonder scores VP each round while you hold its territory, so it must be defended and can be taken in war.

### Revised build order

1. **Foundation.** Reconcile the rulebook with the bible. Live scoring with a target and a round backstop sized for 2 hours. Consensual trade with the Bazaar fallback. Cession at signing.
2. **The deck as the state.** Issues become cards that clog the hand until dealt with. Estate cards carry their demands and rewards. Run the cut pass alongside.
3. **Wonders.** Hidden at setup, found by exploring, scored while held.
4. **Nations and teaching.** Unique mechanics expressed as cards, then the teaching pass.

From direction B, only pieces that feed the deck survive; era thresholds and the Veil clock are dropped.
