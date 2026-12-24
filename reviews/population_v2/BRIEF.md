# Review brief: the reworked population system

## Background

Read `/home/claude/totow/context/docs/rulebook_v4.md` in full; it is the current design. Focus on these sections:
- Your nation, then Population.
- Territory types, and base Works.
- Economy: Upkeep, Fuel and Projects.
- Developing regions: slots, and Yields versus Riders.
- War: Recruitment, Sieges (the new rule that a siege cuts a territory off) and garrisons.
- Scoring: Prosperity.

The previous panel's review of an earlier version is in `/home/claude/totow/reviews/population/`. The designer then reworked it.

The game's goals:
- 2 hours, 4 to 8 players, free-for-all, simultaneous secret planning.
- A digital game: the map can show bars and building density.
- A roguelike deckbuilder crossed with a civ game.
- In the spirit of Twilight Imperium: simple mechanics that clash.

Standing rules:
- No leader brake.
- "The deck is the state."
- Energy is the main bottleneck.
- Territory output is passive.

## What changed

1. **People and capacity.** Every territory has people and a capacity, shown as a bar.
   - Base capacity by type: Wilds 1, other land 3, towns 5, Capital 8.
   - Each development adds printed housing and jobs, usually +1 or +2.
2. **Effectiveness.** Yield developments scale with people ÷ capacity. Base output and Riders do not.
3. **One national Grain pool.** People eat 1 Grain per 4 (rounded up), after armies eat 1 per 2 units.
   - **Growth:** spare Grain brings 1 person per 2 spare, at most 1 per 3 territories per round. Growth reads the surplus but doesn't spend it.
   - **Placement:** each new person goes to a territory below capacity, by weighted random draw. The weights favour the biggest gaps, territories on roads or rail, and territories with a development just finished. Restless and occupied territories get none. You may mark one priority region, which doubles its weight.
   - **Shortage:** people shrink until demand meets supply, at the same rate cap, first off-road and in over-half-full territories. The worst-hit territory takes a Disorder Issue.
4. **Works.**
   - Base Works per territory: land 1, towns 2, Capital 3. Developments (factories, ports) add more.
   - Labour is not stored, and unused labour is wasted.
   - Projects are paid over several rounds, with at most 2 open, and spare labour flows into them.
5. **Recruitment.** A Muster can raise up to 1 unit per 3 people in that region. Each unit is still paid in full. Every unit takes one place, so heavy units are limited by their cost. Mercenaries need no people.
6. **Sieges cut a territory off.** A besieged territory uses only its own output for its people's food and its projects. Its output stays inside as a local store until the siege lifts. Each siege round also costs 1 person, and burning the land costs 2.
7. **No formal Cities.**
   - Settlements are drawn denser as people grow.
   - Scoring: Prosperity, 1 point per 10 people.
   - Slots per territory: land 1, towns 2, Capital 3.
   - Security is +1 at the capital or in any territory with 6 or more people.
8. **Fuel is a stored good.** Forests make 1 Materiel and 1 Fuel, Mines are ore or coal, and the Capital makes 1. Fuel burns at Upkeep: 1 per 2 rail, per steam unit and per industrial development.
9. **Migration** happens only through Dispatch cards.

## Questions

- Does it hold up? What breaks, what is clunky, and what doesn't feel good?
- Placement: is weighted random plus one priority region the right amount of control, or should food be supplied region by region?
- Does effectiveness by fill make the right decisions interesting? For example, is it better to develop or to wait for people?
- Do sieges work now?
- Do recruitment limits create good military decisions?
- What does "no formal Cities" cost, and is Prosperity a good replacement?
- How does it interact with frontage, trade routes (route income is 1 Gold plus 1 per 3 people at the destination), estates, the Dispatch, wonders and scoring?
- Are the numbers sane over 12 to 14 rounds? Do rough maths.
- What is the minimum the UI must show?

## What to write

Write a critical, honest, non-sycophantic review of 900 to 1,300 words from your lens. End with a concrete list of rule changes, with numbers.

Style: plain markdown, sentences under 25 words, no emoji.
