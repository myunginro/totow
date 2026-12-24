# Population, labour and Fuel: the 4X designer's review

Lens: a veteran 4X economy designer (Civilization, Europa Universalis, Victoria, Anno, Old World).

## Verdict

Population is worth adding. It gives the map a pulse, it puts real meaning into Grain, and it connects the economy to the army. The package as written does not work yet, though. The Grain numbers famine every nation in round 1. There are too many thresholds. Fuel will be hoarded until it means nothing. Each of these can be fixed with one rule.

My earlier objection, "a currency in all but name", no longer applies: nothing spends it.

## What breaks

**1. The food maths starves everyone at once.** v4 sizes Grain to feed armies, not people. A typical start has 2 Farmlands and a Pasture, so about 5 Grain. A 4-unit army eats 2 of it. With a starting population of around 14, at 1 Grain per 3, people eat 4 more. That is −1 Grain and a Famine in round 1. Either Grain output roughly doubles, or most people feed themselves. I recommend subsistence: **each territory feeds its first 2 population**. Only the people above that eat.

**2. Is spare Grain spent on growth, or only read?** The brief doesn't say, and it matters. If growth spends the Grain, the stock never builds up., killing the Workers' like and the Expand bonus. **Growth should read this Upkeep's surplus and spend nothing.** It must read income, never the stock, or a hoard turns into a population boom.

**3. Five thresholds per territory is a Victoria-sized burden.** Half room, 6 for a slot, 6 for Luxuries, 8 for a City, and the room limit itself. Cut them to two named states: **Thriving** at half room and **City** at 8. Attach every bonus and every cost to one of the two.

**4. A Disorder Issue every round for a missing Luxury clogs the deck.** A nation without a Plantation would draw a new Issue each round from each large territory. Make the Luxury a City's upkeep. **An unpaid City loses its City benefits that round and does not grow.** No Issue.

**5. Fuel with no storage limit is fake scarcity.** Early on, nothing burns Fuel. Forests and the Capital bank 2 or 3 a round. By round 6 the hoard covers the whole mid-game, and the running cost never bites. Anno uses flows, not stocks. **Make Fuel a capacity like Works:** each round your output must cover your draws, or machines idle.

**6. Multi-round projects must not cost Energy every round.** If continuing a project means replaying the region card, Energy (the real bottleneck) gets eaten by chores. The card play starts the project. After that, **unused labour flows into open projects automatically**, oldest first. It also makes "unused labour is wasted" painless: waste only happens when nothing is queued. Allow one open project per region card.

**7. Several rules name Works as a stock.** The "4 Works" reward, an ally's 3 Works, Steal, and War Weariness's −2 Works all need rewording. Labour rewards become "+N Works this round". Steal can no longer take Works. War Weariness becomes −2 capacity, which is a good fit.

## How it touches the other systems

- **Develop costs.** The rising costs stay. Labour is plentiful but Materiel is not, so Materiel becomes the true brake on building. That is healthy. Fuel-burning Yields (Steam Mill) are a third axis.
- **Levy.** Unchanged. A levied Farmland now also feeds growth.
- **Market.** "A development for 6 Gold" becomes the main valve that turns Gold into labour. Keep it. Don't add rush-buying.
- **Estates.** The Workers' like is now the growth engine, which fits. Give them a new hate: "a territory losing population."
- **Trade routes.** Replace three wealth clauses with one: **income is 1 Gold, +1 per 3 population there, max 4.** This is a straight cut.
- **Garrisons.** Replace "+1 per development" with **+1 Militia per 3 population**. Sieges then wear the garrison down as people die, which is lovely attrition.
- **Frontage and manpower.** The manpower cap also limits how much ground you can paint. **Mercenaries ignore manpower.** That is their reason to exist, and Haus Rang de Fre's identity.
- **Occupation.** Occupied people give their owner no labour and no manpower, and they don't grow. Occupation becomes a much stronger lever in war.
- **Scoring.** Cities become organic. Room is the gate: a town (6) needs Tenements (+2) to reach 8. The "one City per region" rule can go, and the 8-Works City build can go too. That is another cut. Every Capital (room 10) becomes a City by about round 4. Raise the targets by 1.
- **Snowballing.** The loop is Grain to people to labour to Granaries to Grain. The room limit caps it per territory, and Grain is capped by land. Growth is therefore roughly linear with land, not exponential as in Civilization. Catch-up comes from war and mercenaries.
- **Migration across borders.** Cut it. It enriches rich neighbours. Use a Dispatch card instead: refugees from a starving neighbour become a Settlement Act in your offer.

## Rough maths: a typical nation

These figures use my numbers below: subsistence 2, 1 Grain per 3 people above it, growth +1 per 2 spare, labour 1 per 3 people plus Works-type output.

| Round | Territories | Pop | Eats | Spare Grain | Labour | Manpower | Cities |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 6 | 14 | 0 | 3 | 7 | 7 | 0 |
| 4 | 8 | 20 | 2 | 3 | 9 | 10 | 0 |
| 8 | 11 | 30 | 3 | 3 | 15 | 15 | 1 |
| 12 | 14 | 40 | 5 | 3 | 19 | 20 | 2 |

Labour of 7 against an opening of Develop 3, Expand 3 and Muster 3 means you choose two of the three. That's right. Labour of 19 late is fine, because Materiel and the 6+6 Develop cost bind first. At 1 Works per 2 people, labour would reach about 26 late and stop mattering. Use **1 per 3**.

Kahedriya, with about 10 spare Grain, fills its room by round 5. Its surplus then drives Expand. That is "settlers who never stop", produced by the rules rather than printed on a card.

## Nations

- **Kahedriya:** subsistence 3. Its garrisons swell into crowds of militia.
- **Dyspek:** obedient columns. Manpower is 1 per 1.5 people, and its Cities need no Luxuries.
- **Gyomori:** each spire gives +2 Fuel and −1 room to its neighbours. That is the wasteland, made visible.
- **Aurebor:** Coal Mines, the heaviest Fuel economy, and Great Houses whose regiments draw on noble manpower.
- **Delavresse:** a levée. Manpower doubles while it wins battles.

## Recommendation: the rules to write

**Population.** Each territory shows population against its room. Room is Wilds 2, rural types 4, towns 6, Capital 10. Tenements give +2, and a Granary +1. You start with 2 in each territory and 4 in the Capital. Newly settled land starts at 1.

**Food and growth.** At Upkeep, after armies eat, each territory feeds its first 2 population. Every 3 above that eat 1 Grain. For every 2 spare Grain this Upkeep, gain 1 population, spending no Grain. It goes to your **focus** territory (set in Plan), otherwise to the one with the most free room. If you are short of Grain, lose 1 population per 2 short and take Famine. A Restless territory loses 1 population each Upkeep.

**Two states.** *Thriving* (at least half room): +1 main output. *City* (8 or more): a second slot, +1 Walls, a skyline and 1 point. A City costs 1 Luxuries at Upkeep. If it goes unpaid, it loses those benefits and stops growing.

**Labour.** You get 1 Works per 3 population, plus the Works output of your territories and developments. Works are capacity each round and are never stored. Unused Works flow into open projects automatically, oldest first; otherwise they are lost. You may have one open project per region card. Occupation pauses a project, and razing ends it.

**War.** Manpower is 1 unit per 2 population, and mercenaries are exempt. Units over the cap cost double Grain. A garrison has +1 Militia per 3 population. A battle in a territory costs it 1 population, each siege round costs 1, and pillage costs 2.

**Fuel.** Fuel is a capacity, not a stock. It comes from Forests (1 Materiel and 1 Fuel), Coal Mines (2 Fuel) and the Capital (1). Draws: each army moved by rail costs 1, each steam unit 1, and each industrial Yield as printed. Unpowered machines idle. For the optional Veil link, each worked Coal Mine drains 1 Veil at Upkeep. That replaces the open question about Foundries and the Veil.

**Cut:** the City build, "one City per region", the leftover-Works-to-Gold rule, the "+1 per development" garrison clause, three trade-wealth clauses, and cross-border migration.

**Ledger:** totals for population and room; labour used of total; Fuel used of total; Grain as produced, armies, people, spare and growth; manpower against the cap. A population bar on every territory, plus a "next City" marker.
