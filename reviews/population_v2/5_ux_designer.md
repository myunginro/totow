# Population rework: strategy UX review

Lens: what a player can read, predict and change during a timed, simultaneous Plan. This is a desk review, with no playtest or simulation.

## Verdict

The shape is right. People, a capacity bar, denser towns, one Grain pool and no City rule are all readable. Do not ship the numbers or placement as written. Building can make your buildings worse, and placement fights the effectiveness rule. Sieges have the right idea but no visible state.

## What breaks

**Building lowers output.** A town has 6 of 6 people and a mill giving 4 Works. Add Tenements, +2 room. The mill now gives 3. Housing made the factory worse. A player will read this as a bug.

**Rounding down kills small buildings.** A +1 development gives nothing at 2 of 3. A +2 gives 1. The card says one thing and the map does another.

**Placement pulls against effectiveness.** You want the last person in the nearly full mill town. The draw favours the emptiest territory instead.

**The priority region is too weak to feel.** Say total weight is 20 and your region holds 3. Doubling moves your odds from 15% to 26% per arrival. Players will think the button is broken. It also cannot pick the one territory with the mill.

**Start Grain can fail.** Assume Capital 5, four territories at 2, and four units. Demand is 4 for people plus 2 for armies. One Farmland and one Pasture make 3. Stock of 2 does not cover even the first round's gap of 3.

**Undefined things the screen cannot show.**
- How many people does newly settled land have?
- Is "spare Grain" this round's net, or the stock? Does Levy count?
- When exactly is a territory besieged?
- Who is "worst hit" when several lose one person?
- Does the 1 per 3 territories limit round down?

## Placement

Do not supply food region by region. That is 5 or more sliders in a 2-minute Plan, for a small reward.

Keep the weighted draw, but **draw one round ahead**. At each Upkeep, show where the next people are heading. Ghost figures and hollow pips appear on those territories. The growth stays random, and you can plan a Muster or mill around it. Replace the priority region with one pinned territory that takes the first arrival.

## Effectiveness

"Develop or wait" is a good question only if developing never hurts. Two changes do most of this. A finished development brings 1 person with it. Output rounds to nearest, halves up. In the example above, 7 of 8 people still gives 4 Works.

The develop preview must show the whole territory: "Mill 4 to 4, Tenements +2 room, 1 arrives."

Fuel is charged in full for a half-staffed building. That is acceptable, but the readout must say "2 of 4 Works, burns 1 Fuel".

## Sieges

Cutting supply is clear and good. It gives the besieger a reason to sit, and the defender a reason to march out. A walled 6-person town with no Grain loses about 2 people a round. Its garrison drops from 2 to 1 quickly. Farmland can hold out on its own, which players will understand.

It fails on visibility. Siege starts in Movement and Upkeep follows at once, so the first loss cannot be answered. That is fine if the Reveal shows it and the next Plan explains it.

A besieged territory needs:
- A ring around the settlement and broken road stubs where supply stops.
- A local card: "Grain 0 made, 2 needed. Walls fall in 2. Loses 2 people next Upkeep."
- Its output struck out of the national ledger.

Rules also need to say its people leave national Grain demand. Otherwise they are charged twice.

## Recruitment

The limit is a good frontier rule: new land cannot spawn an army. But floor(people ÷ 3) gives a 2-person region nothing. In a core region, Works or goods will usually bind first.

The muster panel should be one stepper with four limits side by side:

`People 4 | Works 2 | Grain 5 | Materiel 3`

Highlight the lowest. Under it, show the upkeep result: "After this muster: Grain -1; 1 person leaves." That warning matters more than the cap.

## No Cities, and Prosperity

Dropping the City rule removes a threshold table, which is a clear gain. It also removes a named prize on the map. Keep a cosmetic name banner and skyline at 6+, matching the Security threshold.

Prosperity is easy to show but hard to see on the map. My rough ceiling is 45 people after 13 rounds, starting at 13. That assumes growth from 5 to 12 territories and constant Grain. Expect 25 to 35, or 2 to 3 points. That is modest and sane. Show each nation's total publicly: "Prosperity 3, next in 4 people."

## Interactions

- **Routes.** Income by destination size changes with every siege. Fix it when the route opens.
- **Frontage.** A wider screen needs more units, which now needs people behind the front. This is a good clash.
- **Estates.** Workers liking spare Grain is readable, since growth does not spend it.
- **Dispatch.** Migration cards should let you pick the territory. That is real control, earned by a card.
- **Wonders.** A besieged restoration should show "local labour only".

## Minimum UI

**Always visible**
- Stocks with next change.
- Works meter: free, committed, wasted.
- One Grain sentence: "Makes 7, eats 5: 1 arrives at Harn."
- Project tray, two rows.
- Alerts for siege, hunger and Fuel.

**On the map**
- Own territories: segmented pips, filled for people and hollow for room. Pips beat smooth bars for numbers this small.
- Hide pips on full territories at far zoom.
- Buildings: four density tiers, by people and not fill: 1-2, 3-5, 6-8, 9+.
- Understaffed developments: dimmed, with "2/4".
- Rivals in sight: density, with exact people on hover, since garrisons depend on it.

**On hover only**
- Placement weights, Grain sources and capacity breakdown.

**Never require** a per-round click for growth. The pin persists.

## Rule changes

1. Draw arrivals one round ahead and show them. They land only if the Grain surplus still allows.
2. Replace the priority region with one pinned territory. It takes the first arrival while below capacity.
3. A finished development adds 1 person to its territory.
4. Effectiveness rounds to nearest, halves up.
5. Newly settled or voyaged territory starts with 1 person.
6. Spare Grain means this Upkeep's production minus eating. Exclude Levy, deals and stock.
7. Growth limit is territories ÷ 3, rounded down, minimum 1.
8. Shortage uses stock first. Then remove people by one order: fullest fraction first, ties away from the Capital.
9. Only the territory losing the most takes Disorder, and only from the second hungry round running.
10. Guarantee each start at least 6 Grain of base output, enough for 13 people and 4 units.
11. Muster limit is people ÷ 3, rounded down, minimum 1 in any region with 2+ people.
12. A territory is besieged when an army is ordered to Besiege and reaches its settlement. Show this as its own order.
13. Besieged people leave national demand. They use their local store first, and lose at most 1 person from hunger per round.
14. Besieged territories cannot Muster from national stock and do not count toward the region's limit.
15. Route income is set when the route opens and holds for its 8 rounds.

## Test first

Time Plan at rounds 3, 7 and 11. Ask players where their next person will arrive, and what a chosen development will produce. Then ask why a besieged town is shrinking. Each answer should take under 10 seconds.
