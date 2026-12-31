# CPU players: how strategy games do it, and what to do here

## Common techniques

| Technique | What it does | Fit here |
| --- | --- | --- |
| Utility scoring | Score every legal action, take the best (with noise) | Already the base (`ai/cpu.gd`) |
| Personalities and postures | Weight sliders, agendas, stances that change slowly (Civ, Victoria 3) | Already in `ai/brain.gd` |
| Influence maps | Spread friendly and enemy strength over the map to find fronts, weak points, safe land | Missing. Best next step, since movement is now hex based |
| Layered planning | Strategy picks goals; operations turns goals into tasks; tactics carries them out | Partly: postures tilt weights, but there are no goals that persist |
| Determinized search (and ISMCTS) | Fill in hidden information with guesses, search, average. Used for Magic and Hearthstone research | `brain.gd` has a one-step version on Hard |
| Self-play weight tuning | Play many games, adjust weights toward winners | Later; needs stable rules and CPU games |

## Proposal

**1. Three layers.**
- *Strategy* (every few rounds): pick 1 or 2 goals with a target and a deadline, e.g. "3 Cities by round 12",
  "take Kesselmark", "open routes to two kingdoms". Choose from nation, plan, personality and the board.
- *Operations* (each round): break goals into needs (2 Steel, an army of 5 at this border, a harbour).
- *Tactics*: the existing utility scorer, with a bonus for actions that meet a need. Every score keeps its parts, so a
  choice can be explained.

**2. An influence map** over mini-hexes, rebuilt each round from what the CPU can see: army strength by road distance,
border value, resource value (the new per-hex resources). It drives where to march, settle, fortify and block.

**3. Plan the whole turn.** Turns are simultaneous, so search over complete plans, not single cards: sample 20 to 50
plausible plans, guess rivals' hands and moves several times, keep the plan that does best on average. Set a time budget
per CPU so a round never stalls.

**4. Remember rivals.** Keep the existing opinions and add a simple prediction of each rival's likely aim, from what they
have been seen to do.

**5. Difficulty without cheating.** Easy: more noise, shorter horizon. Normal: goals and influence map. Hard: add plan
search. No hidden information and no free resources.

**6. A playbook per nation** as data (opening priorities, how it values its own mechanic). Build each with the mechanic.

**7. Test with numbers.** Batch games reporting win rate by nation, plan and difficulty, rounds to finish, and how often
each mechanic is used. A mechanic that CPUs never use is a CPU bug or a design bug. (On hold until you allow CPU games.)

## Order

Influence map, then goals and needs, then whole-turn search, then tuning.

## What the CPU does about war, deals and Energy

Weights are in `data/v4/ai.json` (`war`, `diplomacy`, `card`, `weight`); how it judges a deal offered to it is the `cpu`
table of `data/v4/diplomacy.json`.

- **War** (`ai/brain.gd` `war_value`): a target in reach is scored from the land it would take (yield, people, wonder,
  Conquest points) against strength near the border, distance, the cost in reputation and tied regions
  (`dip.attack_cost`) and the trade lost. It never breaks a Non-aggression. The war starts when an army marches in
  (`ai/field.gd`), which wants better odds for that first blow, counts supply cost, and keeps off peaceful nations'
  armies, routes and fleets. It Claims whatever it can, holds occupied land until it can, and burns or razes only
  when already hated or starving. Strange armies at the border draw it back to defend.
- **Peace:** offers End War when losing, weary, out of war score, or low in morale; names Claims, reparations and
  Honours when ahead.
- **Deals:** at most two offers a round: barter, Non-aggression with strong neighbours, Open Border with trade
  partners, demands of the weak.
- **Energy** (`ai/plan.gd`): the set of plays is searched within the round's budget, the spending cap and the card
  limit. Energy cards go first; Requisition and Cabinet Reshuffle give up the cards they discard; stored Energy and
  Austerity are priced on what is left over; X cards are offered at every X that can be paid.

The weights have only been checked in hand-made positions, never in full games. Not weighed: the Merchant Prince and
Militarist titles.

## Sources

Search summaries, not a close reading of each:
[hidden-information tree search for card games](https://eprints.whiterose.ac.uk/75048/1/CowlingPowleyWhitehouse2012.pdf),
[determinization study on Magic](https://eprints.whiterose.ac.uk/75050/1/EnsDetMagic.pdf),
[Total War campaign AI](https://accu.org/conf-docs/PDFs_2018/Guy_Davidson__Duygu_Cakmak_-_How_AI_can_deliver_entertainment_in_Total_War.pdf),
[influence maps and strategy AI lecture](https://web.eecs.umich.edu/~sugih/courses/eecs494/fall06/lectures/lecture19-strategy.pdf).
