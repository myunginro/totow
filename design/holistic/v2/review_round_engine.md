# Review: round engine against the other seven v2 proposals

I'm referee for the step order and the tie/contest framework. Where another domain is better, I concede and fold its rule into the canon below.

## A. Canonical resolve list (sign-off text)

**Plan.**
- Deck actions (draw, prepare, +Energy) happen when played. This is cards' "Desk": private, and it can't be taken back.
- Hand cap is 8.
- Own-realm yields go into the plan ledger as soon as they're queued, and can be spent later in the same plan. They apply at Home.

**Resolve.** Each step gathers every effect first, then applies them together. Nothing ever reads seat order.

| # | Step | Contents, in sub-order |
|---|---|---|
| 0 | **Accords** | Accepted and matched offers (peace, alliance, Cede); ally joins; queued Diet effects. Orders that now cross a peace line fail. |
| 1 | **Home** | Builds, Work/Harvest, musters, mercenaries hired, Commission, Laws, voyage launch, recruiting, Sweep/Secret Police, Watch posts, Security cards, relic invokes, own-land rites. |
| 2 | **Claims** | a. Embargoes. b. Settle, Land Grant, voyage landings, Surveys (growth's split rule). c. Fallback pass: voyage fallback and free-neighbour pickups go into what's still free. d. Route berths, concessions, same-round wonder completions. |
| 3 | **Influence** | a. Operations and hostile rites (Fey Mist, Druid Ravage, Mind Takers, Sisterhood). b. The push sum (Sway, Envoys, successful Incite) and the Lean tug-of-war. c. Patron, then the annex check. |
| 4 | **Movement & Battles** | Tick 1 moves, then tick-1 battles. Tick 2 moves, then tick-2 battles. Storm, Pillage, Bombard. Tempest and Fair Wind belong to their tick; Battle Magic to its battle. Horrors move and fight here. |
| 5 | **Market** | One clearing price per good (economy §2.2). Bought goods arrive. |
| U | **Upkeep** | Ledger → Seas (voyages advance, pirates follow their shown arrows) → Realm (strain, Rifts, Grip/unrest) → War (new declarations, cut routes, ally call dispatches, reversion, siege progress, blockade, war score, weariness) → World → Diet → Standings. |

**What I conceded:**
- My separate Covert step merges into Influence 3a, as cards and arcane both placed it. Sabotage still lands before battles.
- Battles run inside the movement ticks (military), because tick 2 depends on tick-1 results.
- The market uses economy's clearing price, not cards' snapshot price. Cards flagged the snapshot price as a free lunch, and it is: every seller knows the price. Speculation and Trade Fair text must say "at the clearing price".
- Landings move from Seas into Claims (growth).

## B. One tie ladder (sign-off text)

> **Tie ladder.** When equal strengths compete for one exclusive thing:
> (1) The incumbent keeps it: owner, Patron, Lean holder or berth holder.
> (2) Otherwise the lower **Standing** wins. Standing is projected VP frozen at round start.
> (3) Otherwise the nation with fewer regions wins.
> (4) Otherwise nobody gets it. Nothing changes, and stakes are refunded as for a failed order.
> **"First to" rewards are shared:** everyone who qualifies in the same resolve gets the full reward (Landfall, landmarks, first Intelligence success).
> **No nation power touches the ladder.**

This is scoring's ladder. Incumbent-first beats my version: it's the natural reading for Patron, Lean and berths, and it makes holding ground worth something. Disputed regions and the tie Grievance are cut.

## C. Hot spots

1. **Tie rule:** scoring's ladder, as in B.
2. **Land claims:** growth wins over my Works bid and nations' bid.
   - Growth's split means you pay only for the territories you receive. No order is wholly wasted, and builders' Works don't buy the frontier.
   - Strength is read from the snapshot: adjacency +1, Chart +1, Escort +1, Land Grant +1 (not cards' +2: it's the only hidden lever, so keep it small), Columbra +1 next to its rail, explore plan +1 on far-shore land.
   - Committed Works you didn't use become leftover Works, which convert to Gold at 3:1.
   - Nations' worry that "discounts lower Claim" disappears, because cost no longer enters strength.
   - Zaporova's triple is an ask for 3 territories.
   - Bids survive only where they are economy's own: berths (Gold, losers fully refunded) and wonders (overfunding, losers get 50% back; scoring's 40% loses to the owner).
3. **Step order:** as in A.
4. **War:**
   - Military's ultimatum matches mine. Adopt military's text: a declaration takes effect at the War beat, and armies may cross from the next round.
   - The ally call arrives in the Plan before the first crossing, and joining counts as declared on the same date. So Albis's ally *can* strike in the first crossing round, and nations' same-round worry goes away.
   - I support military's occupation-not-annexation. Scoring's Conquest should read "ceded land held 3 rounds".
   - Scoring's mutual-attack rule becomes **mutual declaration**: neither side is unprovoked.
5. **Intel:**
   - **No edge from information.** Dossier and Scout give knowledge only. Arcane's and nations' +1 edge is cut; the edge cap is already tight.
   - A Dossier shows the target's hand, standing postures, works and Watch posts as of the snapshot. Postures persist (military), so that is still a read rather than a certainty.
   - Army unit counts and types are public by default, for readability and for Brain. Sealed Orders' "?" is the exception (low confidence).
   - Networks gain mages and Rite cards in hand (arcane's fallback).
6. **4th Energy:** a merge.
   - Use scoring's **Caretaker** as the mechanism, available from **Diet 9**, so the effective floor stays at round 10 as cards and I wanted.
   - A Minister still gives it earlier, plus its power, so the choice stays distinct.
   - Fallback: Diet 12 only, if more than 90% of nations have 4 Energy by round 10.
7. **Concert:** scoring wins.
   - The secret Renown-weighted vote is simultaneous and needs no timing. It's a real sink and a free-rider dilemma, which beats an automatic trigger.
   - Keep the fallback of a cap of 3 free votes per side at 7–8 seats.
   - Defer Motions to a later expansion: the complexity budget is spent.
8. **Banking:** not my domain. Engine-neutral. Grandeur banking on build and Commerce banking after a 3-round hold fit scoring's locked/at-risk bars, and the reveal must tick them separately. Coast Primacy is end-held, so it needs no engine rule. Shared firsts are as in B.
9. **Nation bonuses:**
   - Nations' posture-neutral rule binds **nation powers only**.
   - Generic units may interact with postures (Battle Mages ignore cover, Heavy Cavalry in meetings), because every seat can build them.
   - Restrictions (Samurai) are allowed.
10. **Gold credited at queue vs at Home:** both. It's credited in the plan ledger at queue and applied at Home. Home can't fail, and Steal reads stock after Home, so the preview is exact. No "at war" or "at peace" condition can flip mid-plan, because they read the snapshot.

## D. Timing or conditional rules found elsewhere

| Where | Problem | Fix I'd sign |
|---|---|---|
| Military: Reinforce goes to "the neighbour facing the most enemy power" | A contingent pick made by the engine mid-resolve | Reinforce names **one** adjacent region in Plan. If that region is attacked, it joins; otherwise it stands as Hold without works. |
| Military: fleet Evade "if the enemy has ≥1.5× guns" | A conditional order that reads rival strength, the same family as the cut Scout call-off | Evade is a mission: the fleet avoids every sea battle this round but can't Patrol or Blockade. |
| Growth: voyage fallback and free-neighbour pickup | Fine as automatic, but it needs an explicit second pass | Claims 2c, as in A |
| Cards: Speculation and Trade Fair at the snapshot price | Act-before-you-see free lunch | Clearing price |
| Nations: Bushido "against the side it targets" in a melee | Military's melee has no targeting | Read "strictly weaker than the combined enemy side" |

No other domain reintroduces reactions, seat order or first-come. Pillage turning into a battle, Black Chamber's Exposed rule, and the Drowned Bell emptying a Rift before Movement are fixed step-order collisions, not timing.

## E. Changes to my own file

These need to be folded into the merge:
- The Works bid and its 3:1 loss.
- The Covert step.
- The Underdog-first ladder.
- Instant step-0 declarations.
- The plain round-10 floor (replaced by Caretaker from Diet 9).
