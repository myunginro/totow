# Cross-review 2: the grand strategist

Same lens as before: does the shortest path to victory run through other players? I read the other five reviews against that test.

## 1. Three suggestions from others I most endorse

**Balance #1, all sources live and the target tuned to the sim, plus the bold idea "Claim the Century".** This is the most important finding in the whole ensemble. About 45% of VP is added only in `final_scoring()`, so the race *cannot* fire. My "fix the end condition" was guessing at a symptom; balance found the cause. Claim the Century is also the best FFA endgame anyone proposed. It turns the leader into a public target with revocable sources and gives trailing seats a reason to act for themselves instead of kingmaking. That is Diplomacy's "stop the leader" with a timer on it.

**Theme #1 and #2, industry drains the Veil and the Reserve is the age clock.** These close the hole I flagged. Today the Reserve barely moves because half the nations never cast. If Foundries, Mill Towns and rail also draw it down, then every nation is spending the commons, and the casters, Kahedriya and Khasadar get a *casus belli* against factories. That makes the Veil a war-and-peace engine, not a meter. It pairs directly with my bold idea, where the Veil ends the game and the old kingdoms are inherited.

**Deckbuilder #1, route income flows through the region card that opened it.** Combined with consent, this is the right trade fix. It caps trade by Energy and draw instead of by another arbitrary cap. It makes a big port region a target worth sieging and gives war a concrete economic objective: cut that card off.

## 2. Three I would veto

**UX #7, start with 3 formations (Column, Line, Entrenched).** That cuts Cordon, the one formation that blocks passage and cuts routes. Cordon is the hinge between war and trade, and the hinge is what this game is missing. Hide formations in a learning mode if you must, but keep Cordon in the real game.

**Euro #5, fold Renown into VP and Support.** Renown is the only currency that is *political*: you earn it by acting well in public and spend it at Summits. Folding it into estate Support makes Summit votes an internal matter and strips the table of its reputation economy. An FFA needs a visible measure of who keeps faith. Keep Renown, and make breaking treaties cost it.

**Euro #1, Global Unrest becomes the count of Issues in all decks.** It is elegant, but it severs the Summit from the *world*. Summits would fire because someone mismanaged their estates, not because wars and Rifts are spreading. Unrest should rise from interaction (wars, broken pacts, a leader near the target), not from solitaire bookkeeping. Use Issues for internal disorder, yes, but keep the shared meter fed by shared events.

## 3. Conflicts between reviewers, and how I'd resolve them

- **Fewer currencies (Euro, UX) against richer story (Theme) and 18 new nation tracks (the proposal).** I'd resolve it with Euro's standing rule, "no nation may introduce a currency the shared game lacks", carried out in Deckbuilder's way: nation axes live as cards in the deck (two-faced estate cards, princes as estate cards). Theme gets its betrayals and Euro gets its count.
- **The trade fix** is proposed four ways: no direct VP (Euro), paid on Produce (Deckbuilder), a lower cap (Balance) and consent (me). These don't actually conflict. Take consent plus Produce-gated income plus a Commerce cap of 5, then re-measure before cutting more.
- **The clock.** Balance wants a tuned VP target, Theme and I want the Veil as the clock, and UX wants scripted eras. Combine them: eras flip at Veil thresholds (two-thirds and one-third), industry and magic both drain it, and the countdown starts at the VP target *or* at Veil 0. Players can now push or delay the end.
- **The draft skip.** Balance calls it a clean brake; Deckbuilder shows decks thin themselves, so skipping almost always pays. Deckbuilder is right on the mechanics: fix the deck maths first, then judge the brake.
- **War gating.** UX's eras would open war at round 5. I accept that only if Theme's grievances and my aimed border disputes are already producing causes by then. Otherwise the gate just delays a dead system.

## 4. Direction and the package

**The game is about inheriting a dying world.** Every nation draws down the same failing Veil, whether by rite or by smokestack. The old kingdoms are the estate being divided, and the century ends when the magic does or when someone claims it. Trade, war and diplomacy are all ways of positioning yourself as the heir, and they must all cost or need other players.

**Version 3.1, shipped together:**

1. **One live score function, with the target tuned to sim data** (median trigger around round 18–20). Delete Enhancement and Development VP.
2. **Consensual, symmetric trade routes paid through the opening region's card**, with a Commerce cap of 5. An enemy footprint or warship cuts them.
3. **War pays on signing.** Cession scores at once and is lost if retaken; there is a Tribute term; occupation holds while you keep an adjacent territory or a siege ring.
4. **A treaty menu.** Non-aggression pacts are free and breaking one costs Renown and gives everyone a Grievance. Trade treaties and guarantees of old kingdoms are added. Defensive Alliances need relations 5 and cost nothing. This all uses one shared offer/accept screen, which Haus, Qolla and Savona need anyway.
5. **The Veil as the age clock.** Industry drains it; eras flip at two-thirds and one-third; Veil 0 is an alternative countdown trigger; old kingdoms' titles are inherited by Patron, conqueror or liberator when it fails.
6. **Claim the Century.** Reaching the target makes you the Claimant, with your sources published and open to challenge for 3 rounds.

Everything else (storage, roads, generals, intrigue modifiers) gets simplified *after* this package is measured, because none of it decides whether players talk to each other.
