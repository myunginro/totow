# Review brief: population, labour capacity and Fuel

## Background

Read `/home/claude/totow/context/docs/rulebook_v4.md` in full; it is the current design. Skim the earlier reviews in `/home/claude/totow/reviews/` (especially `income_and_development/` and `politics/`) for context.

The game's goals:
- 2 hours, 4 to 8 players, free-for-all, simultaneous secret planning.
- A digital game: the map and ledger can show a lot of state.
- A roguelike deckbuilder crossed with a civ game.
- In the spirit of Twilight Imperium: each mechanic is simple, and depth comes from many simple systems clashing.

Standing rules:
- No leader brake.
- "The deck is the state."
- Energy (3 to 4 card plays a round) is the main bottleneck.
- Territory output is passive, paid at Upkeep.
- There is no world market.

## The proposal under review

### 1. Works become labour capacity

- Works are not stockpiled. Each round your nation has a labour capacity: 1 Works per 2 population across your territories, plus what developments add (for example, a Steam Mill gives +3 Works but burns 1 Fuel).
- Everything built or raised that round draws on this capacity. Unused labour is wasted, and the old rule that leftover Works become Gold is removed.
- Large jobs are multi-round projects. You commit Works round after round until the job is done, like production in Civilization.
  - Half-built projects show as scaffolding.
  - Progress stops while the territory is occupied.
  - Razing a half-built project destroys the progress.

### 2. Population per territory

Population grows and shrinks with food and is never spent.

**Growth**
- Each 3 population eats 1 Grain at Upkeep, after armies eat.
- Each 2 spare Grain adds 1 population, going first to territories with roads, developments and room.
- Population rises until it eats the surplus. Famine reverses it and causes Disorder.
- Each territory type has a room limit, for example Wilds 2, Farmland 4, a town 6, a Capital 10. Some developments raise it (Tenements, Granary).

**Economic effects**
- Population is your labour capacity (section 1).
- A territory at half its room or more gets +1 of its main output.
- A territory at 6 or more population gets a second development slot.
- Any territory at 8 or more population counts as a City. "City" is a label, not a purchase. A City gets +1 Walls, better trade-route income, and a skyline on the map.
- A territory at 6 or more population needs 1 Luxuries a round, or takes a Disorder Issue.

**Military effects**
- Manpower: your armies may total at most 1 unit per 2 population. Mustering does not spend population, but an army over the limit pays double upkeep.
- A garrison grows with population: 1 Militia per 3.
- War costs population: a battle in a territory costs 1, each siege round costs 1, and pillage costs 2.
- Population transfers with conquered land.

**Migration (optional)**
- Each Upkeep, a Restless or starving territory loses 1 population to a neighbouring territory across the border that has spare Grain.

### 3. Fuel is split from Materiel

- **Materiel** builds things: developments, rail, forts, guns.
- **Fuel** runs them. It is a running cost: rail movement costs 1 Fuel per army moved, steam units cost 1 Fuel at Upkeep, and industrial developments consume it.
- Sources: Forests make charcoal (1 Materiel and 1 Fuel), Coal Mines make 2 Fuel, and every Capital makes 1 Fuel.
- An optional link: Fuel burned also slowly fades the Veil. It is a theme cost, not a game clock.
- The goods would then be Gold, Grain, Materiel, Fuel and Luxuries, plus Works as capacity and the shared Veil.

## Questions

- Does this package work? What breaks, and what is clunky or doesn't feel good?
- How does it affect the other mechanics?
  - developments and slots, and the rising Develop costs (3 Works, then 3 Works and 2 Materiel, and so on)
  - Levy
  - the Dispatch and the Market
  - estates' likes and hates (for example, the Workers like spare Grain)
  - Issues
  - trade-route income
  - frontage, which needs at least 1 unit per mini-hex
  - mercenaries
  - sieges, razing and capture
  - wonders
  - scoring: Realm counts territories; Development counts Cities
  - snowballing and catch-up
- Are the numbers sane? Do rough maths for a typical nation over 12 to 14 rounds.
- How should it be written into the rules so that it stays simple?
  - What should the ledger show?
  - What can be cut or merged in exchange? For example, can population replace other rules?
- Do these changes fit the setting and the 18 nations? For example: Kahedriya's grain and crowds, Dyspek's columns, Gyomori's spires, Aurebor's coal.

## What to write

Write a critical, honest, non-sycophantic review of 1,000 to 1,400 words from your lens. End with a concrete recommendation: the exact rules to write, with numbers, and anything to cut.

Style: plain markdown, sentences under 25 words, no emoji.
