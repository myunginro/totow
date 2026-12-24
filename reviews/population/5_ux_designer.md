# Population, labour and Fuel: strategy UX review

Lens: what a player can read and decide during a timed, simultaneous Plan. A desk review; numbers are estimates.

## Verdict

Keep population and labour capacity. A town that visibly grows is the best feedback this design could get. Do not ship the package as written.

It asks players to track three per-territory thresholds, two fractions, a room limit, Luxuries, migration and a Fuel balance. Several of these change after orders are locked. The starting Grain numbers also appear to fail.

## What works

- **Labour as capacity** is easier to read than a stock. "4 of 9 used" is one meter.
- **Population never spent** means a player never has to undo a muster to save a town.
- **Population is fixed during Plan**, so labour and army limits can be exact.
- **Scaffolding** tells rivals where to strike, with no tooltip.

## What breaks

**Grain fails in round 1.** Assume five territories and 13 population: Capital 5, four others at 2. Assume two Farmlands and one Pasture, giving 5 Grain. Four units eat 2 and the people eat 4. The new nation starves before it decides anything.

**Growth eats the surplus.** Growth runs until nothing is spare. Then the Expand bonus and the Workers' like rarely fire. A player cannot tell whether Grain will be stored or become people.

**Labour and attention.** A project that needs manual feeding each round is a chore. Forget it once in Timed mode and the labour is wasted. That punishes the interface, not the choice.

**Orders can fail after Plan.** War Weariness takes 2 Works at the end of Plan. Fuel shortages could idle a Steam Mill after it was budgeted. A player must never be promised 9 and given 7.

**Scores flicker.** Cities score. One battle takes a town from 8 to 7 and removes a point. Passive growth could also trigger the countdown unannounced.

**Thresholds do not scan.** "Half its room" is 1, 2, 3 or 5 depending on type. Then there are separate steps at 6 and 8. Replace all of them with three sizes.

**Luxuries Disorder** punishes success and is hard to source. Only Plantations make Luxuries. With several large towns, which one gets the Issue?

**Migration** changes numbers on both sides of a border for reasons players did not choose. Cut it.

**Fuel** is a good split with a bad failure mode. Three consumers compete for one stock. It needs a fixed, visible order.

**Fuel fading the Veil** adds a slow global drain that nobody can attribute or plan around. Cut it for now.

## Effects on other mechanics

- **Develop costs** stay. Energy is spent once, when the project starts. Later labour costs no Energy.
- **Levy** should add the region's labour first in Home. Levied Grain must not cause growth.
- **Muster and Expand** must be paid in full this round. There is no half a regiment.
- **Market developments** stay instant. That makes Gold the rush button, which is easy to grasp.
- **Mercenaries** should ignore the army limit. They become the clear answer to "I am at 11 of 11".
- **Frontage** tightens. A nation with 6 units can cover little, so the limit must be on screen while painting.
- **Occupied land** should count for nobody and eat nothing. Preview the lost army limit before peace.
- **Sieges and razing** need a "people lost" line in the odds panel.
- **Estates** can read population directly. Workers like a turn of growth, not spare Grain.
- **Issues** that cost Works should cut next round's labour, never this round's.
- **Scoring** should keep one scoring City per region.
- **Catch-up:** land, labour and army limit now rise together. With no leader brake, watch this closely.

## Rough numbers

Use 1 labour per 3 population, plus 2 each for Capital and Mill Town. Let the first 2 people in each territory feed themselves.

| Round | Territories | Population | Labour | Army limit |
| --- | --- | --- | --- | --- |
| 1 | 5 | 13 | 6 | 6 |
| 7 | 9 | 24 | 12 | 12 |
| 13 | 12 | 34 | 15 | 17 |

At the proposed 1 per 2 plus developments, late labour reaches about 20. Three or four cards cannot use that. Waste would be constant and meaningless.

Round 1: 5 Grain, less 2 for armies and 1 for people, grows one person.

## Recommended rules

**Population**

1. Each territory has population, up to its room: Wilds 2, Farmland and other land 4, towns 7, Capital 10. Tenements add 3.
2. New land starts at 1.
3. **Food.** The first 2 people in each territory feed themselves. All others eat 1 Grain per 3, rounded down nationally.
4. **Growth.** If net Grain is +1 or more, gain 1 population. At +4 or more, gain 2. Levy, deals and cards do not count.
5. People go to the Capital first, then the fullest-developed territory with room. A player may pin one territory instead.
6. **Famine** removes 1 population per Grain short. This replaces the Famine Issue.

**Sizes, the only thresholds**

| Size | Population | Effect |
| --- | --- | --- |
| Village | 1 to 3 | None |
| Town | 4 to 6 | +1 main output |
| City | 7 or more | +1 Walls, second slot, route bonus, scores (one per region) |

A City stays a City until it falls below 6. Cut the built City, its cost and its eligible types. Cut Luxury upkeep.

**Labour**

7. Labour is 1 per 3 population, plus printed bonuses. It is fixed when Plan starts.
8. Every build is a project. Goods are paid at the start; labour can arrive over several rounds.
9. You may have 3 projects. Spare labour flows into them in your order, automatically.
10. Occupation pauses a project. Razing destroys it.

**Army and war**

11. Army limit is 1 unit per 2 population. Each unit over it pays double upkeep.
12. A battle or pillage costs that territory 1 population. A siege costs 1 when it ends. Population never falls below 1.
13. Garrison is 1 Militia, +1 at Town, +2 at City. This replaces the per-development bonus.

**Fuel**

14. A rail move reserves 1 Fuel when you draw it. With none, the army marches by road.
15. At Upkeep, steam units burn Fuel first, then industry in your listed order.
16. An unfuelled unit has -1 move. An unfuelled building gives nothing next round. No Issue.

## What the screen must show

**Top bar.** Stocks with sure change: Gold, Grain, Materiel, Fuel, Luxuries. Labour is a meter beside them, not a sixth coin. Show "Army 8/12" next to it.

**Grain hover.** Four lines: produced, armies, people, net. Then one sentence: "+1 person in Harn at Upkeep."

**Fuel hover.** Sources, reserved moves, units, industry. Mark in red what will idle.

**Project tray.** At most three rows: name, progress bar, "done round 9". Drag to reorder.

**Order preview.** Ghost the labour and Fuel a card or march would use. Label Levy labour separately. Before Ready, warn once about unused labour.

**Map, far zoom.** Show only a City skyline, scaffolding and occupation. Forty territories of counted houses will not read.

**Map, near zoom.** Village is two roofs, Town five, City a cluster with a tall landmark. Population uses plain roofs in nation colour. Developments need distinct silhouettes.

**Territory tooltip.** "Harn: Town 5/7. Next: City at 7. Grain +1, garrison 2." Put arithmetic behind a second hover.

**Rivals.** With sight, show size and scaffolding. Do not show exact population or labour without a Dossier.

**Reveal digest.** One grouped line each: "+2 people; Harn became a City (+1 point); Steam Mill idle."

## Too much to track

Cut migration, the half-room bonus, Luxury upkeep, the Veil fuel link and per-territory Militia fractions. Never ask players to assign people to jobs. The only new choices should be project order and one optional growth pin.

## Test first

Time Plan at rounds 3, 7 and 11. Ask players to predict their next labour and army limit. Count unused labour and idle buildings. If most players cannot predict both numbers, cut Fuel upkeep on buildings first.
