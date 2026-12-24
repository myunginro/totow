# Population, labour and Fuel: the wargame and logistics designer

Lens: Here I Stand, Paths of Glory, Hearts of Iron, Twilight Imperium. I ask four questions. What limits an army's size? What does war cost the people? What keeps armies moving? Can a rival reach and price the prize?

A note on consistency. In the income review I rejected population growth as turtling. This version is different. Population is never spent, it is capturable, and it is the base for both guns and butter. That last point wins me over. But three parts of the military package would create death spirals as written.

## What works

**One base for guns and butter.** Labour and manpower both come from population. That is the Hearts of Iron trade-off in one number. Every unit you hold is labour you are not building with. Armies eat Grain first, so a large army starves growth. A militarist nation stalls its own economy, organically. No leader brake is needed.

**Manpower sets frontage.** Frontage needs 1 unit per mini-hex. So population now decides how much border you can screen. A small, rich nation can mass but cannot cover. A crowded nation can screen everything but thinly. That is exactly the geometry the frontage rules want.

**Cities become prizes on the map.** A City is visible, walled, scores a point and transfers with its people. It sits in a besiegeable place. Rivals can price "cede Varna with its 9 people". That is a Twilight Imperium planet.

**Fuel is real logistics.** Coal Mines and Forests become strategic targets. Occupy a rival's coal and its rail and steam stop. That is Paths of Glory's supply and Hearts of Iron's oil, in one line of ledger. Allies can ship Fuel through deals. That gives Defensive Alliances a reason to exist beyond calling to war.

**Scaffolding is a raid target.** A half-built project, visible and razable, is the best kind of threat. "Sign peace or I burn the half-built cathedral" is pure Here I Stand bargaining.

## What breaks

### 1. The defender's death spiral

As written, a defender loses population three ways. Battles in its land cost 1. Siege rounds cost 1. Pillage costs 2. Lost population lowers manpower. Lower manpower pushes the army over the limit. Over the limit pays double Grain. Double Grain causes Famine. Famine shrinks population again.

That loop punishes the side already losing. Occupation already zeroes output. Paths of Glory works because losses are replaceable, not compounding.

Fixes:
- **Cut battle damage.** Battles happen wherever frontages touch, often several per territory per round. It is bookkeeping, and it punishes defending. Keep population loss only for deliberate acts: siege and pillage. Each becomes a threat in negotiation, not a tax on bad luck.
- **Make manpower a muster cap, not an upkeep penalty.** You cannot Muster above the cap. Units you already have are never penalised. One check at one moment, nothing to track at Upkeep.
- **Regrowth caps at +1 per territory per round.** A sacked capital then takes several rounds to recover. War damage is a scar, not a wound that heals in one Upkeep, and not a permanent one.

### 2. Growth must not spend Grain

If 2 spare Grain becomes 1 population, Grain stocks vanish every Upkeep. That breaks the campaign war chest. Armies on the march need a stockpile. It also breaks the Workers' like ("ending Upkeep with spare Grain") and the Expand bonus. Growth should be a check, not a purchase: a surplus lets one territory grow. The Grain stays. Population then rises until its own eating closes the surplus. That matches "never spent" too.

### 3. The food maths is too tight

Take a starting nation: 6 territories, 18 population, 2 Farmlands making about 5 Grain, and a 4-unit army. At 1 Grain per 3 population, the people eat 6. The army eats 2. Demand is 8 against 5. Every nation starts in famine.

At equilibrium with a full army (units = population ÷ 2), Grain needed is P/3 + P/4. Six Grain then supports only 10 people and 5 units. That is far too small.

At **1 Grain per 4 population**, Grain needed at a full army is P/2. Eight Grain supports 16 people, 8 Works and 8 units. A rough curve for a typical nation:

| Round | Territories | Population | Labour | Manpower cap | Grain eaten (pop + 8–12 units) |
| --- | --- | --- | --- | --- | --- |
| 1 | 6 | 16 | 8 | 8 | 4 + 2 |
| 7 | 10 | 28 | 14 | 14 | 7 + 4 |
| 13 | 14 | 40 | 20 + devs | 20 | 10 + 6 |

Labour of 8 early binds against 3 plays at 3 to 4 Works. Labour of 20 late roughly matches 4 plays at 5 Works. So labour binds early and Energy binds late. That is the right order. Starting population must be set to match starting Grain, or round 1 opens in famine.

### 4. City thresholds flicker under siege

A City at 8 loses its label after one siege round. It loses a wall and a point at once. Then its walls are lower, so the siege speeds up. One round of siege should not swing a score. Add hysteresis: a City forms at 8 and is lost only below 6.

Also note that town room is 6. Only capitals reach 8 without Tenements or a Granary. That is fine. It makes Cities a deliberate investment. But say it plainly in the rules.

### 5. Garrisons double up

Today a garrison is 1 Militia, +1 per development, +1 Line with a Fort, Garrison Town or capital. Adding 1 Militia per 3 population on top stacks two growth rules. The developed core becomes a fortress, which was my turtling worry. **Replace** "+1 per development" with population. A capital at 10 then defends with 3 Militia and a Line. That is close to today's 4. A siege also drains the garrison as it drains the people. The starving city emerges without a rule.

### 6. Fuel timing in simultaneous play

Rail movement costs Fuel during Movement. What if two orders need 3 Fuel and you have 2? Do not let orders fail. That wastes Energy on a ledger slip. Rule: an army that cannot be fuelled marches at road speed instead. A steam unit unfuelled at Upkeep fights at −1 power next round. Both are visible in the ledger before you commit.

Charge per army, not per unit, as proposed. That rewards a Marshal's 12-unit army, which is right.

## Other mechanics

- **Mercenaries** should not count against manpower. That is their historical point and Haus Rang de Fre's identity. A Market company becomes the pressure valve for a small nation at war.
- **Grand Army** now tracks population. That is fine. Large peoples field large armies.
- **Sieges** get longer: a capital City has walls 4. Artillery and Sappers matter more, which suits the steam age.
- **Occupied and Restless land** should give nobody labour or manpower, and should neither grow nor eat. One sentence covers it.
- **Pillage** is a new verb. Merge it into razing: an occupying army either razes one development or burns the land (−2 population, loot 2 Grain). One verb, two targets.
- **Old kingdoms** decline organically. Short Grain shrinks their people, which thins their garrisons. Their outer provinces get weaker without a scripted rule.
- **Migration** is fun as war propaganda, since starved people flee to you. But it is a second population rule across borders. Cut it for now.
- **The Veil link to Fuel** is theme, not logistics. It would make every rail offensive a shared cost. Leave it for the open "Industry and the Veil" question.

## Nations

- **Kahedriya**: crowds of militia now come free from its population. Give it room +1 on Farmland.
- **Dyspek**: obedient columns. Manpower of 2 units per 3 population, and road columns of 4 units per mini-hex.
- **Delavresse**: levée en masse. A national card lets it Muster over the cap while it is winning battles.
- **Aurebor**: coal and princes. Its Coal Mines make 3 Fuel; its fine regiments are steam-hungry.
- **Gyomori**: spires burn Fuel for Works, and spires lower the room of their neighbours. The wasteland is now a number.
- **Vask**: mountain holds have low room but walls +1. Few people, hard to take.

## Recommendation: the rules to write

**Population.**
1. Each territory shows population and room. Room: Wilds 2, Forest, Mine and Pasture 3, Farmland 4, towns 6, Capital 10. Tenements and Granary +2.
2. At Upkeep, after armies eat, every 4 population eats 1 Grain.
3. Growth: if Grain is left over, one territory grows by 1 per 2 spare Grain. No territory grows more than 1 a round. Grain is not spent.
4. Famine: for each 2 Grain short, the most crowded territory loses 1, and you take a Famine Issue.
5. Only owned, non-Restless, non-occupied territories count, grow or eat.

**Labour.** 1 Works capacity per 2 population, plus developments. Unspent capacity flows into your oldest unfinished project, otherwise it is lost.

**Manpower.** You cannot Muster if your units would exceed 1 per 2 population. Mercenaries don't count. Existing units are never penalised.

**Garrison.** 1 Militia per 3 population (minimum 1), +1 Line with a Fort, Garrison Town or capital. Delete "+1 per development".

**City.** Forms at 8 population, lost below 6. +1 Walls, +2 trade income, 1 point.

**War damage.** Each siege round costs the besieged territory 1 population. An occupying army may burn the land instead of razing: −2 population, loot 2 Grain. Battles cost no population.

**Fuel.** Forest: 1 Materiel, 1 Fuel. Coal Mine: 2 Fuel. Capital: 1 Fuel. Rail move: 1 Fuel per army, or the army marches at road speed. Steam units: 1 Fuel at Upkeep, or −1 power.

**Cut.** Battle population loss. Double upkeep over manpower. Migration. Garrison +1 per development. The Fuel–Veil link, for now.
