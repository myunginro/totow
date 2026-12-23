# Review 2: the grand strategist

## Who I am

A TI4 / EU4 / Diplomacy / Root veteran who judges a strategy game by one question: does the table have to talk to each other, and do those talks have consequences?

## Verdict

Twilight has an unusually good skeleton: simultaneous secret planning, a shared and finite Veil, declining old kingdoms that spill frontier land, and a peace system that resolves inside the round. But as written the game rewards nations for staying out of each other's way: trade pays without consent, land is hard to take and slow to score, alliances cost money and grant little, and the end condition is never triggered, so the game is a 24-round solitaire race with occasional collisions. The fix is not more systems; it is wiring the existing ones so that the shortest path to victory runs *through* other players.

## Strengths

- **Simultaneous Plan/Reveal with fog (sections 4 and 8).** This is the best idea in the book. Diplomacy proved that simultaneous orders plus incomplete information create bluffing and trust problems for free. "At the Reveal you see only the parts of other plans that happen within your sight" is exactly right.
- **Peace talks before battles (section 11).** Offer, one counter, one counter back, yes or no, and a signed peace cancels this round's fighting. That gives the brinkmanship of EU4's peace screen at a board-game tempo. The war-score terms table is clean.
- **The finite Veil Reserve (section 13).** A shared, public, never-refilling pool that every nation feels differently (Khasadar logs it, Sirepis hoards Favours, Qolla blocks it, Aurebor shrugs) is a genuine tragedy of the commons. It shapes the late game for everyone and gives the setting's theme a mechanical clock.
- **Old kingdoms built to decline (section 15).** Declining NPC states that shed free provinces are a smart mid-game engine: they create frontiers "nobody has to fight a player for", which keeps the 4X expansion phase alive past round 10. Patron, annex and collapse give three distinct relationships.
- **Contests show odds, then roll (section 10).** Few contest types, visible factors, an edge cap of ±3. This makes the setup the decision, which is what a 2-hour game needs.
- **Formations and footprints (section 9).** Cordon blocking a front and cutting routes is a real logistics idea, and it is the hook that could make trade and war interact.
- **Nation asymmetry.** The magic stances and own-estate roads give each nation a different relationship to the shared clock. The unique mechanics proposal's Aurebor princes, Qolla timetable and Haus loans are the strongest pieces in it because they create *offers between players*.

## Clunky

- **The target is wrong in three places.** The rulebook (sections 1 and 16) says 30/28 VP; V3_STATUS says 40/36; the simulations ran at 42. Nobody can balance a race without agreeing where the line is. Pick one and make the sim match the book.
- **Land expansion is mostly a dice outcome.** "You don't pick exact hexes" (section 7) plus a 1-in-6 chance of spilling into a contested territory means border friction is random noise, not a choice. The sims show disputes "almost never happen." Players cannot weaponise something they cannot aim.
- **Occupation that lapses (section 11).** A territory "goes back to its owner if no occupying army is in it or next to it," it produces nothing for either side, and land only changes hands at peace. Combined with ceded territory scoring only after 3 *more* full rounds, a war started on round 10 pays off around round 16 at best. That is why war returns 0.6x.
- **Alliances are a tax with no dividend (section 9).** Relations 7+, 1 Gold per round each, a call to arms you lose Renown for refusing, and the only upside is shared sight and passage. In a FFA nobody wants to be dragged into a war. The sims confirm it: alliances never form.
- **Same-round peace timer of 30 seconds** with "silence counts as refusing" will produce accidental wars online. Fine for CPUs; brutal for humans.

## Too complex

- **Territory types (19) and storage (section 3).** Storage has seven sources, three special buildings, and per-good caps, and overflow is dumped at half price. This is EU4-level bookkeeping that never creates interaction. Collapse to one shared warehouse cap.
- **The 4th Energy roads (section 14).** Ten generic roads plus 16-18 nation roads, each with its own condition, for one Energy. It is a permanent +33% action economy, so it matters enormously, but it is invisible to rivals. Either make it public and contestable, or replace it with a fixed era unlock.
- **Intrigue arithmetic (section 12).** Pressure, Security, difficulty, Watchers, agents, Black Chamber, margin bands. For something that "doesn't roll dice" it asks a lot. The hidden-defence idea is good; the stack of modifiers is not.
- **Generals (16 specialties) on top of formations on top of units on top of national units.** Each layer is fine alone. Together, a player managing four armies in a 120-second timed plan cannot use them. The Drillmaster/Logistician/Pathfinder distinctions will be noise.
- **Summits (section 14).** Attend/boycott, two random measures, Renown-weighted secret votes, Elect ties, host veto. The structure is fine; the problem is it fires rarely (see below) so players will relearn it each time.

## Too simple

- **Trade routes (section 6).** "To another nation: no consent needed." The opener gets more than the partner, routes score 2 VP each live, and the only counters are war, warships or an Embargo card. This is the root cause of trade's 1.5-2x win rate. It is also the least interactive verb in the game: it uses another player without asking them.
- **Diplomacy beyond war and peace.** There is no binding non-aggression pact, no tribute, no trade treaty, no guarantee of an old kingdom, no shared-victory lever. Defensive Alliance is the only treaty, and it is expensive. Root and TI4 both show that a menu of small, cheap, breakable deals is what makes a FFA table talk.
- **Catch-up.** The only real brakes are Last Bastion and two-front relief. A 23-point winner-to-last gap at round 24 means the last few players are out of the game by round 15. There is no mechanism for the table to gang up on the leader except war, which pays badly.
- **Old kingdom AI as a threat.** They decline, rebel, and fight back if attacked, but they never pressure anyone. Fine early; dull late.

## Poorly integrated

- **Global Unrest and war.** Unrest fills from wars, Rifts and Exposures. But first war arrives around round 10-11 and alliances never form, so Summits are rare, and Ceasefire and Dissolve the Pacts are measures against things that barely exist. The Summit is a late-game system starved of inputs.
- **The Veil and the military.** Battle Mages, Lampbearers and rites are expensive and optional; most nations never cast. The Reserve therefore probably drains slowly, and its dramatic threshold effects (half, quarter, zero) land late or never. The theme says "the harsh transition"; the mechanics say "a meter in the corner."
- **Roads and battle.** Roads wearing out after 3 battles is lore-correct but disconnected: battles are rare, so roads never break, so the rule is dead weight right now.
- **Plans vs nations.** Each nation lists two plans, and Ambition is just +1/+2 for points from one source. It does not change *how* you play, only what you track. Compare TI4's secret objectives, which force you onto someone else's board.
- **Kingmaking.** Live scoring with hatched (losable) and solid bars is honest, but in a FFA honesty about the scoreboard plus Recognition (Elect a nation, +2 VP) invites the bottom half to crown a non-leader. That is fine if it is a strategy; it is not if it decides the winner on the last Summit.
- **Unique mechanics proposal vs rulebook.** The Mari Dorion are a forest people in section 17 and steppe riders in the proposal; Delavresse and Vask exist in the proposal and CONTEXT but not in section 17 (16 vs 18 nations). Reconcile before building.

## Top 7 suggestions (ranked)

1. **Make trade routes consensual and symmetric, and make blockade the war goal.** A route to a nation needs the partner's acceptance in Plan (or matching offers), pays both sides the same, and is cut by any enemy footprint or warship. Cap Commerce VP at 5. Now trade *is* diplomacy, and breaking a partner's routes becomes a reason to go to war.
2. **Fix the end condition: one number, tuned to the sim.** If the mean final score at 4 players is 29 by round 24, a 30 VP target triggering around round 18-20 is about right. Better: add an *era clock*: the countdown also starts when the Veil Reserve hits a quarter or at the end of round 18, whichever comes first. The end becomes something players can push or delay.
3. **Make war pay on the day.** Ceded territory scores immediately (lose it if retaken within 3 rounds); occupation persists while you hold an adjacent territory or the siege ring; add a term "Tribute: 1 VP per round for 3 rounds". A war that ends in round 13 should pay in round 13.
4. **Add cheap treaties.** Non-Aggression Pact (free, 4 rounds, breaking it is a Grievance for every attendee and −3 Renown), Trade Treaty (both routes +1 Gold), and Guarantee (protect an old kingdom; attacking it is a war with you). Lower Defensive Alliance to relations 5 and make it free. Diplomacy needs a vocabulary before it needs consequences.
5. **Aim the border.** Let Expand pick a *target territory* (not a hex) on its border with odds of reaching it; contesting a rival-held territory is a choice with a visible risk. Make disputes a reliable source of Grievance so wars have causes by round 6-7.
6. **Leader pressure through the Summit.** Add a standing measure on every Agenda: "Censure the leader" (the nation with the highest Standing loses 2 trade routes' pay or a Renown for 4 rounds), and let Global Unrest also rise by 1 per round once anyone is within 6 points of the target. Leaders then trigger the gathering that punishes them; that is a negotiation, not a brake.
7. **Cut the bookkeeping.** One storage cap, 8 general specialties instead of 16, four generic 4th-Energy roads plus the nation road. Every rule kept should make you look at a rival's board.

## One bold idea

**Make the Veil the clock and the old kingdoms the prize.** End the game when the Veil Reserve hits 0 (with the target as an alternative), and give each old kingdom an "Aio inheritance" track: whoever is its Patron, conqueror or liberator when the Veil fails inherits its titles for 2-4 VP. Now every rite is a vote to end the game sooner, magic-suppressing nations (Qolla, Dyspek, Khasadar) are slowing the clock while hoarders (Abnite, Sirepis) are deciding when to spend, and the declining old kingdoms become the mid-game battleground of the whole table rather than free land at the edges. The setting is "the harsh transition between two worlds"; let the transition itself be what ends the game, and let the players fight over who inherits the old one.
