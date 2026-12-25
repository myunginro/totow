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

## Gaps to close now

The CPU now values mini-hex resources (Produce, expansion and voyage sites, tier building, enhancement picks), uses
spy networks, watchers and sweeps, and builds storage and land works. These were checked only by calling the decision
functions directly: no CPU games have been run, so their weights are untuned. It still has not been run in full games
since roads changed. CPUs also now keep more spies (2 in wartime, 1 when there is a rival worth an agent).

## Sources

Search summaries, not a close reading of each:
[hidden-information tree search for card games](https://eprints.whiterose.ac.uk/75048/1/CowlingPowleyWhitehouse2012.pdf),
[determinization study on Magic](https://eprints.whiterose.ac.uk/75050/1/EnsDetMagic.pdf),
[Total War campaign AI](https://accu.org/conf-docs/PDFs_2018/Guy_Davidson__Duygu_Cakmak_-_How_AI_can_deliver_entertainment_in_Total_War.pdf),
[influence maps and strategy AI lecture](https://web.eecs.umich.edu/~sugih/courses/eecs494/fall06/lectures/lecture19-strategy.pdf).
