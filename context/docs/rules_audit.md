# Rules audit (Dec 23, 2026)

Method: read all of `rulebook_v3.md`, then searched the code and `content.json` for the mechanics that looked doubtful.
Not a play-through. "No code" means a search found nothing. Recommendations are proposals; nothing has been cut.

## The headline

The rulebook and the game are two different designs. The code is an older engine with much of v3 added on top, and several older
systems are still running underneath. Decide which is the truth before balancing anything.

| Topic | Rulebook v3 | Game |
| --- | --- | --- |
| Goods | Grain, Materiel, Luxuries | Grain, Steel, **Fuel**, Luxuries |
| Target and length | 30/28 VP, round 24 | 42 VP; 24 rounds with the race, 18 without |
| Caps | Spies 3+, Renown 10 | Spies 6, Renown 15 |
| Conquered land | Occupied; changes hands only by peace | Taken at once |
| Peace | War score buys listed terms | A keenness stance; gap pays reparations. No ceding, disarming or release terms |
| Weariness | 0 to 10 with four thresholds | **No code** (war declarations and double time do not add it) |
| Loyalty | Grip against Pull | Disposition and `defect_at`; no Grip |
| Estates | Support 0 to 6 | Support, **plus** a hidden three-step estate tree with "Capstone" points |
| Scoring sources | Conquest, Commerce, Grandeur, Discovery, Ambition, Realm, Petitions, Summit, Awards | Also Capstones, Development, Imports, Enhancements, Concessions, City-state quests, Intelligence, War goals. No Ambition |
| Nations | 16 | 18 (Delavresse and Vask are not in the book) |
| National powers | Two or more each | Section 17's powers have no code under their names; the game uses a different set of perks and units |

## Core mechanics: what is flimsy

**1. Growth fights the deck.** You draw 5 and play 3 however large you are. Each new region adds a card, so every region you
already own comes up less often, court cards too. Expansion, the thing the map is about, dilutes the engine. Passive income
hides this without fixing it. Options: draw or Energy grows with tiers; a region card Produces neighbouring regions too; or
regions leave the deck and sit on the table with limited activations. This is the most important thing to settle.

**2. Too much happens outside the cards.** Building, moving, the market, spies, contracts, wonder funding, the Bazaar, and now
infiltrate, sweep and watchers are all buttons. The deck decides a shrinking share of a turn. Pick a rule, such as "Works and
armies are free actions, everything else is a card", and move things to one side of it.

**3. Development is spread over too many layers.** Tier, territory type, enhancement, City, Fort, rail, road, storage building,
mini-hex resources and estate steps all say "this place is better now". The new per-hex resources overlap territory types
almost entirely: both answer "what does this land make". Keep one as the source of output and make the other a modifier.

**4. Mini-hex ownership earns little.** It matters for the random shape of expansion, disputes (which almost never occur) and
army footprints. Majority-of-hexes ownership is bookkeeping the player cannot plan around.

**5. Morale and politics do not meet.** Morale lives inside battles. Weariness, which was meant to carry a war home to the
estates, does not exist. So war is cheap politically, and estates are moved mostly by small passive nudges. Building weariness
is the single best link to add.

**6. Trade is the best-connected system, and unbounded.** Routes cut by footprints and blockades tie armies to money well. But
the market fills every order with no trade cap and no Embargo, and the hand-over notes already call trade too strong.

**7. Diplomacy rarely fires.** Alliances never form and disputes almost never occur (hand-over notes). Summit measures,
alliance rules and casus belli are built on top of situations that seldom happen.

**8. Randomness is stacked.** Random maps, random expansion shape, random voyages, rolled battles, random draft. Each is fine;
together they make it hard to feel a plan paid off. Expansion is the one to make choosable.

**9. Points are unreadable.** Seventeen sources in code, sixteen award types, hatched and solid bars. Aim for five.

## Side mechanics that do little or connect badly

| Mechanic | Problem | Suggest |
| --- | --- | --- |
| Magic circles and rites | 15 circles with 30 effects, mages, favour, plus both a Veil Reserve and turbulence. Many nations never cast | Cut to 4 to 6 rites and one meter |
| Rifts and Horrors | A separate monster game reached only through magic | Keep as one world event, or cut |
| Relics and landmarks | Finds that score at the end and change few decisions | Fold into one "find" card type |
| Wonders | Double-finish contest, national and shared lists | Keep shared wonders; drop the contest |
| Awards (16) | Overlap the scoring sources | Cut, or replace the other end scoring |
| Estate tree and Capstones | A second estate system the player cannot see | Delete |
| Mobilisation | Code only, undocumented | Document or delete |
| City-state quests, Concessions, Imports points | Older scoring with no rulebook home | Delete |
| Pirates | Raid and toll; weak link to anything but trade | Keep small, as a trade risk |
| Same-hex settling, double wonder, Rift credit contests | Rare edge cases with their own rules | Cut; use the tie ladder |
| Coastal Battery, Monitor, Ironclad, Sloop... | A navy larger than its role (blockade and landings) | Three ship types |
| Generals (16 specialties) | No veterans, capture or ransom in code; Admiral not built | Six specialties, no veterancy |
| Debt Due, Spies' Exposed results | Penalties attached to systems that rarely trigger them | Revisit after the core is settled |

## Half-baked or missing

- **No code:** weariness, pillage, veterans and capture, Embargo, trade cap, Ambition scoring, Loans, unique nation powers.
- **Partly:** war declaration penalties, intrigue (still dice; Exposed does not cost Renown or raise Unrest), Surveys and Charts.
- **Built but untested in play:** spy networks, storage and land works, all 12 Summit measures, mini-hex resources, CPU use of them.
- **Never happens:** defensive alliances, border disputes, reaching the target at 4 players.

## Contradictions inside the rulebook

- "Each nation has 5 of the 10 estates" against "four of them, plus one estate of its own".
- The Capital discounts "Govern court cards", an action that was replaced by Laws.
- Desert is a terrain with no territory type; the game has jungle, which the book never mentions.
- Balloon Corps has a sight value but is not in the unit table.
- "As many armies as you have generals" gives no way to count generals.
- Vocabulary drift: Works (labour) against works (fortification levels); push, Influence, Lean and Pull for one idea.

## Suggested order

1. Settle point 1 (deck against expansion) and point 2 (what is a card).
2. Decide, row by row in the headline table, whether the book or the code wins.
3. Delete: estate tree, leftover scoring, rare contests.
4. Build weariness; give morale a political cost.
5. Only then tune numbers, and run CPU games.
