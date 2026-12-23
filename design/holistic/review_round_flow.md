# Review: round flow against the card engine (cards.md)

The two proposals mostly fit. Two decks with a 3 + 2 refill, Retire at every offer, the Reliquary and Govern all work with simultaneous planning. The conflicts that matter are Reactions and the 4th Energy. For each conflict below: the issue, then the recommended resolution.

## Conflicts and resolutions

**1. Reaction cards vs "no off-turn plays" (real conflict).**
- Issue: cards.md lets Change of Orders and Black Chamber be played on another nation's turn, with an interrupt prompt. In simultaneous resolution that prompt would stall every player at the table.
- Resolution: **Reactions are armed, not played.** During Plan you put a Reaction face-down in an **Armed** slot (max 2) and pay its cost. It fires automatically when its trigger happens during resolution:
  - **Change of Orders:** when the approach is revealed, the defender's posture switches to the best counter to it from the 2×3 table.
  - **Black Chamber:** +3 to your roll against the first operation that targets you.
- An armed card that doesn't fire returns to your hand at the next Plan (it has Retain).
- A Dossier shows armed cards, which keeps cards.md's counterplay.
- This keeps the Reaction keyword and its CPU hooks and removes the interrupt prompt. Confidence: high.

**2. 4th Energy timing (real conflict).**
- Issue: cards.md opens Ministers from Diet 6 and has no floor, so a nation with no Support-5 estate stays on 3 Energy. round_flow.md has Ministers from Diet 3 and gives everyone 4 Energy from round 10.
- Resolution: **accept Diet 6 and drop my round-10 floor.** cards.md is right that a universal floor makes the curve a flat step.
- Keep a catch-up path through **Early Minister** (2 Renown: appoint at Support 4), usable from Diet 6. A nation whose estates collapsed can still reach 4 Energy by Diet 9 or 12 if it earned Renown, so it's a choice rather than a gift.
- Last Bastion and the other brakes cover crippled nations.

**3. Two decks, 3 + 2 refill (compatible).**
- Both refills happen at the start of Plan from **per-player RNG streams**: one stream per deck per player, so lockstep stays deterministic.
- Bonus draws ("from either deck") are Now plays.
- Issues bite at the end of your Plan, before Orders resolve.
- The 12-region Land refill of 4 is checked at the start of Plan.

**4. Retire at every offer (compatible).**
- Diet Gifts are chosen during the simultaneous Diet. Raise the Diet timer from 75 s to **90 s**, since the screen now holds champion, Gift-or-Retire-or-Upgrade and Minister.
- War-measure offers and finds arrive as dispatches, with their Retire alternative, at the next Plan.
- Keep cards.md's cap of one Retire per Diet.

**5. Reliquary (compatible).**
- Invoking a relic is 0 Energy. It's tagged per relic:
  - **Now:** Saint's Finger, Iron Crown.
  - **Order:** Drowned Bell (a Rift is contestable), Star Chart.
- A relic invoked as Now during Plan resolves before Orders, so it can't be stolen by an operation in the same round. That's a small, intended defence.
- The HUD shows the Reliquary as a face-up strip next to the discard pile.

**6. Govern face on the capital and Cities (compatible).** Laws affect only you, so Govern is **Now**. The capital's Retain fits the Plan model unchanged.

**7. Now/Order tags for the new cards** (my main need from the card engine):

| Tag | Cards |
|---|---|
| **Order** | Land Grant, Forced March (an extra Order for that army), Envoys, Expedition Grant, Charter (only the route-opening part), Secret Police (Counter-intelligence clears agents before rival operations resolve: Now in effect, but listed here because it touches rivals; apply it at the start of the Order passes) |
| **Now** | everything else in §3.6 of cards.md (Administration, Muster the Reserves, Drill, Feudal Levy, Hereditary Estates, Trade Fair, Speculation at the round-start price, Foundry Contract, Rail Bonds, Mass Production, Overtime, Union Pact, Cooperatives, Sermon, Charity, Sanctuary, Lecture Circuit, Polytechnic, Royal Decree, Coronation, Hydrographic Survey, Naval Estimates, Informers, all Measures, all Finds) |
| **Armed** | Change of Orders, Black Chamber |

Rites: rites that target a rival or a shared region are Orders (Druid and Fey Grove overchannel, Tempest, Mind Takers, Clerics' Rift-closing). The rest are Now.

**8. Voyage launch.** Launching a Voyage only spends your own resources, so it is **Now**. The contest happens at landing (Seas beat). This corrects my §3.1, which listed "Sail (launch)" as an Order, and lets Hydrographic Survey and Old Map stay Now.

**9. Measure renamed.** Use cards.md's **Call to Arms** for the Men-lane measure, since Conscription is a Law.

## Concrete changes to round_flow.md

1. **§3.1 Plan:** replace "Sail (launch)" in the Order list with "Voyage landing (resolved at Seas)". Move launching to Now. Add a third tag, **Armed** (Reactions, max 2 slots, fire automatically, return to hand if unused).
2. **§3.1:** add "hand refilled 3 Land + 2 Court (4 Land at 12+ regions) at the start of Plan; issues bite at the end of Plan".
3. **§3.1 Timers:** Diet 75 s → **90 s**. Update the length estimate to about 87–102 minutes.
4. **§3.3 Eras:** delete "every nation has 4 Energy from round 10" and "The 4th Energy floor" bullet. Replace with: "Ministers (and so the 4th Energy) from the Diet at round 6, the middle of Ambition; Early Minister for 2 Renown at Support 4."
5. **§3.8 Renown spend:** Early Minister usable from Diet 6. Champion-both is unchanged.
6. **§3.8 HUD:** two deck counters (Land and Court) by the draw pile, the Armed slots beside the Energy orb, the Reliquary strip next to the discard pile, and Laws shown on the capital card.
7. **§4 Interfaces, card engine:** replace "no off-turn plays" with "no off-turn *prompts*: Reactions are Armed in Plan". Replace the "4th Energy floor at round 10" bullet with "Ministers from Diet 6". Add per-deck RNG streams.
8. **§6 Risks:** add "Armed Reactions that auto-pick the best counter-posture may be too strong for a Rare. Fallback: the defender pre-selects one alternative posture."
